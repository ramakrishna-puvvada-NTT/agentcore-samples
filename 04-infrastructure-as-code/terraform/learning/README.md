# Terraform Data Sources Learning Example

This example demonstrates how Terraform data sources work without creating any real infrastructure.

## What This Does

- Queries AWS for your current identity, region, and partition
- Shows all available attributes from data sources
- Demonstrates using data sources in locals and outputs
- Safe to run - **creates nothing**, only reads information

## How to Run

### Step 1: Initialize Terraform

```bash
cd c:\rama\agentcore-samples\04-infrastructure-as-code\terraform\learning
terraform init
```

### Step 2: Run Plan

```bash
terraform plan
```

Watch for:
- `data.aws_caller_identity.current: Reading...`
- `data.aws_partition.current: Reading...`
- `data.aws_region.current: Reading...`
- Outputs displayed at the end

### Step 3: Explore Interactively

```bash
terraform console
```

Try these commands:

```terraform
> data.aws_caller_identity.current
> data.aws_caller_identity.current.account_id
> data.aws_partition.current.partition
> local.example_arn
> local.resource_name
> data.aws_availability_zones.available.names
```

Press Ctrl+C to exit.

## Key Concepts

### Data Sources vs Resources

- **Data sources READ** existing information (prefix: `data.`)
- **Resources CREATE/MODIFY/DELETE** infrastructure (no prefix)

### Common Data Sources

- `aws_caller_identity` - Who is running terraform?
- `aws_partition` - Which AWS partition? (commercial, govcloud, china)
- `aws_region` - Which region?
- `aws_availability_zones` - What AZs are available?

### How They're Used

1. Query AWS during `terraform plan`
2. Store values in `locals` for reuse
3. Use in resource names, ARNs, and configuration
4. Display in `outputs` or view in `console`

## Understanding the Example Code

### Data Block Syntax

```hcl
data "aws_caller_identity" "current" {}
```

- `data` - Keyword indicating this is a data source
- `"aws_caller_identity"` - Type of data source (provider + resource type)
- `"current"` - Local name you give it
- `{}` - Configuration (empty for this data source, it needs no parameters)

### Accessing Data

Data sources are accessed via `data.<type>.<name>.<attribute>`:

```hcl
data.aws_caller_identity.current.account_id  # Returns: "123456789012"
```

### Using Locals

The example stores data source values in `locals` for cleaner code:

```hcl
locals {
  account_id = data.aws_caller_identity.current.account_id
}
```

Then you can use `local.account_id` throughout your code instead of repeating the full data source reference.

### Building Dynamic Values

Data sources make your infrastructure portable:

```hcl
# Instead of hardcoding:
"arn:aws:s3:::my-bucket-123456789012"

# Use data sources:
"arn:${local.partition}:s3:::my-bucket-${local.account_id}"
```

This works in any AWS account without code changes!

## Comparison with Production Code

This example uses the same patterns as the production code in [../web-search-gateway/main.tf](../web-search-gateway/main.tf):

- Lines 1-2: Query AWS identity
- Lines 5-6: Store in locals
- Line 11: Build ARNs dynamically
- Lines 52, 63: Use in IAM policies

## Exercises

Try these after understanding the basics:

### 1. View Specific Output

```bash
terraform output 1_caller_identity
terraform output 5_computed_values
```

### 2. Explore in Console

```bash
terraform console
> data.aws_caller_identity.current.arn
> local.example_arn
> local.resource_name
```

### 3. Add a New Data Source

Try adding this to `data-sources-example.tf`:

```hcl
# Get the caller's ARN and parse it
output "caller_arn_parts" {
  value = split(":", data.aws_caller_identity.current.arn)
}
```

Then run `terraform plan` to see the result.

## Clean Up

No cleanup needed! This example creates no resources.

You can safely delete this directory when done learning:

```bash
# Optional
rm -rf c:\rama\agentcore-samples\04-infrastructure-as-code\terraform\learning
```

## Next Steps

Once you understand data sources:

1. Look at [../web-search-gateway/main.tf](../web-search-gateway/main.tf) to see how data sources are used in production
2. Read about other AWS data sources in the [Terraform AWS Provider docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
3. Try looking up existing resources in your AWS account (VPCs, IAM roles, etc.)
