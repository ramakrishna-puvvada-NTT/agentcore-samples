# IT incident response with Amazon Bedrock AgentCore

A synthetic incident arrives through SNS. A container-based Strands agent looks
up the requester and affected service, consults a runbook and past incidents,
records a justified change request, stores a resolution, and emits a
`TicketResolved` event. A later incident can use the earlier session's Memory
summary to recognize recurrence.

![Architecture](images/high-level-arch.png)

This advanced example uses **AgentCore CLI 1.2.0**, custom CDK infrastructure,
Runtime, Gateway, Memory, Identity, observability and four online evaluators.
It is a **fresh-deployment example**, not a v0 upgrade or legacy-stack adoption
workflow. Offline tests are not deployment or security acceptance.

## Before you start

- Use a disposable, explicitly authorized AWS account/region and **synthetic data
  only**. Model, Memory, Knowledge Base, logging and evaluation calls incur costs.
- Use Node.js 24 LTS, AWS CLI v2, uv 0.9.28 and CLI 1.2.0 locally; use Python 3.12 and the committed
  `uv.lock`. The Runtime image must run on **Linux ARM64**. An AMD64 build does
  not establish that gate.
- Have an authorized operator review the template, effective IAM and dependency
  findings. The CDK scaffold retains stack-level cdk-nag waivers; synthesis is
  not a clean security scan or least-privilege acceptance. Do not force-upgrade
  dependencies to make an audit green.
- Have the account owner prepare [Transaction Search](docs/online-evaluation.md).
  Deployment verifies its actual readiness without changing shared settings by
  default. The helper disables the CLI's automatic account-setting mutation.
- Use an account and Region already bootstrapped for CDK at version 6 or newer with its default qualifier (`hnb659fds`). The caller needs `ssm:GetParameter` on `/cdk-bootstrap/hnb659fds/version`. This helper does not bootstrap accounts.
- The deploy CLI uses a private HOME. For an IAM Identity Center profile, sign in in your normal shell, then export short-lived credentials into a deployment subshell (AWS CLI v2 `aws configure export-credentials --profile PROFILE --format env`). Do not copy the SSO cache or print credentials. Unset `AWS_PROFILE` after exporting. The helper checks the private environment before reserving a stack.
- Choose a unique project name (1–23 alphanumeric characters, starting with a letter) in
  `agentcore/agentcore.json`. Configure optional authentication **before** deploy.
  Never rename a deployed project or discard its state to retry this example.

## Prepare locally

```bash
npm install --prefix .tools --no-save --ignore-scripts @aws/agentcore@1.2.0
export AGENTCORE_CLI="$PWD/.tools/node_modules/.bin/agentcore"
(cd agentcore/cdk && npm ci --ignore-scripts && npm run build)
(cd app/ITIncidentAgent && uv sync --python 3.12 --frozen --no-dev)
app/ITIncidentAgent/.venv/bin/python scripts/package_sdk.py

# Set these to YOUR approved fixture. The project must match agentcore.json.
PROJECT=YourUniqueIT
TARGET=demo
ACCOUNT=111111111111
REGION=us-west-2
python scripts/configure_targets.py --target "$TARGET" --account "$ACCOUNT" --region "$REGION"
BIND=(--project "$PROJECT" --target "$TARGET" --account "$ACCOUNT" --region "$REGION")
```

The scripts require those four explicit values; ambient account/region or stack
name conflicts are rejected. They do not automatically source `.env` files.
See [configuration and commands](docs/commands-reference.md) for optional flags.

## Deploy and follow an incident

Run these commands only after the live prerequisites are approved:

```bash
# Explicitly acknowledge content capture needed by the online evaluators.
# Use only synthetic incidents, profiles, runbooks and (if enabled) Jira issues.
export IT_SAMPLE_EVALUATION_CONTENT=synthetic-only
./scripts/deploy.sh "${BIND[@]}"
./scripts/publish_ticket.sh "${BIND[@]}" --ticket seed-data/sample_ticket.json
./scripts/show_ticket.sh "${BIND[@]}" --ticket-id INC-20260604-001
```

The deploy helper first reserves a **new** CloudFormation stack with CreateStack,
records its StackId, and verifies its identity and owner tags before invoking the
native CLI. It refuses existing/unproven local or remote state. Failed deployment
leaves its reservation and ledger for cleanup; it is not a reason to reset state.

Use a new ticket ID for a new incident; republishing the same ID is a duplicate,
not the cross-session recurrence demonstration.

The agent emits genuine progress stages. `Resolved` requires nonempty output,
successful tool results, EventBridge acceptance and a persisted resolution.
Errors require operator review; a claimed/partially processed incident is not
silently re-run. [Architecture and failure behavior](docs/ARCHITECTURE.md) explains
the boundaries, including non-atomic external side effects.

## Verify the scenario

```bash
./scripts/test-e2e.sh "${BIND[@]}"
```

The full suite submits LOW/HIGH/CRITICAL synthetic incidents, waits for per-session
Memory extraction, and requires correlated tool results, cross-session recall
and all four evaluator outcomes. It retains evidence under `.e2e/` even on
failure. Missing, old, errored or incomplete results fail. `--quick` and
`--no-eval` report **full E2E NOT RUN**, not success. Scores still need review.

## Optional modes

- **Default:** Runtime and Gateway use IAM. No external IdP is needed.
- **Gateway JWT M2M:** [configure the IdP, allowed scopes and runtime token request](docs/custom-jwt-auth-upgrade.md).
  Runtime inbound authentication remains IAM.
- **Jira USER_FEDERATION:** [external secret, consent and tool approval](docs/authentication-guide.md#jira-user_federation).
  Configured Jira requires three approved synthetic issue fixtures for E2E
  (`--jira-events`); it is not silently skipped. No client secret is supplied to
  synthesis. Secret-only rotation uses the
  recorded stack's parameter, not an unrestricted redeployment.
- **Knowledge Base:** created from `kb-docs/` by default. An approved `KB_ID` or
  explicit `SKIP_KB=true` is possible; the full E2E suite still requires query-kb
  and cannot certify a skipped feature.
- **Policy:** both Cedar policies remain **LOG_ONLY**. They do not block actions;
  qualified action/context matching must be reviewed before any enforcement experiment.

## Clean up

```bash
python scripts/lifecycle.py inspect "${BIND[@]}"
./scripts/destroy.sh "${BIND[@]}" --confirm-stack-id '<full recorded StackId>'
```

<<<<<<< HEAD
The deploy script generates `agentcore/aws-targets.json` automatically from
your `.env` values (this file is gitignored since it contains your account ID).

<details>
<summary>If you need to create aws-targets.json manually</summary>

Copy the template and fill in your values. The target name must be `dev`
(matching what's recorded in `agentcore/.cli/deployed-state.json`):

```json
[{"name": "dev", "account": "YOUR_ACCOUNT_ID", "region": "eu-west-1"}]
```

</details>

### Jira Integration (Optional — Atlassian Remote MCP)

| Variable                   | Purpose                                                         | Default                 |
| -------------------------- | --------------------------------------------------------------- | ----------------------- |
| `JIRA_OAUTH_CLIENT_ID`     | Atlassian OAuth 2.0 (3LO) client ID                             | (empty — Jira disabled) |
| `JIRA_OAUTH_CLIENT_SECRET` | Atlassian client secret (stored in AgentCore Identity)          | (empty)                 |
| `JIRA_SITE_URL`            | Atlassian Cloud site (e.g. `https://your-tenant.atlassian.net`) | (empty)                 |
| `JIRA_PROJECT_KEY`         | Jira project key for the issues the agent operates on           | `INC`                   |

When all `JIRA_*` vars are set, the agent connects to the Atlassian Remote MCP
server (`mcp.atlassian.com/v1/sse`) and can read issues, add comments, and
transition status directly in Jira. When unset, the agent uses the DDB mock
ticket store (default path — zero external dependencies).

See "Enable Jira Integration" below for setup steps.

## Deploy

```bash
agentcore deploy -y --target dev
```

This single command:
1. Builds the agent container image (Docker → ECR via CodeBuild)
2. Creates DynamoDB tables, S3 buckets, Lambda tool functions, SNS topic
3. Deploys AgentCore Runtime, Gateway, Memory
4. Wires Lambda ARNs into Gateway targets
5. Enables online evaluation

Expected duration: ~10–15 minutes (container build + resource provisioning).

### Stack Outputs

After deployment, `agentcore status` shows deployed resources. Key outputs:

| Output             | Description                           |
| ------------------ | ------------------------------------- |
| `TicketsTopicArn`  | SNS topic — publish JSON tickets here |
| `TicketsTableName` | DynamoDB table storing ticket state   |
| `AgentRuntimeArn`  | AgentCore Runtime ARN                 |
| `GatewayUrl`       | MCP endpoint of the AgentCore Gateway |
| `MemoryId`         | AgentCore Memory resource ID          |
| `DLQUrl`           | Dead letter queue for failed tickets  |

## Run an End-to-End Demo

```mermaid
sequenceDiagram
    participant You
    participant SNS
    participant Agent
    participant DDB as DynamoDB

    You->>SNS: publish_ticket.sh
    SNS->>Agent: Trigger invokes Runtime
    Agent->>Agent: Diagnose + Resolve
    Agent->>DDB: Write resolution
    You->>DDB: show_ticket.sh
    DDB-->>You: status=Resolved
```

```bash
# 1. Publish the bundled sample ticket (shared drive issue for U-1003)
./scripts/publish_ticket.sh

# 2. Watch the agent process it (recent logs)
agentcore logs --since 5m

# 3. After ~30 seconds, check the resolved ticket
./scripts/show_ticket.sh INC-20260604-001
```

You should see a row with `status=Resolved` and a `resolution_comment` written
by the agent.

### Custom Tickets

Publish your own ticket:

```bash
cat > /tmp/my-ticket.json <<'JSON'
{
  "ticket_id": "INC-CUSTOM-001",
  "requester_id": "U-1002",
  "title": "Outlook search returns nothing",
  "description": "Search box shows empty results on macOS, Outlook version 16.84.",
  "priority": "MEDIUM"
}
JSON

./scripts/publish_ticket.sh /tmp/my-ticket.json
```

**Ticket schema** (required fields):

| Field          | Type   | Notes                                                       |
| -------------- | ------ | ----------------------------------------------------------- |
| `ticket_id`    | string | Unique. Used as Memory `session_id`.                        |
| `requester_id` | string | Must exist in the Users table (see `seed-data/users.json`). |
| `title`        | string | Brief summary of the issue.                                 |
| `description`  | string | Detailed description with symptoms.                         |
| `priority`     | string | `LOW` / `MEDIUM` / `HIGH` / `CRITICAL` (default: `MEDIUM`). |

## Local Development

```bash
# Start the agent locally with hot-reload
agentcore dev

# Test with a simple prompt (no gateway connection needed)
agentcore dev "What can you help me with?"

# Test with a ticket payload (requires gateway deployed)
agentcore dev "$(cat seed-data/sample_ticket.json)"
```

### Port Mapping

`agentcore dev` starts two services:

| Port     | Service                 | Notes                                               |
| -------- | ----------------------- | --------------------------------------------------- |
| **8081** | Web UI (Chat inspector) | Browser-friendly, does NOT forward custom headers   |
| **8082** | Runtime container       | Your agent code; accepts `curl` with custom headers |

> **Important**: The container's internal port 8080 is mapped to **host port 8082**.
> Do NOT curl `localhost:8080` — nothing listens there on the host.

To test the runtime directly (e.g., with CUSTOM_JWT auth that requires a User-Id header):

```bash
curl -N http://localhost:8082/invocations \
  -H "Content-Type: application/json" \
  -H "X-Amzn-Bedrock-AgentCore-Runtime-User-Id: test-user" \
  -d '{"prompt": "What can you help me with?"}'
```

### Environment Variables for Local Dev

The CLI passes `agentcore/.env.local` into the dev container. This file is
**gitignored** — create it manually with your runtime env vars:

```bash
# agentcore/.env.local
AGENT_MODEL_ID=us.anthropic.claude-sonnet-4-6
FAST_MODEL_ID=us.anthropic.claude-haiku-4-5-20251001-v1:0
```

| File                      | Used by                            | Purpose                             |
| ------------------------- | ---------------------------------- | ----------------------------------- |
| `.env`                    | CDK synthesis (`agentcore deploy`) | Account, region, deploy-time config |
| `agentcore/.env.local`    | Dev container (`agentcore dev`)    | Runtime env vars passed to agent    |
| CDK `addPropertyOverride` | Deployed Runtime                   | Production env vars (set at deploy) |

> **Tip**: If you get "model identifier is invalid" during local dev:
> 1. Ensure `AWS_REGION=eu-west-1` is set in `agentcore/.env.local`
> 2. Set `AGENT_MODEL_ID` to a full model ID with version (e.g., `us.anthropic.claude-sonnet-4-6`)
> 3. Verify the model is available in that region with `aws bedrock list-foundation-models --region eu-west-1 --query 'modelSummaries[?contains(modelId, \`claude\`)].modelId'`

## Observability + Evaluation

### Traces and Logs

The agent container includes AWS Distro for OpenTelemetry. Spans and logs
flow to CloudWatch, viewable in the **GenAI Observability** console:

```bash
# View recent runtime logs (last 5 minutes)
agentcore logs --since 5m

# List recent traces
agentcore traces list

# View a specific trace
agentcore traces get <trace_id>
```

### Online Evaluation

This project deploys **Online Evaluation** with 4 built-in evaluators:
- `Correctness` — Did the agent provide accurate information?
- `Helpfulness` — Was the response useful to the user?
- `ToolSelectionAccuracy` — Did the agent choose the right tools?
- `GoalSuccessRate` — Did the agent accomplish the user's goal?

**Configuration**: Defined declaratively in `agentcore/agentcore.json` under `onlineEvalConfigs[]`:

```json
"onlineEvalConfigs": [{
  "name": "ITIncidentAgentEval",
  "agent": "ITIncidentAgent",
  "evaluators": ["Builtin.Correctness", "Builtin.Helpfulness", "Builtin.ToolSelectionAccuracy", "Builtin.GoalSuccessRate"],
  "samplingRate": 100
}]
```

**Important**: Online Evaluation requires **CloudWatch Transaction Search** so that OTEL spans land in the `aws/spans` log group. The stack **enables this automatically** via a custom resource (`lambdas/infra/transaction_search.py`) whenever `onlineEvalConfigs` is non-empty — no manual `aws application-signals start-monitoring` step is needed. The first deploy may take 10-15 minutes for the `/aws/spans` log group to provision before eval results appear.

**To disable Online Evaluation** (e.g., for first-time setup without Transaction Search):
set `onlineEvalConfigs` to `[]` in `agentcore/agentcore.json` and redeploy. With it empty, the Transaction Search custom resource is not created.

**Cost**: Typical agent workload (100 requests/day) costs **$5-15/month**. CloudWatch Transaction Search is optional.

### OpenTelemetry & Tracing (declarative)

OTEL auto-instrumentation is provided by the Dockerfile `CMD`
(`["opentelemetry-instrument", "python", "-m", "main"]`), and the OTEL/X-Ray
environment variables are configured declaratively in `agentcore/agentcore.json`:

```json
"runtimes": [{
  "name": "ITIncidentAgent",
  "envVars": [
    { "name": "_AWS_XRAY_DAEMON_ADDRESS", "value": "localhost:2000" },
    { "name": "_AWS_XRAY_TRACING_ENABLED", "value": "true" },
    { "name": "OTEL_TRACES_EXPORTER", "value": "otlp" },
    { "name": "OTEL_EXPORTER_OTLP_PROTOCOL", "value": "http/protobuf" }
  ]
}]
```

The L3 construct injects these env vars into the Runtime automatically — no imperative CDK code needed. Traces flow to CloudWatch X-Ray and are viewable in the GenAI Observability console.

### Retrieve Evaluation Results

View the continuous online evaluation scores for recent agent invocations:

```bash
python scripts/evaluate.py              # last 1 hour of results
python scripts/evaluate.py --hours 24   # last 24 hours
python scripts/evaluate.py --raw        # JSON output (for piping to jq)
```

Results are also viewable in the CloudWatch GenAI Observability dashboard.

## Inspect What the Agent Did

```bash
# View the resolved ticket
./scripts/show_ticket.sh INC-20260604-001

# Scan change requests created by the agent
aws dynamodb scan --table-name <ChangeRequestsTable> --region $AWS_REGION

# List Memory events for a user
aws bedrock-agentcore list-events \
  --memory-id <MemoryId> \
  --actor-id U-1003 \
  --region $AWS_REGION

# Runtime logs (last 10 minutes)
agentcore logs --since 10m
```

## Customization Guide

### Change the Agent Model

Edit `app/ITIncidentAgent/model/load.py` or set the `AGENT_MODEL_ID` environment
variable. The model must be enabled in your Bedrock console.

```python
# model/load.py — supported models include:
# us.anthropic.claude-sonnet-4-6 (default)
# us.anthropic.claude-haiku-4-5-20251001-v1:0 (faster, cheaper)
# us.meta.llama-4-405b-instruct-v1:0
```

### Modify the System Prompt

Edit the `SYSTEM_PROMPT` in `app/ITIncidentAgent/main.py`. The prompt controls
the agent's workflow — tool calling order, escalation logic, and output format.

### Add a New Tool

1. **Create the Lambda**: Add a new file in `lambdas/tools/my_tool.py`
2. **Create the schema**: Add `tool-schemas/my-tool.json`
3. **Register via CLI**: `agentcore add gateway-target --name my-tool --type lambda-function-arn --tool-schema-file tool-schemas/my-tool.json --gateway ITIncidentGateway --lambda-arn PLACEHOLDER`
4. **Wire in CDK**: Add the Lambda to `infra-construct.ts` and update `lambdaArnMap`
5. **Deploy**: `agentcore deploy -y --target dev`

### Add CUSTOM_JWT Auth (Auth0/OIDC)

Replace AWS_IAM with external identity provider auth:

**Quick way (interactive):**
```bash
./scripts/enable-custom-jwt.sh
```

**Manual way:**
1. Create an M2M application in your IdP (Auth0 free tier recommended for testing)
2. Store credentials in AgentCore Identity (the agent never sees the secret):
   ```bash
   agentcore add credential --name auth0-m2m --type oauth \
     --client-id <CLIENT_ID> --client-secret <CLIENT_SECRET> \
     --discovery-url https://<TENANT>.auth0.com/.well-known/openid-configuration
   ```
3. Set env vars in `.env`:
   ```
   GATEWAY_AUTH_MODE=CUSTOM_JWT
   GATEWAY_OAUTH_PROVIDER_NAME=auth0-m2m
   GATEWAY_OAUTH_AUDIENCE=https://your-api-identifier
   ```
4. Deploy: `agentcore deploy -y --target dev`
5. Test: `./scripts/publish_ticket.sh && agentcore logs --since 5m`
   - Look for: `Using CUSTOM_JWT auth (provider: auth0-m2m)`

> **Important**: The `CLIENT_SECRET` must be stored via `agentcore add credential`,
> NOT in `.env`. AgentCore Identity handles the token exchange securely.

See `docs/custom-jwt-auth-upgrade.md` for detailed setup (including Google, Okta,
Microsoft), testing steps, and troubleshooting.

### Configure Memory

The agent uses **AgentCore Memory** for cross-incident recall: each resolved
ticket is summarized and, on the next ticket from the same requester, prior
summaries are injected into the system prompt so the agent can detect recurring
issues and escalate.

Memory is declared in `agentcore/agentcore.json` under `memories[]`:

```json
"memories": [{
  "name": "ITIncidentAgentMemory",
  "eventExpiryDuration": 30,
  "strategies": [
    { "type": "SUMMARIZATION", "name": "summary_strategy", "namespaces": ["incidents/{actorId}/{sessionId}"] }
  ]
}]
```

**To (re)create this via the CLI** instead of editing JSON by hand:

```bash
agentcore add memory --name ITIncidentAgentMemory --strategies SUMMARIZATION --expiry 30
```

| Flag           | Value / meaning                                                        |
| -------------- | ---------------------------------------------------------------------- |
| `--name`       | `ITIncidentAgentMemory` — becomes the `MEMORY_{NAME}_ID` env var the L3 injects into the Runtime (`MEMORY_ITINCIDENTAGENTMEMORY_ID`), which `config.py` reads as `MEMORY_ID`. |
| `--strategies` | `SUMMARIZATION` — rolls each session into a per-requester summary. Comma-separate to add more (e.g. `SEMANTIC,SUMMARIZATION`). |
| `--expiry`     | Event expiry in days (default 30, min 7, max 365).                     |

After adding, validate and deploy:

```bash
agentcore validate
agentcore deploy -y --target dev
```

> **SUMMARIZATION requires `{sessionId}`:** A `SUMMARIZATION` strategy's
> `namespaces` **must** include the `{sessionId}` placeholder, or `CreateMemory`
> fails validation ("requiring {sessionId} as a mandatory part of namespace").
> This project uses `incidents/{actorId}/{sessionId}`.

> **Namespace alignment (important):** `memory/enrichment.py` retrieves with the
> prefix `incidents/{requester_id}` (i.e. `incidents/{actorId}`). Because
> `retrieve_memories` does **prefix** matching, the session-scoped namespace
> `incidents/{actorId}/{sessionId}` is still fully matched by that prefix — so
> retrieval returns all of a requester's session summaries. If you change the
> strategy's `namespaces` in `agentcore.json`, keep the `incidents/{actorId}/...`
> prefix (or update `retrieve_past_incidents()` to match), or retrieval returns
> nothing.

> **Disable / no-op behavior:** If `memories[]` is empty (and no `MEMORY_ID` is
> set), the agent's Memory code degrades gracefully to a no-op — tickets are
> still resolved, just without cross-incident recall. Remove it with
> `agentcore remove memory --name ITIncidentAgentMemory`.

**Local dev:** Memory is not available during `agentcore dev`. To test against
the deployed Memory resource locally, set `MEMORY_ID=<deployed-id>` in
`agentcore/.env.local` (get the ID from `agentcore status` or the `MemoryId`
stack output).

### Add a Knowledge Base

The Knowledge Base is **auto-created** by default using S3 Vectors (fully managed,
zero prerequisites). The deployment creates:
- A Bedrock Knowledge Base with `amazon.titan-embed-text-v2:0` embeddings
- An S3 data source pointing to the `kb-docs/` runbook files
- The `query-kb` Lambda tool registered in the gateway

**Ingestion runs automatically on deploy.** The seeder custom resource calls
`start_ingestion_job` once the KB and data source are created (it receives both
the `KnowledgeBaseId` and `DataSourceId`), so the runbook documents are indexed
without any manual step.

If you ever need to re-index manually (e.g., after editing `kb-docs/` without a
redeploy), you can trigger ingestion directly:

```bash
# Get the KB ID + data source ID from stack outputs
agentcore status

aws bedrock-agent start-ingestion-job \
  --knowledge-base-id <KB_ID from output> \
  --data-source-id <DataSourceId from output> \
  --region $AWS_REGION
```

**To use a pre-existing KB instead:**
Set `KB_ID=<your-kb-id>` in `.env` before deploying. Note: auto-ingestion only
applies to the stack-created KB; for a reused KB, manage ingestion yourself.

**To disable the KB tool entirely:**
Set `SKIP_KB=true` in `.env`.

### Scale for Production

- Set `DESTROY_ON_DELETE=false` to retain data on stack updates
- Switch `exceptionLevel` from `DEBUG` to `NONE` in `agentcore.json`
- Reduce online eval `sampling-rate` (e.g. 10% instead of 100%)
- Add VPC networking: set `networkMode: "VPC"` with subnet/security group IDs
- Enable CloudWatch Alarms notifications (add SNS action to the alarms in `infra-construct.ts`)
- Switch Policy Engine from `LOG_ONLY` to `ENFORCE` mode for production access control
- Adjust cost routing thresholds (e.g., route MEDIUM to Haiku, only HIGH/CRITICAL to Sonnet)

### Gateway: MCP Server Target (alternative to direct SSE for Jira)

Instead of connecting directly to the Atlassian Remote MCP server from agent code,
you can register it as a **Gateway mcpServer target**. The Gateway then handles:
- Outbound OAuth for the remote MCP server
- Tool discovery + semantic search across ALL tools (Lambda + Jira)
- Single MCP connection from the agent
- Policy Engine access control on Jira tools too

```bash
agentcore add gateway-target \
  --name jira-tools \
  --type mcp-server \
  --endpoint https://mcp.atlassian.com/v1/sse \
  --gateway ITIncidentGateway \
  --outbound-auth oauth \
  --credential-name jira-3lo
```

**Limitation**: Gateway mcpServer targets support OAuth Client Credentials (2LO)
but NOT Authorization Code (3LO). For user-delegated access (acting as a specific
Jira user), use the direct SSE connection pattern shown in `mcp_client/jira.py`.

### Gateway: Lambda Interceptors (audit + sanitization)

Add request/response interceptors for production hardening:

```typescript
// In cdk-stack.ts, when creating/updating the gateway:
interceptorConfigurations: [
  {
    interceptor: { lambda: { arn: auditLogFn.functionArn } },
    interceptionPoints: ['REQUEST'],  // Log every tool call
  },
  {
    interceptor: { lambda: { arn: responseSanitizer.functionArn } },
    interceptionPoints: ['RESPONSE'],  // Scrub sensitive data
  },
]
```

Use cases:
- **REQUEST interceptor**: Audit trail of every tool call (who, what, when)
- **RESPONSE interceptor**: Redact PII from tool responses before they reach the agent
- **Both**: Rate limiting, circuit breaking, cost metering

## Project Structure

```mermaid
graph TD
    classDef config fill:#6366F1,color:#fff
    classDef agent fill:#10B981,color:#fff
    classDef lambda fill:#F59E0B,color:#000
    classDef docs fill:#8B5CF6,color:#fff
    classDef scripts fill:#64748B,color:#fff

    ROOT[ITIncidentAgent/]

    ROOT --> AC[agentcore/]:::config
    AC --> ACJ[agentcore.json]
    AC --> CDK[cdk/lib/]
    CDK --> CDKS[cdk-stack.ts]
    CDK --> CDKI[infra-construct.ts]

    ROOT --> APP[app/ITIncidentAgent/]:::agent
    APP --> MAIN[main.py]
    APP --> MCP_C[mcp_client/]
    APP --> MEM[memory/]
    APP --> MDL[model/load.py]

    ROOT --> LAM[lambdas/]:::lambda
    LAM --> TOOLS[tools/]
    LAM --> TRIG[trigger/]
    TOOLS --> LU[lookup_user.py]
    TOOLS --> GP[get_process_info.py]
    TOOLS --> CR[create_change_request.py]
    TOOLS --> QK[query_kb.py]

    ROOT --> KBD[kb-docs/]:::docs
    ROOT --> SEED[seed-data/]:::docs
    ROOT --> SCR[scripts/]:::scripts
```

<details>
<summary>Full tree</summary>

```
ITIncidentAgent/
├── agentcore/                      # CLI configuration (source of truth)
│   ├── agentcore.json              # Runtime, Gateway, Memory, Eval config
│   ├── aws-targets.json            # Deployment target (account + region)
│   └── cdk/                        # CDK infrastructure
│       └── lib/
│           ├── cdk-stack.ts        # Main stack (AgentCore + Infra integrated)
│           └── infra-construct.ts  # DynamoDB, S3, Lambdas, SNS, alarms
├── app/ITIncidentAgent/            # Agent code (deployed to Runtime container)
│   ├── main.py                     # Entrypoint — dual-path (ticket + Jira) + prompt mode
│   ├── Dockerfile                  # Container image definition
│   ├── mcp_client/client.py        # Gateway MCP client + multi-MCP aggregation
│   ├── mcp_client/jira.py          # Atlassian Remote MCP client (opt-in, 3LO auth)
│   ├── memory/session.py           # AgentCore Memory session manager
│   ├── memory/enrichment.py        # Past-incident retrieval + episode recording
│   └── model/load.py               # Bedrock model loader (cost routing)
├── lambdas/                        # Lambda function implementations
│   ├── tools/                      # Gateway tool targets
│   │   ├── lookup_user.py          # User profile + recent incidents
│   │   ├── get_process_info.py     # Service/process asset catalog
│   │   ├── create_change_request.py # Record corrective actions
│   │   └── query_kb.py             # Knowledge Base retrieval wrapper
│   └── trigger/
│       └── ticket_event_handler.py # SNS → DDB → invoke Runtime
├── tool-schemas/                   # JSON tool schemas for gateway targets
├── kb-docs/                        # Knowledge base runbook documents
├── seed-data/                      # DynamoDB seed data
│   ├── users.json                  # 3 sample users with quotas
│   ├── processes.json              # 3 sample services (VPN, shared drive, Outlook)
│   └── sample_ticket.json          # Sample ticket for testing
└── scripts/
    ├── deploy.sh                   # Deploy everything
    ├── destroy.sh                  # Tear down all resources
    ├── publish_ticket.sh           # Submit a ticket to SNS
    ├── show_ticket.sh              # Check ticket resolution in DDB
    └── evaluate.py                 # Retrieve online evaluation results
```

</details>

## Enable Jira Integration (Optional)

Connect the agent to a real Jira instance via the Atlassian Remote MCP server.
When enabled, the agent reads issues, adds resolution comments, and transitions
status directly in Jira — no mock DDB tickets needed.

### Prerequisites

1. An Atlassian Cloud site with a Jira project
2. An OAuth 2.0 (3LO) app at [developer.atlassian.com](https://developer.atlassian.com/console/myapps/)

### Setup

1. **Create the OAuth app** → "Create" → "OAuth 2.0 integration"
2. **Add scopes** (Permissions → Jira API):
   - `read:me`, `read:jira-user`, `read:jira-work`, `write:jira-work`, `offline_access`
3. **Set env vars** in `.env`:
   ```
   JIRA_OAUTH_CLIENT_ID=your-client-id
   JIRA_OAUTH_CLIENT_SECRET=your-client-secret
   JIRA_SITE_URL=https://your-tenant.atlassian.net
   JIRA_PROJECT_KEY=INC
   ```
4. **Deploy**: `agentcore deploy -y --target dev`
5. **Add callback URL**: After deploy, copy the `JiraOauthCallbackUrl` stack output
   into the Atlassian app's "Callback URL" field.
6. **One-time consent**: The first invocation will log a consent URL. Open it,
   authenticate as the Jira user the agent should act as, and approve the scopes.
   AgentCore caches the refresh token — subsequent runs are non-interactive.

### Testing

```bash
# Publish a Jira issue-key event (the issue must already exist in Jira)
./scripts/publish_ticket.sh seed-data/sample_jira_event.json

# Watch agent resolve it
agentcore logs --since 5m

# Check the Jira issue — should have a resolution comment + status transition
```

### How It Works

The agent connects to **two MCP servers simultaneously**:
- **AgentCore Gateway** (streamable HTTP) — internal tools (lookup_user, query_kb, etc.)
- **Atlassian Remote MCP** (SSE at `mcp.atlassian.com/v1/sse`) — Jira tools

Tools from both are aggregated into a single Strands Agent. The system prompt
instructs the agent to use Jira tools (prefixed with `jira___`) for reading
issues and writing resolutions, and Gateway tools for internal diagnosis.

## Cleanup

```bash
./scripts/destroy.sh
```

Or manually:

```bash
agentcore remove all -y
agentcore deploy -y --target dev   # deploys empty state, tears down CloudFormation
```

## Troubleshooting

| Issue                                                                                       | Solution                                                                                                                                                                                                                                                                                                                                                                                          |
| ------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `agentcore validate` says "Required file not found: aws-targets.json"                       | Fresh clone — create it from the template: `cp agentcore/aws-targets.json.template agentcore/aws-targets.json` and fill in your account ID + region.                                                                                                                                                                                                                                              |
| `agentcore validate` says "Deployed state contains target names not present in aws-targets" | The `name` in `aws-targets.json` must match the deployed target in `agentcore/.cli/deployed-state.json` (default: `dev`). If you tore down the stack, reset `.cli/deployed-state.json` to `{"targets": {}}`.                                                                                                                                                                                  |
| `cdk synth`/`deploy` fails with an esbuild error                                            | esbuild's platform-specific binary did not finish installing. Run `npm rebuild esbuild` (or `rm -rf node_modules && npm install`) in `agentcore/cdk/`.                                                                                                                                                                                                                                                                          |
| Empty `package-lock.json` appears at the project root after `npm install`                   | Harmless npm quirk (parent dir has no `package.json`). Safe to delete.                                                                                                                                                                                                                                                                                                                            |
| `agentcore deploy` fails with "S3VectorsConfiguration: required key [IndexArn] not found"   | The CDK code must explicitly create `AWS::S3Vectors::VectorBucket` and `AWS::S3Vectors::Index` resources and pass their ARNs/name into the KB's `s3VectorsConfiguration`. CloudFormation does NOT auto-create S3 Vectors resources (the console's "quick create" doesn't apply to CFN). Delete the ROLLBACK_COMPLETE stack (`aws cloudformation delete-stack --stack-name <stack>`) and redeploy. |
| Agent returns "AccessDeniedException: GetResourceOauth2Token on auth0-m2m"                  | `.env` has `GATEWAY_AUTH_MODE=CUSTOM_JWT` but the `auth0-m2m` credential was removed. Change to `GATEWAY_AUTH_MODE=AWS_IAM` in `.env` and redeploy. The deploy script sources `.env` and bakes `GATEWAY_AUTH_MODE` into the Runtime's env vars.                                                                                                                                                   |
| `agentcore deploy` fails on container build                                                 | Ensure Docker is running. Check CodeBuild logs in the AWS console.                                                                                                                                                                                                                                                                                                                                |
| `agentcore dev` says "No agentcore project found"                                           | Run from `ITIncidentAgent/` (not the parent dir). The CLI looks for `agentcore/agentcore.json` in CWD. Verify `runtimes` array is not empty in `agentcore.json`.                                                                                                                                                                                                                                  |
| `agentcore dev` Web UI shows "Workload access token has not been set"                       | The agent is using `GATEWAY_AUTH_MODE=CUSTOM_JWT` but the Web UI or client oesn't send the `X-Amzn-Bedrock-AgentCore-Runtime-User-Id` header required for `@requires_access_token`. Fix: set `GATEWAY_AUTH_MODE=AWS_IAM` in `agentcore/.env.local` and restart, or test via `curl` on port 8082 with the header (see Local Development → Port Mapping).                                           |
| Gateway returns 403                                                                         | Runtime IAM role needs `bedrock-agentcore:InvokeGateway` permission (already configured). Check that the role trust policy includes `bedrock-agentcore.amazonaws.com`.                                                                                                                                                                                                                            |
| `publish_ticket.sh` says "Could not find TicketsTopicArn"                                   | Stack not deployed yet, or region mismatch. The stack is in `eu-west-1` — if `AWS_REGION` is different, set `DEPLOY_REGION=eu-west-1`. Run `agentcore status` to verify.                                                                                                                                                                                                                          |
| Trigger Lambda says "Invalid length for runtimeSessionId"                                   | Session ID must be ≥33 chars; the trigger Lambda generates a compliant ID. If you see this after a manual Lambda code update, ensure you deployed the latest `lambdas/` directory.                                                                                                                                                                                                                          |
| Trigger Lambda says "AGENT_RUNTIME_ARN: PENDING"                                            | The CDK wires the Runtime ARN post-creation. Run a fresh `agentcore deploy -y --target dev` or manually set the env var via `aws lambda update-function-configuration`.                                                                                                                                                                                                                                        |
| "The provided model identifier is invalid" during `agentcore dev`                           | (1) Verify `AWS_REGION=eu-west-1` is set in `agentcore/.env.local`. (2) Verify `AGENT_MODEL_ID` includes the full version (e.g., `us.anthropic.claude-sonnet-4-6`, not truncated). (3) Check model availability: `aws bedrock list-foundation-models --region eu-west-1 --query 'modelSummaries[?contains(modelId, \`claude\`)].modelId'`.                                            |
| Agent returns empty resolution                                                              | Check `agentcore logs --since 10m` for errors. Common cause: model access not enabled in Bedrock console.                                                                                                                                                                                                                                                                                         |
| KB tool returns no results                                                                  | KB requires a data source + completed ingestion job. Check the KB status in the Bedrock console.                                                                                                                                                                                                                                                                                                  |
| Build times out                                                                             | ARM64 CodeBuild can be slow. The CLI handles retries automatically.                                                                                                                                                                                                                                                                                                                               |
| Memory events not persisting                                                                | Verify `MEMORY_ITINCIDENTAGENTMEMORY_ID` env var is set in runtime (check `agentcore status`).                                                                                                                                                                                                                                                                                                    |
| Online eval deploy fails: "Access denied when accessing index policy for aws/spans"         | The stack auto-enables Transaction Search via the `transaction_search.py` custom resource, but the `/aws/spans` log group can take 10-15 minutes to provision on first deploy. Wait, then redeploy. If it persists, manually run `aws application-signals start-monitoring --region eu-west-1` as a fallback. To skip online eval, set `onlineEvalConfigs: []` in `agentcore.json`. |
| Online eval shows no results                                                                | Enable **CloudWatch Transaction Search** in the region. Eval requires traces to exist first.                                                                                                                                                                                                                                                                                                      |
| Deploy hangs on custom resource                                                             | If a custom resource Lambda fails to import a module, CloudFormation waits 1 hour. This project uses CDK Provider framework to prevent this. If it happens, use `aws cloudformation cancel-update-stack` then fix the Lambda code.                                                                                                                                                                |
| CDK synth "Cannot find asset"                                                               | Path resolution issue. The project uses `process.cwd()` instead of `__dirname` for reliable paths in compiled TypeScript. If you modify CDK code, maintain this pattern.                                                                                                                                                                                                                          |
| CUSTOM_JWT auth fails with "credential not found"                                           | Run `agentcore add credential --name <GATEWAY_OAUTH_PROVIDER_NAME> ...` first. The name must exactly match `GATEWAY_OAUTH_PROVIDER_NAME` in your `.env`.                                                                                                                                                                                                                                          |
| Jira MCP returns 401 / "invalid_grant"                                                      | The 3LO callback URL on the Atlassian app must exactly match `JiraOauthCallbackUrl` from stack outputs. If consent was never granted, check runtime logs for the consent URL.                                                                                                                                                                                                                     |
| Jira tools not appearing in agent                                                           | Ensure `JIRA_OAUTH_CLIENT_ID` is set in `.env` AND the deploy completed after setting it. Check `agentcore logs` for "Jira integration not configured" messages.                                                                                                                                                                                                                                  |
| "Atlassian consent required" in logs                                                        | One-time setup: open the logged URL, authenticate as the Jira user, approve scopes. AgentCore caches the refresh token for all future invocations.                                                                                                                                                                                                                                                |
| Agent resolves ticket but Jira issue unchanged                                              | Verify the agent is running in Jira mode (`"mode": "jira"` in response). Check that Jira scopes include `write:jira-work`.                                                                                                                                                                                                                                                                        |

## Design Decisions

This project makes specific architectural choices (Lambda tools vs inline,
SNS trigger pattern, SUMMARIZATION memory, single CDK stack, etc.) for deliberate
reasons. For the full rationale behind each decision, see
**[docs/design-decisions.md](docs/design-decisions.md)**.

## Contributing

We welcome contributions! Please see the repository-level
[CONTRIBUTING.md](../../CONTRIBUTING.md) for guidelines on reporting bugs,
submitting pull requests, and code standards.

**Quick links:**
- 🐛 [Report a bug](https://github.com/aws-samples/amazon-bedrock-agentcore-samples/issues/new?labels=bug&template=bug_report.md)
- 💡 [Request a feature](https://github.com/aws-samples/amazon-bedrock-agentcore-samples/issues/new?labels=enhancement&template=feature_request.md)
- 💬 [Ask a question / start a discussion](https://github.com/aws-samples/amazon-bedrock-agentcore-samples/discussions)

## Security

Please do **not** open public GitHub issues for security concerns — use the
[AWS vulnerability reporting page](http://aws.amazon.com/security/vulnerability-reporting/).

## License

This project is licensed under the **Apache License 2.0** — see the repository-level
[LICENSE](../../LICENSE) for the full text.

## Further Reading

- [Amazon Bedrock AgentCore Documentation](https://docs.aws.amazon.com/bedrock-agentcore/)
- [AgentCore CLI Reference](https://github.com/aws/agentcore-cli)
- [Strands Agents SDK](https://github.com/strands-agents/strands-agents-python)
- [AgentCore CDK Constructs](https://github.com/aws/agentcore-l3-cdk-constructs)

## Disclaimer

The examples provided in this repository are for experimental and educational
purposes only. They demonstrate concepts and techniques but are not intended for
direct use in production environments. Make sure to have Amazon Bedrock Guardrails
in place to protect against [prompt injection](https://docs.aws.amazon.com/bedrock/latest/userguide/prompt-injection.html).
=======
Deletion verifies caller identity, stack tags and full StackId, inventories
resources, and waits for confirmed deletion. Denial, timeout or failed provider
cleanup is an error. The ledger and CLI state remain. Inspect retained data,
Jira ownership records, CLI-managed credentials, logs and images separately;
**stack deletion is not complete cleanup**. Shared Transaction Search and
bootstrap resources are retained. [Lifecycle details](docs/cli-v1-migration.md).

## Further reading

[Architecture](docs/ARCHITECTURE.md) · [Design decisions](docs/design-decisions.md) ·
[Authentication](docs/authentication-guide.md) · [Evaluation](docs/online-evaluation.md) ·
[Command reference](docs/commands-reference.md) · [CDK](agentcore/cdk/README.md)
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
