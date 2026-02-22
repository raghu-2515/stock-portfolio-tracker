#!/bin/bash
# deploy.sh - Build Flutter web app and deploy to Firebase Hosting
#
# Usage:
#   ./deploy.sh <railway-backend-url>
#
# Example:
#   ./deploy.sh https://portfolio-api-production.up.railway.app
#
# Prerequisites:
#   - Firebase CLI installed: npm install -g firebase-tools
#   - Logged into Firebase: firebase login
#   - Firebase project created and .firebaserc updated with your project ID
#   - Railway backend already deployed and URL known

set -e  # Exit on any error

RAILWAY_URL=${1:-""}

if [ -z "$RAILWAY_URL" ]; then
  echo "ERROR: Railway backend URL is required."
  echo "Usage: ./deploy.sh <railway-backend-url>"
  echo "Example: ./deploy.sh https://portfolio-api-production.up.railway.app"
  exit 1
fi

echo "Building Flutter web app..."
echo "  Backend URL: $RAILWAY_URL"

flutter build web --release --dart-define=API_URL="$RAILWAY_URL"

echo ""
echo "Deploying to Firebase Hosting..."
firebase deploy --only hosting

echo ""
echo "Deployment complete!"
echo "  Frontend: check Firebase console for your .web.app URL"
echo "  Backend:  $RAILWAY_URL"
echo "  API Docs: $RAILWAY_URL/docs"
