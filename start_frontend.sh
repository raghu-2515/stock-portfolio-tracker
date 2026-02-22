#!/bin/bash

# Stock Portfolio Tracker - Frontend Startup Script
# This script starts the Flutter web frontend

echo "📱 Starting Stock Portfolio Tracker Frontend..."

# Navigate to project root
cd "$(dirname "$0")"

# Check if Flutter dependencies are installed
echo "📥 Getting Flutter dependencies..."
flutter pub get

# Clean build cache (optional, helps with issues)
echo "🧹 Cleaning Flutter cache..."
flutter clean

# Start the Flutter web server
echo "🌐 Starting frontend server on http://localhost:3000..."
flutter run -d web-server --web-port 3000