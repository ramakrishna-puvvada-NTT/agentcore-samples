#!/usr/bin/env bash
# Inspect a synthetic ticket in the verified stack; explicit binding required.
set -euo pipefail
<<<<<<< HEAD

TICKET_ID="${1:?Usage: show_ticket.sh <ticket_id>}"
# Stack is deployed to eu-west-1; override AWS_REGION if it points elsewhere
REGION="${DEPLOY_REGION:-eu-west-1}"
STACK="${STACK_NAME:-AgentCore-ITIncidentAgent-dev}"

TABLE=$(aws cloudformation describe-stacks \
  --stack-name "$STACK" \
  --region "$REGION" \
  --query "Stacks[0].Outputs[?contains(OutputKey,'TicketsTableName')].OutputValue" \
  --output text 2>/dev/null || echo "")

if [ -z "$TABLE" ] || [ "$TABLE" = "None" ]; then
  echo "ERROR: Could not find TicketsTableName from stack $STACK"
  echo "       Try setting STACK_NAME to match your deployed stack."
  exit 1
fi

echo "=== Ticket: $TICKET_ID ==="
echo "Table: $TABLE"
echo ""

aws dynamodb get-item \
  --table-name "$TABLE" \
  --region "$REGION" \
  --key "{\"ticket_id\":{\"S\":\"$TICKET_ID\"}}" \
  --output json | python3 -m json.tool
=======
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec python3 "$SCRIPT_DIR/lifecycle.py" show "$@"
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
