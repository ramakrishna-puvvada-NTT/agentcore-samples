# Event-Driven Claims Processing Agent

An insurance claims workflow on **Amazon Bedrock AgentCore**:

```
S3 claim/email → EventBridge → Trigger Lambda → IAM-authenticated Runtime
  Phase 1: Sonnet + policy lookup → structured ACCEPT/REJECT
  Phase 2: Haiku validator → confidence + routing
  Phase 3: deterministic MCP calls (no third LLM)
    → Cognito M2M Gateway → Cedar ENFORCE → Lambda tools → DynamoDB/SNS/SES
```

<<<<<<< HEAD
| | |
|---|---|
| ⏱️ **Time to deploy** | ~20-30 minutes (first time, with prerequisites met) |
| 💰 **Running cost** | ~$3-5/day (Fargate + DynamoDB on-demand + Lambda). Tear down when not testing. |
| 🏗️ **Resources created** | ~76 (via single CloudFormation stack) |
| 🧹 **Teardown** | `./scripts/destroy.sh eu-west-1` removes everything (stack + Cognito + state) |
=======
The sample preserves Memory (SEMANTIC + SUMMARIZATION, 90 days), online evaluation,
a custom evaluator, six Gateway tools, three tables, an inbox, DLQ and alarm.
It is educational, not a production claims adjudicator. Use synthetic claims:
model traces, Memory and evaluation can contain claim content. Fixed application
status/error messages do not make telemetry safe for confidential submissions.
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc

**CLI 1.2.0 custom v1 port; fresh stacks only.** The custom CDK app is not a
replaceable scaffold. Existing v0 deployments and their bare/shared Cognito
providers are **not adopted**. Use a fresh checkout and unique identity; never
remove old state to bypass a refusal. See [migration boundaries](docs/MIGRATION.md).
Cloud deployment/testing is **NOT RUN** in the offline migration validation.

## Quick start

### Local prerequisites and checks

Start here to try the claims workflow without an AWS account, an email recipient,
Docker, or model calls. The commands below need Node.js 20+, Python 3.12 and uv
0.9.28. Dependency installation needs registry access; the tests run offline.

For deployment, use the [deployment guide](docs/deployment.md) and its pinned
AgentCore CLI **1.2.0**. The lifecycle helper checks provider ownership and CLI
settings for that version; do not bypass its version check. Testing the actual
container also requires Docker or Finch with ARM64 support.

```bash
cd event-driven-claims-agent
<<<<<<< HEAD
./deploy.sh eu-west-1
=======
npm --prefix agentcore/cdk ci --ignore-scripts
npm --prefix agentcore/cdk run build
(cd app/claimsagent && uv sync --frozen --no-dev --no-install-project --python 3.12)
app/claimsagent/.venv/bin/python tests/run_offline.py
node --require ./tests/offline.cjs tests/test_cdk_wiring.cjs
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
```

The Python runner blocks sockets and unstubbed AWS calls. Tests use real locked
SDK result mapping, real Cedar WASM and Lambda code with scripted models,
local JWTs and in-memory effects. The CDK test performs a **real schema/construct
synth with real application source assets**, but uses fake account/Identity IDs.
Neither is a cloud-service verification. The Dockerfile uses frozen dependencies,
a digest-pinned Python ARM64 image and a non-root user.

### Prepare an isolated configuration (local only)

```bash
<<<<<<< HEAD
python3 scripts/test_invoke.py --region eu-west-1
=======
python3 scripts/configure_target.py --account YOUR_12_DIGIT_ACCOUNT \
  --region us-west-2 --suffix YOUR_UNIQUE_8_TO_12_LOWERCASE_ALNUM
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
```

This creates `Claims<suffix>` / target `dev` and `.claims-v1.json` (an ownership
journal, not a secret store). Every named custom resource and the OAuth provider
is qualified. Old targets, `.cli`, `.env` and Cognito state cause a refusal.
**Notifications default OFF:** the real SNS/SES tools remain, but test mode
suppresses publication/sending and omits their send IAM permissions.

### Cloud deployment and verification

Only after separate authorization, follow [docs/deployment.md](docs/deployment.md).
There are separate, explicit steps for auth setup, deploy, tests and cleanup.
Nothing bootstraps an account, seeds data or sends email automatically. Every
cloud helper requires `--allow-cloud`; that flag is not an authorization grant.

Use `deploy.sh`, not a naked `agentcore deploy`: the wrapper verifies ownership
before CLI 1.2.0 can adopt/update an existing provider by name. Secrets never
enter `.env`, argv, the template or the Runtime environment.

Tests include:
- Runtime JWT/no-auth rejection, Gateway M2M tool discovery and invalid-token
  rejection, and Cognito's separate invalid-scope response;
- direct Gateway calls at $99,999/$100,000 with correlated DynamoDB checks;
- bounded approval/review/rejection Runtime requests and one S3 event using fresh
  policy IDs, not old rows or prose as success evidence.

Cedar matches `AgentCore::Action::"create-claim___create_claim"`. A denial does
not automatically create a review. Phase 3 reports the failure without approving
or notifying against a nonexistent record. Only policy lookup is offered to the
processor; mutating tools are reserved for deterministic execution.

## Cleanup

`destroy.sh --allow-cloud` deletes only the recorded stack and tagged dedicated
auth resources, retaining the journal and CLI state. Failures, retained resources,
uncertain creates, permissions errors, and still-existing Identity secrets stop
cleanup. No regional orphan sweep, forced retain, state erasure or false
“everything deleted” message. See [the cleanup procedure](docs/deployment.md#cleanup).

## Architecture and documentation

<<<<<<< HEAD
```bash
# Cedar blocks this (≥$100k threshold)
python3 scripts/test_invoke.py --region eu-west-1 \
  --prompt 'File a claim for POL-12345. Car totaled. $150000 damage.'

# Routes to human review (vague description → low confidence)
python3 scripts/test_invoke.py --region eu-west-1 \
  --prompt 'Policy POL-12345. Something happened to my car.'

# Run all 5 E2E scenarios
python3 scripts/test_e2e.py --region eu-west-1

# Validate the authentication patterns (SigV4 inbound, JWT rejection, Gateway M2M, negative cases)
python3 scripts/test_auth.py --region eu-west-1
```

### Teardown

```bash
./scripts/destroy.sh eu-west-1
```

## Demo

<p align="center">
  <img src="docs/demo.gif" alt="Event-Driven Claims Agent demo: a claim is auto-approved with an email notification, a $150k claim is blocked by the Cedar policy, and a claim flows through the S3 to EventBridge to Agent pipeline" width="800" />
</p>

The demo shows: (1) auto-approved claim with email notification, (2) Cedar policy blocking a $150k claim, (3) event-driven S3 → EventBridge → Agent flow.

## Documentation

| Document | What it covers |
|----------|----------------|
| [Architecture](./docs/ARCHITECTURE.md) | System components, data flows, dual-agent pipeline, Mermaid diagrams |
| [Deployment Guide](./docs/deployment.md) | Prerequisites, step-by-step deploy, verify, local dev, troubleshooting, teardown |
| [Configuration Reference](./docs/CONFIGURATION.md) | All env vars, Cedar policies, Cognito, SES, model, memory settings |
| [Tutorial: Make It Your Own](./docs/tutorial.md) | Guided walkthrough to modify the sample for your own use case |

## AgentCore Services Demonstrated

| Service | What it does here |
|---------|-------------------|
| **Runtime** | Hosts the dual-agent container (Strands SDK, SigV4 inbound auth, streaming responses) |
| **Gateway** | MCP protocol for tool discovery + invocation, 6 Lambda targets, semantic search |
| **Identity** | Manages OAuth credentials for Runtime → Gateway auth (no secrets in env vars) |
| **Policy Engine** | Cedar policies enforced before every tool call (`AllowAll` + `BlockExcessiveClaims`) |
| **Memory** | SEMANTIC retrieval + SUMMARIZATION for repeat claimant recall across sessions |
| **Observability** | X-Ray tracing + CloudWatch APPLICATION_LOGS + Transaction Search with TRACES/LOGS delivery |
| **Evaluation** | 3 built-in metrics at 100% sampling + custom LLM-as-judge evaluator |

## Project Structure

```
event-driven-claims-agent/
├── app/claimsagent/           # Agent runtime (Strands SDK, dual-agent logic)
│   ├── main.py                # Entrypoint: prompts, agents, routing, Identity-managed Gateway OAuth
│   ├── config.py              # Centralized env var reads
│   ├── Dockerfile             # Container image (Python 3.12, multi-stage)
│   ├── memory/session.py      # AgentCore Memory (graceful degradation)
│   └── tools/                 # Co-located tools (structured output)
├── agentcore/
│   ├── agentcore.json         # AgentCore resources (Runtime, Gateway, Memory, PolicyEngine, Eval)
│   └── cdk/lib/               # CDK: supplementary infra (DynamoDB, S3, Lambda, EventBridge — NO Cognito)
├── lambdas/                   # One Lambda per Gateway tool
│   ├── schemas/               # MCP tool schemas (JSON)
│   ├── trigger/               # EventBridge → Runtime invocation (SigV4 auth)
│   ├── create_claim/          # DynamoDB write
│   ├── policy_lookup/         # DynamoDB read
│   ├── human_review/          # SNS + DynamoDB
│   ├── notification/          # SES email
│   ├── list_pending_claims/   # DynamoDB scan
│   └── resolve_claim/         # DynamoDB update
├── scripts/                   # Deploy + test + Cognito + observability utilities
│   ├── setup_cognito.sh       # Create Cognito User Pool (AWS CLI, not CDK)
│   ├── teardown_cognito.sh    # Delete Cognito if script-created
│   ├── enable_observability.py  # Enable Transaction Search + deliveries
│   ├── disable_observability.py # Clean up observability deliveries
│   ├── destroy.sh             # Unified teardown: observability → stack → Cognito → state
│   ├── test_invoke.py         # Interactive agent invocation (SigV4 auth, streaming)
│   ├── test_auth.py           # Authentication pattern tests (SigV4, JWT rejection, Gateway M2M)
│   ├── test_cedar.py          # Cedar policy enforcement tests
│   ├── test_e2e.py            # 5-scenario E2E test suite
│   └── seed_dynamodb.py       # Populate test policies
├── docs/                      # Full documentation set
├── deploy.sh                  # One-command deploy (interactive Cognito setup)
└── README.md                  # This file
```

## Customization

### Change the AI model

Edit `agentcore/agentcore.json` → `runtimes[0].envVars`, change `AGENT_MODEL_ID`:
```json
{ "name": "AGENT_MODEL_ID", "value": "us.anthropic.claude-haiku-4-5-20251001-v1:0" }
```
Then: `agentcore deploy --target dev --yes`

### Adjust the Cedar policy threshold

The $100k blocking threshold is in `agentcore/agentcore.json` → `policyEngines[0].policies[1].statement`. Change `100000` to your value, then redeploy.

### Adjust the auto-approve confidence threshold

In `app/claimsagent/main.py`, search for `confidence >= 80`. Change `80` to your desired threshold.

### Add a new tool

See the step-by-step guide in [docs/tutorial.md](./docs/tutorial.md#experiment-5-add-a-new-tool).

### Adapt to a different domain

See the domain adaptation walkthrough in [docs/tutorial.md](./docs/tutorial.md#adapt-to-a-different-domain).

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](../../../CONTRIBUTING.md) for details.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](../../../LICENSE) file for details.

## 🆘 Support

- **Issues**: [GitHub Issues](https://github.com/awslabs/amazon-bedrock-agentcore-samples/issues)
- **AgentCore Docs**: [Amazon Bedrock AgentCore Documentation](https://docs.aws.amazon.com/bedrock/latest/userguide/agentcore.html)
- **Architecture & Decisions**: [docs/ARCHITECTURE.md](./docs/ARCHITECTURE.md) and [docs/decisions/](./docs/decisions/README.md)
=======
![Architecture](architecture.png)

- [Architecture](docs/ARCHITECTURE.md) — dual agents, event ingress and auth paths
- [Deployment](docs/deployment.md) — reproducible workflow and bounded cloud plan
- [Configuration](docs/CONFIGURATION.md) — naming, IAM, Memory, policy and notifications
- [Tutorial](docs/tutorial.md) — extending the workflow
- [Decisions](docs/decisions/README.md) — architecture rationale

`agentcore/agentcore.json` owns AgentCore declarations. `agentcore/cdk/lib/` owns
the custom integration, supplementary infrastructure, runtime boundary and
sample-scoped observability. `scripts/lifecycle.py` owns external Cognito/Identity
and journals exact IDs. The historical [demo](docs/demo.gif) shows the original
notification-enabled scenario; it is not evidence of this v1 port or test mode.

To change models, update **both** runtime envVars and `runtime-boundary.ts`.
To add tools, update the schema, Lambda, ARN map and processor allowlist as
appropriate. Keep `ENFORCE`, fail-safe structured routing and the two auth paths.

[Contributing](../../../CONTRIBUTING.md) · [License](../../../LICENSE)
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
