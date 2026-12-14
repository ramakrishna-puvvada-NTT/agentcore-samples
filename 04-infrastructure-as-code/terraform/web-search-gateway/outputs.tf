locals {
  gateway_url_trimmed = trimsuffix(aws_bedrockagentcore_gateway.web_search.gateway_url, "/")

  # Normalize to the MCP endpoint. The control plane's `gatewayUrl` already ends
  # in /mcp in most cases, but the related `endpoint` field does not — so guard
  # rather than assume, and avoid a 404 mid-demo.
  mcp_endpoint = endswith(local.gateway_url_trimmed, "/mcp") ? local.gateway_url_trimmed : "${local.gateway_url_trimmed}/mcp"
}

output "gateway_id" {
  description = "Gateway identifier."
  value       = aws_bedrockagentcore_gateway.web_search.gateway_id
}

output "gateway_arn" {
  description = "Gateway ARN. This is the resource callers need InvokeGateway on."
  value       = aws_bedrockagentcore_gateway.web_search.gateway_arn
}

output "gateway_url" {
  description = "Raw Gateway URL as returned by the service."
  value       = aws_bedrockagentcore_gateway.web_search.gateway_url
}

output "mcp_endpoint" {
  description = "Gateway MCP endpoint to POST tools/list and tools/call to. Normalized to end in /mcp."
  value       = local.mcp_endpoint
}

output "target_id" {
  description = "Web Search gateway target identifier."
  value       = aws_bedrockagentcore_gateway_target.web_search.target_id
}

output "tool_name" {
  description = "The tool name the calling agent sees over MCP (<target_name>___WebSearch)."
  value       = local.tool_name
}

output "gateway_service_role_arn" {
  description = "Gateway service role (outbound auth to the Web Search backend)."
  value       = aws_iam_role.gateway_service.arn
}

output "demo_caller_role_arn" {
  description = "Least-privilege role to assume when calling the Gateway."
  value       = aws_iam_role.demo_caller.arn
}

output "connector_version" {
  description = "Pinned Web Search connector version."
  value       = var.connector_version
}

output "domain_governance" {
  description = "Target-level domain filters in effect. Hidden from the calling agent and applied to every request."
  value = {
    include = var.domain_include
    exclude = var.domain_exclude
    active  = length(local.domain_filter) > 0
  }
}

output "demo_command" {
  description = "Ready-to-run command that proves Web Search works end to end."
  value       = "python3 scripts/confirm-web-search.py --query \"What are the top AI news headlines today?\""
}

# ===========================================================================
# Debug Outputs - Remove after debugging
# ===========================================================================

output "debug_data_sources" {
  description = "Debug: Raw values from AWS data sources"
  value = {
    # aws_caller_identity
    caller_account_id = data.aws_caller_identity.current.account_id
    caller_arn        = data.aws_caller_identity.current.arn
    caller_user_id    = data.aws_caller_identity.current.user_id

    # aws_partition
    partition  = data.aws_partition.current.partition
    dns_suffix = data.aws_partition.current.dns_suffix
  }
}

output "debug_locals" {
  description = "Debug: All computed local values"
  value = {
    account_id          = local.account_id
    partition           = local.partition
    web_search_tool_arn = local.web_search_tool_arn
    domain_filter       = local.domain_filter
    parameter_values    = local.parameter_values
    tool_name           = local.tool_name
  }
}

output "debug_resource_names" {
  description = "Debug: Names that will be assigned to created resources"
  value = {
    gateway_role_name   = "${var.name_prefix}-gateway-role"
    gateway_policy_name = "${var.name_prefix}-gateway-policy"
    gateway_name        = "${var.name_prefix}-gateway"
    demo_caller_role    = "${var.name_prefix}-demo-caller"
    demo_policy_name    = "${var.name_prefix}-demo-policy"
  }
}

output "debug_iam_arns" {
  description = "Debug: ARN patterns used in IAM conditions"
  value = {
    source_account     = local.account_id
    gateway_source_arn = "arn:${local.partition}:bedrock-agentcore:${var.region}:${local.account_id}:gateway/*"
    web_search_tool_arn = local.web_search_tool_arn
  }
}

output "debug_variables" {
  description = "Debug: Input variable values"
  value = {
    region                        = var.region
    name_prefix                   = var.name_prefix
    target_name                   = var.target_name
    connector_version             = var.connector_version
    domain_include                = var.domain_include
    domain_exclude                = var.domain_exclude
    mcp_supported_versions        = var.mcp_supported_versions
    existing_caller_principal_arn = var.existing_caller_principal_arn
  }
}
