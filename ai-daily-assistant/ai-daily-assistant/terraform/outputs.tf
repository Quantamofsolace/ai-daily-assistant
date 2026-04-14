# ============================================================
# outputs.tf  — STEP 5c (last file)
# WHY LAST: Outputs reference everything else.
#           After "terraform apply" runs, these values
#           are printed in terminal so you know your URLs.
# ============================================================

# -------------------------------------------------------
# Your website URL — open this in browser to use the app
# -------------------------------------------------------
output "website_url" {
  description = "Open this URL in browser to use your AI assistant"
  value       = "http://${aws_s3_bucket_website_configuration.website.website_endpoint}"
}

# -------------------------------------------------------
# Your API URL — paste this into index.html
# -------------------------------------------------------
output "api_url" {
  description = "Your API endpoint URL — paste this in website/index.html"
  value       = "${aws_apigatewayv2_stage.default.invoke_url}/chat"
}

# -------------------------------------------------------
# Lambda function name — useful for checking logs
# -------------------------------------------------------
output "lambda_function_name" {
  description = "Lambda function name — use this to check CloudWatch logs"
  value       = aws_lambda_function.ai_assistant.function_name
}

# -------------------------------------------------------
# DynamoDB table names
# -------------------------------------------------------
output "chat_table_name" {
  description = "DynamoDB chat history table name"
  value       = aws_dynamodb_table.chat_history.name
}

output "mcp_table_name" {
  description = "DynamoDB MCP context table name"
  value       = aws_dynamodb_table.mcp_context.name
}

# -------------------------------------------------------
# S3 bucket name — useful for CI/CD deployment
# -------------------------------------------------------
output "s3_bucket_name" {
  description = "S3 bucket name — used in GitHub Actions to upload files"
  value       = aws_s3_bucket.website.bucket
}

# -------------------------------------------------------
# AWS region reminder
# -------------------------------------------------------
output "region" {
  description = "AWS region where everything is deployed"
  value       = var.aws_region
}
