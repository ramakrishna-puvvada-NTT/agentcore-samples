# Command reference

Use the [README](../README.md) first. All AWS-facing helpers use the same binding:

```bash
PROJECT=YourUniqueIT  # must equal agentcore/agentcore.json name
TARGET=demo
ACCOUNT=111111111111
REGION=us-west-2
BIND=(--project "$PROJECT" --target "$TARGET" --account "$ACCOUNT" --region "$REGION")
```

No helper infers a default deployed stack or accepts an unrelated `STACK_NAME`.
They do not source `.env` automatically. The native CLI uses a private
`.sample-cli-home` with Transaction Search auto-setup and telemetry disabled.
No credential/state/cache is copied there. Explicit AWS config/credential file
references and environment credentials are preserved. Home-relative SSO caches
are not imported: use an approved credential mechanism configured for this
private context, and keep identity checks enabled.

`AWS_REGION`, `AWS_DEFAULT_REGION`,
`CDK_DEFAULT_ACCOUNT` and other ambient target settings must agree, if set.

## Local preparation and preview

```bash
python scripts/configure_targets.py --target "$TARGET" --account "$ACCOUNT" --region "$REGION"
(cd agentcore/cdk && npm ci --ignore-scripts && npm run build)
(cd app/ITIncidentAgent && uv sync --python 3.12 --frozen --no-dev)
app/ITIncidentAgent/.venv/bin/python scripts/package_sdk.py
(cd agentcore/cdk && IT_SAMPLE_SYNTH_ONLY=true npm run cdk -- synth --no-lookups --telemetry=false --notices=false)
```

`package_sdk.py` builds a hash-locked pure-Python boto3/botocore layer for the
infrastructure handlers; their API shapes do not depend on the managed Lambda
runtime's bundled SDK. Keep/review an old `.lambda-sdk` artifact before rebuilding.

Preview does not authorize direct deployment of that assembly. Use the fresh
entrypoint, which creates and verifies its reservation first. For optional JWT,
configure credentials before the first deployment; credential-dependent preview
may need the recorded credential references that CLI pre-deploy supplies.

## Authorized live operations

```bash
IT_SAMPLE_EVALUATION_CONTENT=synthetic-only ./scripts/deploy.sh "${BIND[@]}"
./scripts/publish_ticket.sh "${BIND[@]}" --ticket seed-data/sample_ticket.json
./scripts/show_ticket.sh "${BIND[@]}" --ticket-id INC-20260604-001
./scripts/test-e2e.sh "${BIND[@]}"
python scripts/evaluate.py "${BIND[@]}" --hours 1 --summary
python scripts/lifecycle.py inspect "${BIND[@]}"
./scripts/destroy.sh "${BIND[@]}" --confirm-stack-id '<recorded full StackId>'
```

`evaluate.py` reads online results from the owned evaluation configuration's
actual output log group. It does not perform on-demand scoring and takes no
positional trace ID. Only the full E2E suite checks current-run correlation and
completeness. `scripts/e2e_test.py` is a compatibility entrypoint to that suite,
not the former best-effort/latest-log demo.

After verifying the binding with `lifecycle.py inspect`, native read-only CLI
commands can help inspect a fixture (they are not stronger ownership checks):

```bash
"$AGENTCORE_CLI" status --target "$TARGET"
"$AGENTCORE_CLI" logs runtime --name ITIncidentAgent --target "$TARGET"
"$AGENTCORE_CLI" traces runtime list --name ITIncidentAgent --target "$TARGET"
```

## Deploy-time options

Export only options you have reviewed; see `.env.example` for names.

| Option | Behavior |
| --- | --- |
| `KB_ID` | Use an approved existing Knowledge Base; its lifecycle is external |
| `SKIP_KB=true` | Omit only query-kb/created KB; full E2E cannot pass this omission |
| `DESTROY_ON_DELETE=false` | Retain sample data; review the resource ledger separately |
| `IT_SAMPLE_EVALUATION_CONTENT=synthetic-only` | Explicitly enable content capture for synthetic evaluation |
| `TXN_SEARCH_ALLOW_MUTATION=true` | Exceptional account-owner-approved mode; not the default |
| `TXN_SEARCH_ACCOUNT_OWNER_APPROVAL=ACCOUNT/REGION` | Required exact acknowledgment for that mutation mode |
| `TXN_SEARCH_INDEXING_PERCENTAGE` | Desired and actual percentage must both be observed; default 100 |
| `JIRA_OAUTH_CLIENT_ID`, `JIRA_OAUTH_SECRET_ARN`, `JIRA_OAUTH_SECRET_VERSION_ID` | Optional external Jira credential configuration |
| `JIRA_ALLOWED_TOOLS` | Reviewed, space-separated actual Jira MCP names with issue-key schemas |

Model choices live in `agentcore.json` runtime envVars. Configure Gateway JWT with
the [local generator](custom-jwt-auth-upgrade.md), not just one environment toggle.
A conflicting runtime scope/allowedScopes configuration fails synthesis.

## Offline tests

Use the locked application Python environment; these tests use real SDK stubs,
not real credentials or inference. Run in an isolated network namespace with
private HOME/config and dummy AWS environment when validating untrusted inputs.

```bash
(cd agentcore/cdk && npm run build && npm test -- --runInBand)
app/ITIncidentAgent/.venv/bin/python -m unittest discover -s scripts -p 'test_*.py' -v
```

<<<<<<< HEAD
- **Use a pre-existing KB:** set `KB_ID=<your-kb-id>` in `.env` before deploying.
  Auto-ingestion only applies to the stack-created KB; manage ingestion yourself for
  a reused KB.
- **Disable the KB tool entirely:** set `SKIP_KB=true` in `.env`.

### Add a new tool

1. **Create the Lambda:** add `lambdas/tools/my_tool.py`.
2. **Create the schema:** add `tool-schemas/my-tool.json`.
3. **Register via CLI:**
   ```bash
   agentcore add gateway-target --name my-tool --type lambda-function-arn \
     --tool-schema-file tool-schemas/my-tool.json --gateway ITIncidentGateway --lambda-arn PLACEHOLDER
   ```
4. **Wire in CDK:** add the Lambda to `infra-construct.ts` and update `lambdaArnMap`.
5. **Deploy:** `agentcore deploy -y --target dev`.

### Online evaluation

Declared in `agentcore.json` → `onlineEvalConfigs[]`. To recreate via CLI:

```bash
agentcore add online-eval --name ITIncidentAgentEval --runtime ITIncidentAgent \
  --evaluator Builtin.Correctness Builtin.Helpfulness Builtin.ToolSelectionAccuracy Builtin.GoalSuccessRate \
  --sampling-rate 100
```

Set `onlineEvalConfigs` to `[]` to disable. Full setup, required OTEL env vars, and
verification commands are in [online-evaluation.md](online-evaluation.md).

### Enterprise auth (CUSTOM_JWT)

```bash
./scripts/enable-custom-jwt.sh             # interactive Auth0/OIDC setup
```

Or store the credential manually (the agent never sees the secret):

```bash
agentcore add credential --name auth0-m2m --type oauth \
  --client-id <CLIENT_ID> --client-secret <CLIENT_SECRET> \
  --discovery-url https://<TENANT>.auth0.com/.well-known/openid-configuration
```

Then set `GATEWAY_AUTH_MODE=CUSTOM_JWT`, `GATEWAY_OAUTH_PROVIDER_NAME=auth0-m2m`, and
`GATEWAY_OAUTH_AUDIENCE=...` in `.env` and redeploy. See
[custom-jwt-auth-upgrade.md](custom-jwt-auth-upgrade.md) for Google/Okta/Microsoft.

---

## Cleanup

```bash
./scripts/destroy.sh
```

Or manually:

```bash
agentcore remove all -y
agentcore deploy -y --target dev   # deploys empty state, tears down CloudFormation
```

---

## Troubleshooting

| Issue | Solution |
| ----- | -------- |
| `agentcore validate` says "Required file not found: aws-targets.json" | Fresh clone — create it from the template: `cp agentcore/aws-targets.json.template agentcore/aws-targets.json` and fill in your account ID + region. |
| `agentcore validate` says "Deployed state contains target names not present in aws-targets" | The `name` in `aws-targets.json` must match the deployed target in `agentcore/.cli/deployed-state.json` (default: `dev`). If you tore down the stack, reset `.cli/deployed-state.json` to `{"targets": {}}`. |
| `cdk synth`/`deploy` fails with an esbuild error | esbuild's platform-specific binary did not finish installing. Run `npm rebuild esbuild` (or `rm -rf node_modules && npm install`) in `agentcore/cdk/`. |
| Empty `package-lock.json` appears at the project root after `npm install` | Harmless npm quirk (parent dir has no `package.json`). Safe to delete. |
| `agentcore deploy` fails with "S3VectorsConfiguration: required key [IndexArn] not found" | The CDK must explicitly create `AWS::S3Vectors::VectorBucket` and `AWS::S3Vectors::Index` and pass their ARNs/name into the KB's `s3VectorsConfiguration` — CloudFormation does NOT auto-create S3 Vectors resources. Delete the `ROLLBACK_COMPLETE` stack (`aws cloudformation delete-stack --stack-name <stack>`) and redeploy. |
| Agent returns "AccessDeniedException: GetResourceOauth2Token on auth0-m2m" | `.env` has `GATEWAY_AUTH_MODE=CUSTOM_JWT` but the `auth0-m2m` credential was removed. Change to `GATEWAY_AUTH_MODE=AWS_IAM` and redeploy (the deploy script bakes `GATEWAY_AUTH_MODE` into the Runtime env vars). |
| `agentcore deploy` fails on container build | Ensure Docker is running. Check CodeBuild logs in the AWS console. |
| `agentcore dev` says "No agentcore project found" | Run from the project root (not the parent dir). The CLI looks for `agentcore/agentcore.json` in CWD. Verify `runtimes` is not empty in `agentcore.json`. |
| `agentcore dev` Web UI shows "Workload access token has not been set" | The Web UI doesn't send the `X-Amzn-Bedrock-AgentCore-Runtime-User-Id` header that `@requires_access_token` needs under CUSTOM_JWT. Set `GATEWAY_AUTH_MODE=AWS_IAM` in `agentcore/.env.local` and restart, or test via `curl` on port 8082 with the header. |
| Gateway returns 403 | Runtime IAM role needs `bedrock-agentcore:InvokeGateway` (already configured). Check the role trust policy includes `bedrock-agentcore.amazonaws.com`. |
| `publish_ticket.sh` says "Could not find TicketsTopicArn" | Stack not deployed yet, or region mismatch. The stack is in `eu-west-1` — if `AWS_REGION` differs, set `DEPLOY_REGION=eu-west-1`. Run `agentcore status` to verify. |
| Trigger Lambda says "Invalid length for runtimeSessionId" | Session ID must be ≥33 chars; the trigger Lambda generates a compliant ID. If you see this after a manual Lambda code update, ensure you deployed the latest `lambdas/` directory. |
| Trigger Lambda says "AGENT_RUNTIME_ARN: PENDING" | The CDK wires the Runtime ARN post-creation. Run a fresh `agentcore deploy -y --target dev` or set the env var via `aws lambda update-function-configuration`. |
| "The provided model identifier is invalid" during `agentcore dev` | (1) Verify `AWS_REGION=eu-west-1` is set in `agentcore/.env.local`. (2) Verify `AGENT_MODEL_ID` includes the full version (e.g. `us.anthropic.claude-sonnet-4-6`). (3) Check availability: `aws bedrock list-foundation-models --region eu-west-1 --query 'modelSummaries[?contains(modelId, \`claude\`)].modelId'`. |
| Agent returns empty resolution | Check `agentcore logs --since 10m` for errors. Common cause: model access not enabled in the Bedrock console. |
| KB tool returns no results | KB requires a data source + completed ingestion job. Check the KB status in the Bedrock console. |
| Build times out | ARM64 CodeBuild can be slow. The CLI handles retries automatically. |
| Memory events not persisting | Verify `MEMORY_ITINCIDENTAGENTMEMORY_ID` env var is set in the runtime (check `agentcore status`). |
| Online eval deploy fails: "Access denied when accessing index policy for aws/spans" | The stack auto-enables Transaction Search via `transaction_search.py`, but the `/aws/spans` log group can take 10–15 minutes to provision on first deploy. Wait, then redeploy. Fallback: `aws application-signals start-monitoring --region eu-west-1`. To skip eval, set `onlineEvalConfigs: []`. |
| Online eval shows no results | Enable **CloudWatch Transaction Search** in the region; eval requires traces to exist first. |
| Deploy hangs on a custom resource | If a custom-resource Lambda fails to import a module, CloudFormation waits 1 hour. This project uses the CDK Provider framework to prevent that. If it happens, `aws cloudformation cancel-update-stack` then fix the Lambda code. |
| CDK synth "Cannot find asset" | Path resolution issue. The project uses `process.cwd()` instead of `__dirname` for reliable paths in compiled TypeScript. Maintain this pattern if you modify CDK code. |
| CUSTOM_JWT auth fails with "credential not found" | Run `agentcore add credential --name <GATEWAY_OAUTH_PROVIDER_NAME> ...` first. The name must exactly match `GATEWAY_OAUTH_PROVIDER_NAME` in `.env`. |
| Jira MCP returns 401 / "invalid_grant" | The 3LO callback URL on the Atlassian app must exactly match `JiraOauthCallbackUrl` from stack outputs. If consent was never granted, check runtime logs for the consent URL. |
| Jira tools not appearing in agent | Ensure `JIRA_OAUTH_CLIENT_ID` is set in `.env` AND the deploy completed after setting it. Check `agentcore logs` for "Jira integration not configured". |
| "Atlassian consent required" in logs | One-time setup: open the logged URL, authenticate as the Jira user, approve scopes. AgentCore caches the refresh token for future invocations. |
| Agent resolves ticket but Jira issue unchanged | Verify the agent is in Jira mode (`"mode": "jira"` in the response). Check that Jira scopes include `write:jira-work`. |

---

## Known configuration notes

| Item | Detail |
| ---- | ------ |
| **`agentcore.json` `credentials.discoveryUrl`** | Points to `accounts.google.com` — correct when using Google as the OIDC provider. For Auth0, replace with `https://TENANT.auth0.com/.well-known/openid-configuration`. |
| **`agentcore.json` `memories[]`** | A Memory resource (`ITIncidentAgentMemory`, SUMMARIZATION, namespace `incidents/{actorId}/{sessionId}`) is provisioned by the L3 `AgentCoreApplication` construct. The L3 injects `MEMORY_ITINCIDENTAGENTMEMORY_ID`, which `config.py` reads as `MEMORY_ID`. If `memories[]` is emptied, the code degrades to a no-op. SUMMARIZATION namespaces must include `{sessionId}`. |
| **Model ID alignment** | `model/load.py` defaults to `claude-sonnet-4-6`. The deployed runtime gets `AGENT_MODEL_ID` from `agentcore.json` → `runtimes[].envVars[]` (rendered by the L3); the Python default is the local-dev fallback only. Editing `.env` does not change the deployed model — edit `agentcore.json`. |
| **`FAST_MODEL_ID`** | Declared in `agentcore.json` → `runtimes[].envVars[]` (`us.anthropic.claude-haiku-4-5-20251001-v1:0`, fastest/cheapest for LOW priority) and rendered into the runtime by the L3. |
| **Gateway `authorizerType`** | `agentcore.json` declares `AWS_IAM`, but CDK can override to `CUSTOM_JWT` via env var at deploy time. Agent code handles both modes dynamically. |
| **`query-kb` target** | Always present in `agentcore.json` but gracefully removed by CDK `patchMcpSpecArns()` when no KB is available (`SKIP_KB=true` or no `KB_ID`). |
| **Jira MCP transport** | Uses SSE (`sse_client`) while the Gateway uses streamable HTTP (`streamablehttp_client`) — intentional, since Atlassian's server uses the SSE protocol. |
=======
Package/image builds and tests do not establish cloud readiness. Native ARM64
image build/startup, live auth negatives and independently reviewed cloud
verification remain separate gates.
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
