# ============================================================
# lambda.tf  — STEP 4
# WHY FOURTH: Lambda needs IAM role (from iam.tf) to exist first.
#             Lambda reads from DynamoDB (from dynamodb.tf).
#             Both must exist before this runs.
# COST: FREE — 1 million requests/month on free tier
# ============================================================

# -------------------------------------------------------
# Zip the Lambda code so AWS can upload it
# Terraform does this automatically from your local file
# -------------------------------------------------------
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../lambda/handler.py"  # path to your Python file
  output_path = "${path.module}/../lambda/handler.zip" # where to save the zip
}

# -------------------------------------------------------
# Lambda Function — the actual serverless function
# -------------------------------------------------------
resource "aws_lambda_function" "ai_assistant" {
  function_name    = "${var.project_name}-handler"
  description      = "AI Daily Assistant — handles chat requests via MCP + Groq"

  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  # source_code_hash makes Lambda update automatically when you change handler.py

  runtime = var.lambda_runtime  # python3.11 from variables.tf
  handler = "handler.lambda_handler"  # filename.function_name

  role    = aws_iam_role.lambda_role.arn  # IAM role from iam.tf

  memory_size = var.lambda_memory   # 128 MB — free tier safe
  timeout     = var.lambda_timeout  # 30 seconds max

  # -------------------------------------------------------
  # Environment Variables — secrets and config for your code
  # These appear as os.environ.get("KEY") in Python
  # -------------------------------------------------------
  environment {
    variables = {
      # ✏️ IMPORTANT: this is where your Groq key is injected
      # It reads from variables.tf → set it there
      GROQ_API_KEY = var.groq_api_key

      # DynamoDB table names — automatically uses what dynamodb.tf created
      CHAT_TABLE = aws_dynamodb_table.chat_history.name
      MCP_TABLE  = aws_dynamodb_table.mcp_context.name

      # ✏️ CHANGE: set your project name for logging
      PROJECT_NAME = var.project_name
    }
  }

  tags = {
    Name = "${var.project_name}-lambda"
  }
}

# -------------------------------------------------------
# CloudWatch Log Group — where Lambda prints debug info
# FREE: 5 GB logs/month
# -------------------------------------------------------
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${aws_lambda_function.ai_assistant.function_name}"
  retention_in_days = 7   # delete logs after 7 days to save space
  # ✏️ CHANGE: increase to 30 if you want longer log history
}
