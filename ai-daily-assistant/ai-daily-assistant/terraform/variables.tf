# ============================================================
# variables.tf  — STEP 1 (create this first)
# WHY FIRST: Every other file reads from here.
#            Change values here, everything updates.
# ============================================================

# ✏️ CHANGE THIS: your AWS region — ap-south-1 = Mumbai (India)
variable "aws_region" {
  default = "ap-south-1"
}

# ✏️ CHANGE THIS: give your project a unique name (no spaces)
variable "project_name" {
  default = "ai-daily-assistant"
}

# ✏️ CHANGE THIS: your Groq API key (free from groq.com)
# Go to https://console.groq.com → API Keys → Create Key
variable "groq_api_key" {
  default     = "gsk_REPLACE_WITH_YOUR_GROQ_KEY_HERE"
  sensitive   = true   # hides key from terraform logs
}

# ✏️ CHANGE THIS: your GitHub username (for CI/CD)
variable "github_username" {
  default = "your-github-username"
}

# ✏️ CHANGE THIS: your GitHub repo name
variable "github_repo" {
  default = "ai-daily-assistant"
}

# DO NOT CHANGE: Lambda memory — 128MB is free tier safe
variable "lambda_memory" {
  default = 128
}

# DO NOT CHANGE: Lambda timeout in seconds
variable "lambda_timeout" {
  default = 30
}

# DO NOT CHANGE: Python version for Lambda
variable "lambda_runtime" {
  default = "python3.11"
}
