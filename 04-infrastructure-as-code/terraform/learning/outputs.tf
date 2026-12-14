# Outputs - these display after 'terraform plan' or 'terraform apply'

output "_1_caller_identity" {
  description = "Information about who is running Terraform"
  value = {
    account_id = data.aws_caller_identity.current.account_id
    arn        = data.aws_caller_identity.current.arn
    user_id    = data.aws_caller_identity.current.user_id
  }
}

output "_2_partition_info" {
  description = "AWS partition information"
  value = {
    partition  = data.aws_partition.current.partition
    dns_suffix = data.aws_partition.current.dns_suffix
  }
}

output "_3_region_info" {
  description = "Current AWS region"
  value = {
    name        = data.aws_region.current.name
    description = data.aws_region.current.description
  }
}

output "_4_availability_zones" {
  description = "Available AZs in this region"
  value = {
    names = data.aws_availability_zones.available.names
    count = local.az_count
  }
}

output "_5_computed_values" {
  description = "Values computed from data sources"
  value = {
    account_id    = local.account_id
    partition     = local.partition
    region        = local.region
    example_arn   = local.example_arn
    resource_name = local.resource_name
  }
}

output "_6_how_to_use" {
  description = "Try these in 'terraform console'"
  value       = <<-EOT
    After running 'terraform plan', try these commands in 'terraform console':

    1. Access data source directly:
       data.aws_caller_identity.current.account_id

    2. Access via locals:
       local.account_id

    3. Build custom expressions:
       "arn:$${data.aws_partition.current.partition}:iam::$${data.aws_caller_identity.current.account_id}:role/my-role"

    4. List all AZs:
       data.aws_availability_zones.available.names

    Press Ctrl+C to exit console
  EOT
}
