#!/usr/bin/env bash
# Publish synthetic input only to a verified deployment (--ticket path optional).
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
<<<<<<< HEAD
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

TICKET_FILE="${1:-$PROJECT_DIR/seed-data/sample_ticket.json}"
# Stack is deployed to eu-west-1; override AWS_REGION if it points elsewhere
REGION="${DEPLOY_REGION:-eu-west-1}"

# Get the SNS topic ARN from CloudFormation outputs
# The stack name follows the AgentCore CLI convention: AgentCore-<ProjectName>-<target>
STACK_NAME="${STACK_NAME:-AgentCore-ITIncidentAgent-dev}"
TOPIC_ARN=$(aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --query "Stacks[0].Outputs[?contains(OutputKey,'TicketsTopicArn')].OutputValue" \
  --output text \
  --region "$REGION" 2>/dev/null || echo "")

if [ -z "$TOPIC_ARN" ] || [ "$TOPIC_ARN" = "None" ]; then
  echo "ERROR: Could not find TicketsTopicArn from stack $STACK_NAME"
  echo "       Make sure the stack is deployed: agentcore deploy -y --target dev"
  echo ""
  echo "       To use a different stack name: STACK_NAME=<name> ./scripts/publish_ticket.sh"
  exit 1
fi

echo "Publishing ticket to: $TOPIC_ARN"
echo "Ticket file: $TICKET_FILE"
echo ""

aws sns publish \
  --topic-arn "$TOPIC_ARN" \
  --message "$(cat "$TICKET_FILE")" \
  --region "$REGION"

echo ""
echo "✅ Ticket published! Check processing with:"
echo "  agentcore logs --since 5m"
=======
exec python3 "$SCRIPT_DIR/lifecycle.py" publish "$@"
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
