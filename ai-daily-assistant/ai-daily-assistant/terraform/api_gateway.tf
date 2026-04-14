# ============================================================
# api_gateway.tf  — STEP 5a
# WHY FIFTH: API Gateway needs Lambda to exist first —
#            it creates a public URL that calls your Lambda.
# COST: FREE — 1 million HTTP requests/month
# USE: Gives you a URL like:
#      https://abc123.execute-api.ap-south-1.amazonaws.com/chat
# ============================================================

# -------------------------------------------------------
# API Gateway v2 (HTTP API — simpler and cheaper than REST API)
# -------------------------------------------------------
resource "aws_apigatewayv2_api" "main" {
  name          = "${var.project_name}-api"
  protocol_type = "HTTP"   # use HTTP API (cheaper than REST API)
  description   = "AI Daily Assistant API"

  # CORS settings — allows your website to call this API
  cors_configuration {
    # ✏️ CHANGE: replace * with your S3 website URL after deploying
    # e.g. "http://ai-daily-assistant-website.s3-website.ap-south-1.amazonaws.com"
    allow_origins = ["*"]
    allow_methods = ["POST", "OPTIONS"]
    allow_headers = ["Content-Type"]
    max_age       = 300
  }
}

# -------------------------------------------------------
# Integration — connects API Gateway to Lambda
# -------------------------------------------------------
resource "aws_apigatewayv2_integration" "lambda" {
  api_id             = aws_apigatewayv2_api.main.id
  integration_type   = "AWS_PROXY"       # pass request directly to Lambda
  integration_uri    = aws_lambda_function.ai_assistant.invoke_arn
  integration_method = "POST"
  payload_format_version = "2.0"         # newer format, handles CORS better
}

# -------------------------------------------------------
# Route — defines which URL path calls the Lambda
# POST /chat → Lambda
# -------------------------------------------------------
resource "aws_apigatewayv2_route" "chat" {
  api_id    = aws_apigatewayv2_api.main.id
  route_key = "POST /chat"   # ✏️ CHANGE: rename /chat if you want different path
  target    = "integrations/${aws_apigatewayv2_integration.lambda.id}"
}

# -------------------------------------------------------
# Stage — like a "version" of your API ($default = live)
# -------------------------------------------------------
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.main.id
  name        = "$default"
  auto_deploy = true   # auto-deploys when you make changes

  # Access logs for debugging
  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_logs.arn
  }
}

# -------------------------------------------------------
# Permission — allows API Gateway to invoke (run) Lambda
# Without this, API Gateway would be blocked from calling Lambda
# -------------------------------------------------------
resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ai_assistant.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

# -------------------------------------------------------
# CloudWatch Log Group for API Gateway
# -------------------------------------------------------
resource "aws_cloudwatch_log_group" "api_logs" {
  name              = "/aws/apigateway/${var.project_name}"
  retention_in_days = 7
}
