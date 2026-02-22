#!/usr/bin/env python3
"""
Stock Portfolio Tracker Backend Server
Start the FastAPI server for the Stock Portfolio Tracker application.
"""

import uvicorn
import sys
import os

if __name__ == "__main__":
    try:
        print("🚀 Starting Stock Portfolio Tracker Backend Server...")
        print("📊 API Documentation will be available at: http://localhost:8000/docs")
        print("🌐 Health Check: http://localhost:8000/health")
        print("⚡ Press CTRL+C to stop the server\n")
        
        port = int(os.environ.get("PORT", 8000))
        reload = os.environ.get("RELOAD", "false").lower() == "true"

        uvicorn.run(
            "main:app",
            host="0.0.0.0",
            port=port,
            reload=reload,
            access_log=True
        )
    except KeyboardInterrupt:
        print("\n🛑 Server stopped by user")
        sys.exit(0)
    except Exception as e:
        print(f"❌ Error starting server: {e}")
        sys.exit(1)