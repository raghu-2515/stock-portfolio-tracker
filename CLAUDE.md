# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Quick Start Commands

### Start Both Servers
```bash
# Backend (Terminal 1)
cd backend && source venv/bin/activate && python run_server.py

# Frontend (Terminal 2)  
flutter run -d web-server --web-port 3000
```

### Development Commands
```bash
# Backend setup
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# Frontend setup
flutter pub get
flutter clean  # if cache issues

# Analysis and linting
flutter analyze
dart format .
```

### Testing
- No specific test framework configured yet
- Backend can be tested via http://localhost:8000/docs (FastAPI auto-generated docs)
- Health check endpoint: http://localhost:8000/health

## Architecture Overview

This is a **full-stack stock portfolio tracker** with Flutter web frontend and Python FastAPI backend.

### Backend (Python FastAPI)
- **Entry Point**: `backend/run_server.py` starts uvicorn server on port 8000
- **Main API**: `backend/main.py` - FastAPI app with CORS middleware
- **Business Logic**: `backend/portfolio_service.py` - Excel processing, stock data fetching
- **Data Models**: `backend/models.py` - Pydantic models for API contracts
- **Dependencies**: Uses pandas for Excel processing, yfinance for stock data, FastAPI for REST API

### Frontend (Flutter Web)
- **Entry Point**: `lib/main.dart` - MaterialApp with Provider state management
- **State Management**: Provider pattern via `lib/providers/portfolio_provider.dart`
- **API Communication**: `lib/services/api_service.dart` handles backend communication
- **UI Structure**: 
  - `lib/widgets/main_layout.dart` - Main responsive layout wrapper
  - `lib/screens/` - Individual screen components (dashboard, upload, portfolio detail)
  - `lib/models/` - Dart data models matching backend API

### Key Data Flow
1. Excel file upload → Backend processes with pandas → Stores portfolios in memory
2. Frontend fetches portfolio data → Provider manages state → UI updates
3. Real-time stock prices fetched from Yahoo Finance API on-demand
4. Charts rendered using FL Chart for portfolio visualization

## File Upload Format

Excel files must contain these columns:
- Portfolio Name
- Stock Symbol  
- Quantity
- Average Cost
- Purchase Date (YYYY-MM-DD format)

Stock names are automatically fetched from yfinance, so no longer required in Excel.

## API Endpoints

- `POST /upload-portfolio` - Process Excel portfolio file
- `GET /portfolios` - List all portfolios
- `GET /portfolio/{name}` - Get specific portfolio details with current prices
  - Query parameters: `sort_by` (default: "symbol"), `sort_order` ("asc"/"desc", default: "asc")
  - Sortable fields: symbol, stockName, quantity, avgCost, currentPrice, totalValue, gainLoss, gainLossPercent, holdTime, cagr, sector, industry, beta
- `POST /portfolio/{name}/refresh-prices` - Refresh stock prices with sorting
  - Query parameters: `sort_by` (default: "symbol"), `sort_order` ("asc"/"desc", default: "asc")
- `GET /stock-quote/{symbol}` - Get current stock quote
- `GET /health` - Health check

## Important URLs

- Frontend: http://localhost:3000
- Backend API: http://localhost:8000  
- API Documentation: http://localhost:8000/docs
- Health Check: http://localhost:8000/health

## Development Notes

- Backend uses in-memory storage (no database) - data resets on server restart
- CORS is configured to allow all origins (should be restricted in production)
- Virtual environment must be activated before running backend
- Frontend must run on web-server target, not Chrome directly for proper API communication
- Both servers must run simultaneously for full functionality