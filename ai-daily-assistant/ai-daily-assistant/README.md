# AI Daily Assistant — Complete Setup Guide
# Zero cost | AWS ap-south-1 | Groq AI | MCP Server

## Project Structure
```
ai-daily-assistant/
├── terraform/
│   ├── variables.tf      # STEP 1 — all your config here
│   ├── main.tf           # STEP 2 — AWS provider setup
│   ├── dynamodb.tf       # STEP 3a — database
│   ├── iam.tf            # STEP 3b — permissions
│   ├── lambda.tf         # STEP 4 — serverless function
│   ├── api_gateway.tf    # STEP 5a — public API URL
│   ├── s3.tf             # STEP 5b — website hosting
│   └── outputs.tf        # STEP 5c — shows URLs after deploy
├── lambda/
│   └── handler.py        # AI brain — MCP tools + Groq
├── website/
│   └── index.html        # Frontend chat website
└── .github/workflows/
    └── deploy.yml        # Auto-deploy via GitHub
```

## Before You Start — Get Free API Keys

### 1. Groq API Key (Free AI)
1. Go to https://console.groq.com
2. Sign up (free)
3. Click "API Keys" → "Create API Key"
4. Copy the key — starts with "gsk_..."

### 2. AWS Account (Free Tier)
1. Go to https://aws.amazon.com/free
2. Sign up (credit card needed but NOT charged for free tier)
3. Go to IAM → Users → Create user
4. Give "AdministratorAccess" permission
5. Create Access Key → copy Access Key ID + Secret

## Setup Steps

### Step 1 — Edit variables.tf
```
# Change these values:
groq_api_key    = "gsk_your_key_here"
github_username = "your-github-username"
github_repo     = "ai-daily-assistant"
```

### Step 2 — Install Terraform
```bash
# On Ubuntu/Debian:
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform
```

### Step 3 — Set AWS Credentials
```bash
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
```

### Step 4 — Deploy with Terraform
```bash
cd terraform
terraform init
terraform plan
terraform apply
```
After apply finishes, copy the api_url output value.

### Step 5 — Update index.html
Open website/index.html and replace:
```
PASTE_YOUR_API_GATEWAY_URL_HERE/chat
```
With your actual API URL from Step 4.

### Step 6 — Upload to GitHub + Auto Deploy
```bash
git init
git add .
git commit -m "first deploy"
git remote add origin https://github.com/YOUR_USERNAME/ai-daily-assistant.git
git push -u origin main
```

Add these GitHub Secrets (Settings → Secrets → Actions):
- AWS_ACCESS_KEY_ID
- AWS_SECRET_ACCESS_KEY
- GROQ_API_KEY

After push → GitHub Actions auto-deploys everything!

## Free Tier Limits (Zero Cost)
| Service      | Free Limit              |
|-------------|------------------------|
| Groq API    | 14,400 req/day         |
| Lambda      | 1M requests/month      |
| API Gateway | 1M requests/month      |
| DynamoDB    | 25 GB + 200M req/month |
| S3          | 5 GB + 20K requests    |
| CloudWatch  | 5 GB logs              |
