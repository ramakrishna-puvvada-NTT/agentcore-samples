# Event-driven claims — coding context

Human docs: [README](README.md), [deployment](docs/deployment.md),
[architecture](docs/ARCHITECTURE.md), [migration boundaries](docs/MIGRATION.md).

## Migration contract

This is a **custom CLI 1.2.0 / @aws/agentcore-cdk 1.2.0 v1 app** (JSON version 2),
not a disposable generated scaffold. `bin/cdk.ts` uses `readAgentCoreProject`,
`resolveTargetStacks`, `transformAgentCoreJson`; `AgentCoreStack` preserves Infra
and uses typed runtime/gateway accessors. Do not run automatic scaffold migration
or overwrite `lib/`. Native v0 scaffold replacement would drop Infra.

Fresh stacks only: the local configuration generator reserves a unique project,
provider and resource prefix. Old targets, `.cli`, `.env` and Cognito state are
refused, not erased/adopted. Existing v0 resource continuity is NOT implemented.
External auth ownership lives in `.claims-v1.json`; CLI state stores exact returned
provider ARNs. Both files are retained after cleanup. Cloud is NOT RUN in offline
migration validation.

## Scenario and invariants

1. S3 (`claims-inbox/`) → EventBridge → Trigger Lambda → IAM/SigV4 Runtime. The
   initial HTTP 200 is acceptance, not proof of eventual persistence.
2. Sonnet Claims Processor can only access policy lookup + `submit_decision`.
   Haiku validator has only `submit_validation`. Missing structured decision
   rejects; missing validation/low confidence routes to review.
3. Phase 3 has no LLM call. It uses qualified `target___schema_tool` names and the
   actual Strands TypedDict `status`/`isError`/`content` result contract, with an
   explicit MCP session. Tool errors are nonfatal but never treated as a write.
   No escalation or approval/review notification after a failed claim create.
4. Lambda handlers return JSON text directly, not an HTTP envelope. Schemas live
   in `lambdas/schemas/`. Any new Lambda needs an explicit ARN mapping; unmapped
   targets fail synthesis instead of disappearing.
5. Runtime inbound IAM is distinct from Gateway CUSTOM_JWT. Runtime uses
   Identity-vault `requires_access_token(..., auth_flow='M2M')` for Cognito
   `agentcore/invoke`. No client secrets in env vars, state, argv or templates.
6. Gateway stays **ENFORCE**. Allow-all + targeted forbid at >=100000 uses
   `AgentCore::Action::"create-claim___create_claim"`; `IGNORE_ALL_FINDINGS`
   affects validation, not authorization. Verify service-level denial and no
   table effect directly, not from model prose.
7. Memory SEMANTIC `claims/{actorId}/facts` + SUMMARIZATION
   `claims/{actorId}/{sessionId}`, 90 days, SDK session manager and graceful
   degradation are retained. Custom evaluator and three 100%-sampled built-ins
   remain; do not remove them to fix schema errors.
8. Container/ARM64/Python3.12 and frozen `uv.lock`; never substitute CodeZip or
   older installed SDKs. Runtime model/Identity/Memory permissions are bounded by
   `runtime-boundary.ts`; the deployer and tool roles are separate.
9. Fresh test config suppresses SES/SNS and omits send grants, retaining tools and
   review persistence. Notification-enabled scenario is an explicit separately
   authorized opt-in, never part of migration tests.

## File responsibilities

- `agentcore/agentcore.json`: AgentCore declarations and runtime envVars.
- `agentcore/cdk/lib/infra-construct.ts`: three tables/GSIs, seven business
  Lambdas, inbox/EventBridge, SNS, DLQ/alarm. All names project/target-qualified.
- `cdk-stack.ts`: Lambda/JWT bindings, Runtime aliases, trigger invoke and outputs.
- `runtime-boundary.ts`: intersect generated Runtime IAM with sample needs.
- `observability.ts`: CFN-owned log groups/deliveries; no account Transaction
  Search changes. `scripts/identity_tracing.py` preserves optional workload-
  identity deliveries after deployment with tagged exact-ID receipts.
- `scripts/configure_target.py`: pure local fresh identity reservation.
- `scripts/lifecycle.py`: tagged dedicated Cognito/Identity, guarded CLI deploy,
  exact-ID cleanup. Partial/uncertain creates require journal recovery. Never
  sweep by names, swallow AccessDenied, force-retain to claim success, or erase
  state. Verify scheduled secrets/KMS and workload-identity residues too.
- `scripts/cloud_checks.py`: bounded direct auth/Cedar checks with actual DB
  correlation, gated by `--allow-cloud` and notification-free ownership.
- `scripts/test_e2e.py`: three IAM Runtime requests plus one S3 event, unique policy
  IDs, bounded stream reads/polls; no old-row/log/prose-only success oracle.

## Offline checks

```bash
<<<<<<< HEAD
./deploy.sh [region]          # defaults to eu-west-1
=======
npm --prefix agentcore/cdk ci --ignore-scripts
npm --prefix agentcore/cdk run build
(cd app/claimsagent && uv sync --frozen --no-dev --no-install-project --python 3.12)
app/claimsagent/.venv/bin/python tests/run_offline.py
node --require ./tests/offline.cjs tests/test_cdk_wiring.cjs
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
```

Tests block network and unstubbed AWS calls, use fake credentials and real locked
SDKs/Cedar/Lambda code with remote boundaries stubbed. Template synthesis is real,
with fake account/provider ARNs and actual source assets. Image `/ping` testing
must use `--network none`, fake AWS credentials and disabled OTEL exporters; never
invoke models just to test startup. Registry/PyPI downloads are not deployments.

<<<<<<< HEAD
### Manual AgentCore / CDK operations
```bash
agentcore validate                       # validate agentcore.json
agentcore deploy --target dev --yes      # deploy everything

# NOTE: agentcore CLI does NOT have a destroy command. Use the destroy script:
./scripts/destroy.sh eu-west-1           # full teardown (handles DELETE_FAILED + orphans)

# Or drive the underlying TypeScript CDK directly:
cd agentcore/cdk && npm install && npx cdk diff
```

### Invoke the agent (requires deployed stack)
```bash
python3 scripts/test_invoke.py --region eu-west-1
python3 scripts/test_invoke.py --region eu-west-1 --prompt 'File a claim for POL-12345. $5000 storm damage.'
```

### Run E2E tests
```bash
python3 scripts/test_e2e.py --region eu-west-1
python3 scripts/test_e2e.py --region eu-west-1 --test 2   # Cedar block test
```

### Run authentication pattern tests
```bash
python3 scripts/test_auth.py --region eu-west-1          # All 6 auth tests
python3 scripts/test_auth.py --region eu-west-1 --test 3  # Single test (Runtime→Gateway M2M)
```
Validates: (1) SigV4→Runtime succeeds, (2) JWT→IAM Runtime rejected, (3) Runtime→Gateway M2M
works via tool call, (4) no-auth rejected, (5) invalid JWT rejected, (6) wrong scope rejected.

### Run unit tests (offline)
```bash
python3 -m pytest tests/          # routing, structured output, lambda handlers, trigger
```

### Lint
```bash
./scripts/lint.sh
# or manually:
find app/ lambdas/ scripts/ -name "*.py" -exec python3 -m py_compile {} \;
```

---

## Key Invariants

1. **Lambda handlers return `json.dumps({...})` directly** — no `{statusCode, body}` envelope. The Gateway strips the HTTP wrapper.
2. **Agent routing controls claim status** — the `create_claim` Lambda accepts `status` and `decision` as optional parameters from the agent. Do not add routing logic to the Lambda itself.
3. **Tool schemas live in `lambdas/schemas/`** — each file maps to a Gateway target in the CDK stack via the `toolSchemaFile` field in `agentcore.json`. Keep schemas in sync with Lambda parameters.
4. **Container build, not CodeZip** — runtime deps go in `app/claimsagent/pyproject.toml` (managed by `uv`). The Dockerfile runs `uv sync --frozen`.
5. **`agentcore/agentcore.json` is the source of truth for AgentCore resources** (Runtime, Gateway, Memory, PolicyEngine, OnlineEval). Supplementary AWS infra is in `agentcore/cdk/lib/infra-construct.ts`; `cdk-stack.ts` wires the two together (patches Lambda ARNs + the Gateway CUSTOM_JWT authorizer discovery URL, injects runtime env vars). Don't hand-edit generated CDK output.
6. **Two auth paths:** Inbound to Runtime uses AWS_IAM (SigV4) — CDK grants `runtime.grantInvoke()` to the Trigger Lambda. Outbound from Runtime to Gateway uses Cognito M2M JWT via `@requires_access_token(provider_name="cognito-gateway-m2m", auth_flow="M2M")` — secrets live in AgentCore Identity vault, not env vars.
7. **Structured output tools** (`tools/structured_output.py`) — the agent calls `submit_decision` and `submit_validation` to produce machine-parseable results. When agents fail to call these tools, routing defaults to safe fallbacks (REJECT for missing decision, HUMAN_REVIEW for missing validation).
8. **Phase 3 is deterministic (no LLM call)** — once routing is resolved, tool calls are made directly via `MCPClient.call_tool_async()` using structured data from Phase 1/2. This saves one Sonnet invocation per request. All Phase 3 actions are non-fatal (log + continue on failure).

---

## Environment Variables

### Runtime container (set by CDK)
| Variable | Purpose |
|---|---|
| `AGENTCORE_GATEWAY_URL` | MCP Gateway HTTPS endpoint |
| `AGENTCORE_GATEWAY_CREDENTIAL_PROVIDER` | Identity credential provider name (no secrets) |
| `AGENTCORE_GATEWAY_OAUTH_SCOPES` | `agentcore/invoke` |
| `AGENT_OBSERVABILITY_ENABLED` | `true` — enables OTEL instrumentation |
| `OTEL_INSTRUMENTATION_GENAI_CAPTURE_MESSAGE_CONTENT` | `true` — captures LLM messages in traces |
| `AGENT_MODEL_ID` | `global.anthropic.claude-sonnet-4-6` |
| `FAST_MODEL_ID` | `us.anthropic.claude-haiku-4-5-20251001-v1:0` — used by Validation Agent (Phase 2) |
| `AUTO_APPROVE_THRESHOLD` | `80` — confidence threshold for auto-approval |

### Lambda functions (set by CDK)
| Variable | Lambda(s) | Value |
|---|---|---|
| `CLAIMS_TABLE` | create_claim, list_pending, resolve_claim | `ClaimsAgent-dev-Claims` |
| `POLICIES_TABLE` | policy_lookup | `ClaimsAgent-dev-Policies` |
| `REVIEWS_TABLE` | human_review, resolve_claim | `ClaimsAgent-dev-Reviews` |
| `REVIEW_SNS_TOPIC_ARN` | human_review | SNS topic ARN |
| `SENDER_EMAIL` | notification | SES verified sender |

### Trigger Lambda (set by CDK)
| Variable | Purpose |
|---|---|
| `AGENTCORE_RUNTIME_ARN` | Runtime ARN for SigV4-signed HTTPS invocation |

---

## Test Policies (seeded by `seed_dynamodb.py`)

| Policy Number | Holder | Type | Coverage | Status |
|---|---|---|---|---|
| `POL-12345` | John Smith | auto | $50,000 | active |
| `POL-67890` | Jane Doe | home | $250,000 | active |
| `POL-11111` | Bob Johnson | auto | $75,000 | active |
| `POL-99999` | Alice Williams | auto | $100,000 | expired |

---

## Cedar Policies

Two policies (in `agentcore/agentcore.json` under `policyEngines`) enforce authorization at the Gateway:
- **AllowAllTools** — `permit(principal, action, resource is AgentCore::Gateway)`
- **BlockExcessiveClaims** — `forbid` when `context.toolName == "create-claim"` and `context.input.estimated_amount >= 100000`

Both use `IGNORE_ALL_FINDINGS` validation mode (required for the permit-all policy).
=======
CLI cloud commands and helpers are NOT offline. Use an explicit pinned binary,
a dedicated `CLAIMS_CLI_HOME` with `transactionSearch:false`, and `--skip-bootstrap`
through the lifecycle helper. See deployment.md. No Toolkit retirement, unrelated
sample changes, account configuration, email or cloud provisioning without
separate authorization.
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
