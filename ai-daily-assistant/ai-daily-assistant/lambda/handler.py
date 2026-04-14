# ============================================================
# lambda/handler.py
# WHY: This is the BRAIN of your project.
#      When user asks a question → API Gateway calls this →
#      This calls Groq AI + MCP tools → returns answer
# ============================================================

import json
import os
import boto3
import urllib.request
import urllib.error
from datetime import datetime, timezone

# -------------------------------------------------------
# Setup — runs once when Lambda starts (not every request)
# -------------------------------------------------------

# Connect to DynamoDB (free)
dynamodb = boto3.resource("dynamodb", region_name="ap-south-1")

# ✏️ CHANGE: these table names must match your dynamodb.tf
CHAT_TABLE  = os.environ.get("CHAT_TABLE",  "ai-daily-assistant-chat-history")
MCP_TABLE   = os.environ.get("MCP_TABLE",   "ai-daily-assistant-mcp-context")

# Groq API key from Lambda environment variable (set in lambda.tf)
GROQ_API_KEY = os.environ.get("GROQ_API_KEY", "")

# ✏️ CHANGE: swap model name if you want different AI
# Free models on Groq: llama3-8b-8192, llama3-70b-8192, mixtral-8x7b-32768
GROQ_MODEL = "llama3-8b-8192"


# -------------------------------------------------------
# MCP Tools — extra abilities you give to the AI
# Each tool does one specific task
# -------------------------------------------------------

def mcp_get_daily_tip() -> str:
    """MCP Tool 1: gives AI a helpful daily tip to share"""
    tips = [
        "Drink 8 glasses of water today!",
        "Take a 5 minute walk every hour.",
        "Write down 3 things you are grateful for.",
        "Reply to that email you have been putting off.",
        "Eat a fruit or vegetable with your next meal.",
    ]
    import random
    return random.choice(tips)


def mcp_get_current_time() -> str:
    """MCP Tool 2: gives AI the current date and time"""
    now = datetime.now(timezone.utc)
    return now.strftime("Today is %A, %B %d %Y. Time is %H:%M UTC.")


def mcp_get_weather_tip(city: str = "Hyderabad") -> str:
    """
    MCP Tool 3: basic weather context
    ✏️ CHANGE: replace with real weather API call if you want live weather
    Free weather API: https://open-meteo.com (no key needed!)
    """
    # ✏️ OPTIONAL: call open-meteo.com here for real weather
    # For now returns a placeholder
    return f"Weather info for {city}: Check https://weather.com for today's forecast."


# -------------------------------------------------------
# MCP Router — decides which tool to call based on question
# -------------------------------------------------------

def run_mcp_tools(user_message: str) -> str:
    """
    Looks at the user question and runs relevant MCP tools.
    Returns tool results as extra context for the AI.
    """
    context_parts = []

    # Always give AI the current time
    context_parts.append(mcp_get_current_time())

    # If user asks about weather → run weather tool
    if any(word in user_message.lower() for word in ["weather", "temperature", "rain", "hot", "cold"]):
        context_parts.append(mcp_get_weather_tip())

    # If user asks for tip/advice → run daily tip tool
    if any(word in user_message.lower() for word in ["tip", "advice", "suggest", "help me", "motivat"]):
        context_parts.append(f"Daily tip: {mcp_get_daily_tip()}")

    return "\n".join(context_parts)


# -------------------------------------------------------
# Groq AI caller — sends question to free Groq API
# -------------------------------------------------------

def call_groq_ai(user_message: str, mcp_context: str, chat_history: list) -> str:
    """
    Calls Groq API (free) with the user question + MCP context.
    Returns AI response as string.
    """

    # Build the message list for the AI
    messages = [
        {
            "role": "system",
            # ✏️ CHANGE: customize this personality/instructions
            "content": (
                "You are a friendly AI daily assistant. "
                "You help users with daily tasks, questions, planning, and motivation. "
                "You are helpful, clear, and concise. "
                f"\n\nCurrent context from tools:\n{mcp_context}"
            )
        }
    ]

    # Add last 5 messages of history so AI remembers the conversation
    for msg in chat_history[-5:]:
        messages.append({"role": msg["role"], "content": msg["content"]})

    # Add the new user message
    messages.append({"role": "user", "content": user_message})

    # Build request to Groq API
    request_body = json.dumps({
        "model": GROQ_MODEL,
        "messages": messages,
        "max_tokens": 512,          # ✏️ CHANGE: increase for longer answers
        "temperature": 0.7          # 0 = precise, 1 = creative
    }).encode("utf-8")

    req = urllib.request.Request(
        "https://api.groq.com/openai/v1/chat/completions",
        data=request_body,
        headers={
            "Authorization": f"Bearer {GROQ_API_KEY}",
            "Content-Type": "application/json"
        },
        method="POST"
    )

    try:
        with urllib.request.urlopen(req, timeout=25) as response:
            result = json.loads(response.read().decode("utf-8"))
            return result["choices"][0]["message"]["content"]
    except urllib.error.HTTPError as e:
        error_body = e.read().decode("utf-8")
        print(f"Groq API error: {e.code} - {error_body}")
        return "Sorry, I could not connect to the AI right now. Please try again."
    except Exception as e:
        print(f"Unexpected error: {str(e)}")
        return "An unexpected error occurred. Please try again."


# -------------------------------------------------------
# DynamoDB helpers — save and load chat history
# -------------------------------------------------------

def save_message(user_id: str, role: str, content: str):
    """Saves one message to DynamoDB"""
    table = dynamodb.Table(CHAT_TABLE)
    timestamp = datetime.now(timezone.utc).isoformat()
    # Auto-expire after 30 days
    expires_at = str(int(datetime.now(timezone.utc).timestamp()) + 30 * 24 * 3600)

    table.put_item(Item={
        "user_id":    user_id,
        "timestamp":  timestamp,
        "role":       role,
        "content":    content,
        "expires_at": expires_at
    })


def load_history(user_id: str) -> list:
    """Loads last 10 messages for a user from DynamoDB"""
    table = dynamodb.Table(CHAT_TABLE)
    try:
        response = table.query(
            KeyConditionExpression="user_id = :uid",
            ExpressionAttributeValues={":uid": user_id},
            ScanIndexForward=False,   # newest first
            Limit=10
        )
        # Reverse so oldest message comes first
        items = list(reversed(response.get("Items", [])))
        return [{"role": item["role"], "content": item["content"]} for item in items]
    except Exception as e:
        print(f"Error loading history: {e}")
        return []


# -------------------------------------------------------
# MAIN HANDLER — Lambda calls this for every request
# -------------------------------------------------------

def lambda_handler(event, context):
    """
    Main entry point. Called by API Gateway.
    event = the HTTP request details
    context = Lambda runtime info (we don't use this)
    """

    # Handle CORS preflight (browser sends this before the real request)
    if event.get("httpMethod") == "OPTIONS":
        return cors_response(200, {})

    try:
        # Parse the request body
        body = json.loads(event.get("body", "{}"))

        # ✏️ CHANGE: use real auth if you add login system
        user_id  = body.get("user_id", "anonymous")
        message  = body.get("message", "").strip()

        if not message:
            return cors_response(400, {"error": "message cannot be empty"})

        # Step 1: Run MCP tools to gather context
        mcp_context = run_mcp_tools(message)

        # Step 2: Load chat history from DynamoDB
        history = load_history(user_id)

        # Step 3: Ask Groq AI
        ai_reply = call_groq_ai(message, mcp_context, history)

        # Step 4: Save user message + AI reply to DynamoDB
        save_message(user_id, "user",      message)
        save_message(user_id, "assistant", ai_reply)

        # Step 5: Return answer to user
        return cors_response(200, {
            "reply":   ai_reply,
            "user_id": user_id
        })

    except Exception as e:
        print(f"Handler error: {str(e)}")
        return cors_response(500, {"error": "Internal server error"})


def cors_response(status_code: int, body: dict) -> dict:
    """Helper: adds CORS headers so browser can call the API"""
    return {
        "statusCode": status_code,
        "headers": {
            # ✏️ CHANGE: replace * with your website URL for security
            # e.g. "Access-Control-Allow-Origin": "http://your-bucket.s3-website.ap-south-1.amazonaws.com"
            "Access-Control-Allow-Origin":  "*",
            "Access-Control-Allow-Headers": "Content-Type",
            "Access-Control-Allow-Methods": "POST, OPTIONS",
            "Content-Type":                 "application/json"
        },
        "body": json.dumps(body)
    }
