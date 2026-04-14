# ============================================================
# iam.tf  — STEP 3b (same time as dynamodb.tf)
# WHY THIRD: Lambda needs a permission "badge" (IAM role)
#            to access DynamoDB and write logs.
#            Without this, Lambda gets "Access Denied" errors.
# COST: FREE — IAM has no cost
# ============================================================

# -------------------------------------------------------
# IAM Role — the "badge" Lambda wears to prove who it is
# -------------------------------------------------------
resource "aws_iam_role" "lambda_role" {
  name = "${var.project_name}-lambda-role"

  # This says: "AWS Lambda service is allowed to use this role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# -------------------------------------------------------
# Policy — what Lambda is ALLOWED to do
# -------------------------------------------------------
resource "aws_iam_role_policy" "lambda_policy" {
  name = "${var.project_name}-lambda-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [

      # Permission 1: Lambda can write logs to CloudWatch (for debugging)
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${var.aws_region}:*:*"
      },

      # Permission 2: Lambda can read/write DynamoDB (for chat history)
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",      # save new message
          "dynamodb:GetItem",      # get one message
          "dynamodb:Query",        # get all messages for a user
          "dynamodb:DeleteItem"    # delete old messages
        ]
        Resource = [
          aws_dynamodb_table.chat_history.arn,
          aws_dynamodb_table.mcp_context.arn
        ]
      }

      # ✏️ ADD MORE permissions here if you add more AWS services
    ]
  })
}

# -------------------------------------------------------
# Attach AWS managed policy for basic Lambda execution
# This gives Lambda permission to run at all
# -------------------------------------------------------
resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}
