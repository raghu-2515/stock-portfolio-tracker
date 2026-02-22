# Stock Portfolio Tracker - Startup Guide

## 🚀 Quick Start After Login

Follow these steps **in order** after logging back into your computer:

### 1. Navigate to Project Directory
```bash
cd "/Users/raghuramgangaraju/Library/CloudStorage/OneDrive-Personal/Python_Raghu/my_new_app"
```

### 2. Start Backend Server (Terminal 1)
```bash
# Navigate to backend directory
cd backend

# Activate virtual environment
source venv/bin/activate

# Start Python backend server
python run_server.py
```

**✅ Success Indicators:**
- See: "🚀 Starting Stock Portfolio Tracker Backend Server..."
- See: "INFO: Uvicorn running on http://0.0.0.0:8000"
- Backend runs on: http://localhost:8000

### 3. Start Flutter Frontend (Terminal 2)
Open a **new terminal** and run:
```bash
# Navigate to project root
cd "/Users/raghuramgangaraju/Library/CloudStorage/OneDrive-Personal/Python_Raghu/my_new_app"

# Start Flutter web server
flutter run -d web-server --web-port 3000
```

**✅ Success Indicators:**
- See: "lib/main.dart is being served at http://localhost:3000"
- Frontend runs on: http://localhost:3000

### 4. Open in Browser
Open Safari (or your preferred browser) and navigate to:
```
http://localhost:3000
```

## 🔧 Troubleshooting

### Backend Issues:
- **Virtual env not found**: Run `python3 -m venv venv` in backend directory
- **Dependencies missing**: Run `pip install -r requirements.txt` in backend directory  
- **Port 8000 in use**: Kill existing process with `lsof -ti:8000 | xargs kill -9`

### Frontend Issues:
- **Port 3000 in use**: Kill existing process with `lsof -ti:3000 | xargs kill -9`
- **Flutter cache issues**: Run `flutter clean` then retry
- **Dependencies issues**: Run `flutter pub get`

### Connection Issues:
- Backend must start **before** frontend
- Wait for backend "Application startup complete" message
- Refresh browser if connection fails

## 📁 Project Structure
```
my_new_app/
├── backend/                 # Python FastAPI server
│   ├── venv/               # Virtual environment
│   ├── run_server.py       # Server startup script
│   ├── portfolio_service.py # Business logic
│   └── models.py           # Data models
├── lib/                    # Flutter frontend
│   ├── main.dart           # App entry point
│   ├── screens/            # UI screens
│   └── models/             # Dart data models
└── sample_portfolio_with_purchase_dates.xlsx # Test data
```

## ✨ Features Available

### 📊 Portfolio Management:
- Upload Excel files with portfolio data
- View portfolio dashboard with weighted beta
- Detailed performance charts (compound bars)
- Holdings details table with 8 columns

### 📈 Holdings Details Table:
1. **Stock** - Symbol and name
2. **Quantity** - Number of shares
3. **Avg. Cost** - Average purchase price
4. **Current Price** - Latest market price
5. **Total Value** - Current portfolio value
6. **Hold Time** - Time held (e.g., "2y 3m 5d")
7. **CAGR** - Compound Annual Growth Rate (color-coded)
8. **Gain/Loss** - Profit/loss amount and percentage

### 📄 Excel Upload Format:
**Required Columns:**
- Portfolio Name
- Stock Symbol
- Quantity  
- Average Cost
- Purchase Date (YYYY-MM-DD format)

**No Longer Required:**
- Stock Name (fetched automatically from yfinance)

## 🎯 Quick Commands Reference

### Stop Servers:
```bash
# In backend terminal: Ctrl+C
# In frontend terminal: Ctrl+C
```

### Restart Everything:
```bash
# Terminal 1: Backend
cd backend && source venv/bin/activate && python run_server.py

# Terminal 2: Frontend  
flutter run -d web-server --web-port 3000
```

### Update Dependencies:
```bash
# Backend dependencies
cd backend && source venv/bin/activate && pip install -r requirements.txt

# Frontend dependencies
flutter pub get
```

## 🔗 Important URLs:
- **Frontend App**: http://localhost:3000
- **Backend API**: http://localhost:8000
- **API Documentation**: http://localhost:8000/docs
- **Health Check**: http://localhost:8000/health

---

**💡 Pro Tip**: Bookmark this guide and keep it handy for quick reference!