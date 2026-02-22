# Stock Portfolio Tracker

A modern Flutter web application for tracking and analyzing stock investment portfolios with a Python FastAPI backend.

## 🌟 Features

- **📊 Portfolio Dashboard**: View all your portfolios with summary cards and performance metrics
- **📁 Excel File Upload**: Upload .xlsx files containing your portfolio data
- **📈 Real-time Stock Prices**: Integration with Yahoo Finance API for current stock prices
- **📊 Interactive Charts**: Visualize portfolio allocation and historical performance
- **📱 Responsive Design**: Works seamlessly on desktop and mobile browsers
- **🔄 Real-time Updates**: Live portfolio value and gain/loss calculations

## 🏗️ Architecture

- **Frontend**: Flutter Web with responsive design
- **Backend**: Python FastAPI with Yahoo Finance integration
- **Data Processing**: Pandas for Excel file processing
- **Charts**: FL Chart for interactive visualizations
- **State Management**: Provider pattern for state management

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (3.0 or higher)
- Python 3.8 or higher
- Modern web browser (Chrome, Safari, Firefox, Edge)

### Backend Setup

1. Navigate to the backend directory:
   ```bash
   cd backend
   ```

2. Create a virtual environment:
   ```bash
   python -m venv venv
   source venv/bin/activate  # On Windows: venv\\Scripts\\activate
   ```

3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```

4. Start the backend server:
   ```bash
   python run_server.py
   ```

   The API will be available at `http://localhost:8000`
   API documentation at `http://localhost:8000/docs`

### Frontend Setup

1. Get Flutter dependencies:
   ```bash
   flutter pub get
   ```

2. Run the Flutter web application:
   ```bash
   flutter run -d chrome
   ```

   The app will open in Chrome at `http://localhost:3000` (or similar port)

## 📋 Excel File Format

Your Excel file should contain the following columns:

| Column Name     | Description                          | Example        |
|----------------|--------------------------------------|----------------|
| Portfolio Name | Name of the portfolio                | "Tech Stocks"  |
| Stock Symbol   | Stock ticker symbol                  | "AAPL"         |
| Stock Name     | Full company name                    | "Apple Inc."   |
| Quantity       | Number of shares owned               | 100            |
| Average Cost   | Average purchase price per share     | 150.50         |

### Sample Excel Data:

```
Portfolio Name | Stock Symbol | Stock Name     | Quantity | Average Cost
Tech Stocks    | AAPL        | Apple Inc.     | 100      | 150.50
Tech Stocks    | GOOGL       | Alphabet Inc.  | 50       | 2500.00
Growth Stocks  | TSLA        | Tesla Inc.     | 25       | 800.00
```

## 🎨 UI/UX Features

### Main Layout
- **Responsive sidebar navigation** for desktop and mobile
- **Clean, modern design** with consistent color scheme
- **Intuitive navigation** between Dashboard, Upload, and Analytics

### Dashboard
- **Summary cards** showing total portfolio value, gain/loss, and active portfolios
- **Portfolio cards** with mini charts showing asset allocation
- **Interactive portfolio selection** leading to detailed views

### Upload Screen
- **Drag and drop** file upload interface
- **Loading indicators** during file processing
- **Success/error messages** with clear feedback
- **Upload instructions** and file format requirements

### Portfolio Detail View
- **Comprehensive portfolio summary** with key metrics
- **Holdings table** with sortable columns
- **Historical performance chart** using line charts
- **Asset allocation pie chart** with legend

## 🔧 API Endpoints

- `POST /upload-portfolio` - Upload Excel file with portfolio data
- `GET /portfolios` - Get all portfolios
- `GET /portfolio/{name}` - Get specific portfolio details
- `GET /stock-quote/{symbol}` - Get current stock quote
- `GET /health` - Health check endpoint

## 🛠️ Technology Stack

### Frontend
- **Flutter Web** - Cross-platform UI framework
- **Provider** - State management
- **FL Chart** - Interactive charts
- **Google Fonts** - Typography
- **File Picker** - File upload functionality
- **HTTP/Dio** - API communication

### Backend
- **FastAPI** - Modern Python web framework
- **Pandas** - Data manipulation and analysis
- **yfinance** - Yahoo Finance API integration
- **Pydantic** - Data validation
- **Uvicorn** - ASGI web server

## 🌐 Browser Support

- ✅ Chrome 80+
- ✅ Safari 13+
- ✅ Firefox 75+
- ✅ Edge 80+

## 📱 Responsive Design

The application is fully responsive and adapts to different screen sizes:

- **Desktop** (1024px+): Full sidebar navigation and multi-column layouts
- **Tablet** (768px - 1023px): Collapsible sidebar and adaptive layouts
- **Mobile** (< 768px): Hamburger menu and single-column layouts
