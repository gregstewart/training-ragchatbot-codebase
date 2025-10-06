#!/bin/bash

# Create necessary directories
mkdir -p docs 

# Check if backend directory exists
if [ ! -d "backend" ]; then
    echo "Error: backend directory not found"
    exit 1
fi

echo "Starting Course Materials RAG System..."
echo "Make sure you have set your ANTHROPIC_API_KEY in .env"

# Disable SSL verification for HuggingFace downloads (corporate proxy workaround)
# WARNING: Only for development. For production, add your corporate CA cert to certifi bundle
export CURL_CA_BUNDLE=""
export REQUESTS_CA_BUNDLE=""

# Change to backend directory and start the server
cd backend && uv run uvicorn app:app --reload --port 8000