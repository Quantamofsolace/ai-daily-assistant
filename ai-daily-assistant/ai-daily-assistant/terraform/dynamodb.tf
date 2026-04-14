# ============================================================
# dynamodb.tf  — STEP 3a
# WHY THIRD: Lambda needs to know the table name.
#            Create DB before Lambda so Lambda can connect.
# COST: FREE — DynamoDB free tier = 25GB + 200M requests/month
# USE: Saves every chat message so users can see history
# ============================================================

resource "aws_dynamodb_table" "chat_history" {
  name         = "${var.project_name}-chat-history"
  billing_mode = "PAY_PER_REQUEST"  # FREE tier — only pay if you exceed free limits
  hash_key     = "user_id"          # partition key = who is chatting
  range_key    = "timestamp"        # sort key = when they chatted

  # -------------------------------------------------------
  # Table columns (attributes)
  # user_id   = unique ID for each user (e.g. "user_123")
  # timestamp = time of message (e.g. "2024-01-15T10:30:00")
  # -------------------------------------------------------
  attribute {
    name = "user_id"
    type = "S"   # S = String
  }

  attribute {
    name = "timestamp"
    type = "S"   # S = String
  }

  # Auto-delete old chats after 30 days (saves storage = saves money)
  ttl {
    attribute_name = "expires_at"
    enabled        = true
  }

  tags = {
    Name = "${var.project_name}-chat-history"
    # ✏️ CHANGE THIS tag if you want different name
  }
}

# -------------------------------------------------------
# MCP Context Table — stores MCP tool results & context
# This is what makes your project an MCP project!
# -------------------------------------------------------
resource "aws_dynamodb_table" "mcp_context" {
  name         = "${var.project_name}-mcp-context"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "session_id"
  range_key    = "tool_name"

  attribute {
    name = "session_id"
    type = "S"
  }

  attribute {
    name = "tool_name"
    type = "S"
  }

  # Delete MCP context after 1 hour (60 * 60 = 3600 seconds)
  ttl {
    attribute_name = "expires_at"
    enabled        = true
  }

  tags = {
    Name = "${var.project_name}-mcp-context"
  }
}
