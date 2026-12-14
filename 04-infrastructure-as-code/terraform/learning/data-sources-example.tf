# Data Sources Example
# Run: terraform init && terraform plan
#
# This demonstrates how data sources query AWS for information
# without creating any resources.

# Query the current AWS identity (who is running terraform)
data "aws_caller_identity" "current" {}

# Query the AWS partition (aws, aws-us-gov, or aws-cn)
data "aws_partition" "current" {}

# Query the current AWS region
data "aws_region" "current" {}

# Query available availability zones in the region
data "aws_availability_zones" "available" {
  state = "available"
}

# Store commonly-used values in locals for easy reuse
locals {
  # Extract values from data sources
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition
  region     = data.aws_region.current.name

  # Construct an ARN using data source values
  example_arn = "arn:${local.partition}:s3:::my-bucket-${local.account_id}"

  # Build a dynamic name using multiple data sources
  resource_name = "app-${local.region}-${local.account_id}"

  # Count availability zones
  az_count = length(data.aws_availability_zones.available.names)
}
