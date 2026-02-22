#!/bin/bash

# Stock Portfolio Tracker - Backend Startup Script
# This script starts the Python FastAPI backend server

echo "🚀 Starting Stock Portfolio Tracker Backend..."

# Navigate to backend directory
cd "$(dirname "$0")/backend"

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo "📦 Creating virtual environment..."
    python3 -m venv venv
fi

# Activate virtual environment
echo "🔧 Activating virtual environment..."
source venv/bin/activate

# Install/update dependencies
echo "📥 Installing dependencies..."
pip install -r requirements.txt

# Start the server
echo "🌐 Starting backend server on http://localhost:8000..."
python run_server.py