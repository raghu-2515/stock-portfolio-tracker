from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import tempfile
import os
from typing import List
import logging

from models import (Portfolio, UploadResponse, StockQuote, StockAnalysis,
                    CompanyProfile, StockQuoteDetailed, PriceTarget,
                    RecommendationTrend, BasicFinancials, EarningsEvent)
from portfolio_service import PortfolioService

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(
    title="Stock Portfolio Tracker API",
    description="Backend API for Stock Portfolio Tracker Flutter web application",
    version="1.0.0"
)

_raw_origins = os.environ.get("ALLOWED_ORIGINS", "*")
_allowed_origins = ["*"] if _raw_origins == "*" else [o.strip() for o in _raw_origins.split(",")]

app.add_middleware(
    CORSMiddleware,
    allow_origins=_allowed_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

portfolio_service = PortfolioService()

@app.post("/upload-portfolio", response_model=UploadResponse)
async def upload_portfolio(file: UploadFile = File(...)):
    if not file.filename.endswith('.xlsx'):
        raise HTTPException(
            status_code=400,
            detail="Only Excel files (.xlsx) are supported"
        )
    
    try:
        with tempfile.NamedTemporaryFile(delete=False, suffix='.xlsx') as temp_file:
            contents = await file.read()
            temp_file.write(contents)
            temp_file.flush()
            
            portfolios = portfolio_service.process_excel_file(temp_file.name)
            
            os.unlink(temp_file.name)
            
            return UploadResponse(
                success=True,
                message=f"Successfully processed {len(portfolios)} portfolio(s)",
                portfolios=portfolios
            )
            
    except Exception as e:
        logger.error(f"Error processing uploaded file: {e}")
        if 'temp_file' in locals():
            try:
                os.unlink(temp_file.name)
            except:
                pass
        
        raise HTTPException(
            status_code=500,
            detail=f"Error processing file: {str(e)}"
        )

@app.get("/portfolios", response_model=List[Portfolio])
async def get_all_portfolios():
    try:
        portfolios = portfolio_service.get_all_portfolios()
        return portfolios
    except Exception as e:
        logger.error(f"Error fetching portfolios: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Error fetching portfolios: {str(e)}"
        )

@app.get("/portfolio/{portfolio_name}", response_model=Portfolio)
async def get_portfolio_details(
    portfolio_name: str, 
    sort_by: str = "symbol", 
    sort_order: str = "asc"
):
    try:
        portfolio = portfolio_service.get_portfolio(portfolio_name, sort_by, sort_order)
        return portfolio
    except ValueError as e:
        raise HTTPException(
            status_code=404,
            detail=str(e)
        )
    except Exception as e:
        logger.error(f"Error fetching portfolio details: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Error fetching portfolio details: {str(e)}"
        )

@app.post("/portfolio/{portfolio_name}/refresh-prices", response_model=Portfolio)
async def refresh_portfolio_prices(
    portfolio_name: str,
    sort_by: str = "symbol", 
    sort_order: str = "asc"
):
    try:
        portfolio = portfolio_service.refresh_portfolio_prices(portfolio_name, sort_by, sort_order)
        return portfolio
    except ValueError as e:
        raise HTTPException(
            status_code=404,
            detail=str(e)
        )
    except Exception as e:
        logger.error(f"Error refreshing portfolio prices: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Error refreshing portfolio prices: {str(e)}"
        )

@app.get("/stock-quote/{symbol}")
async def get_stock_quote(symbol: str):
    try:
        quote = portfolio_service.get_stock_quote(symbol.upper())
        return quote
    except Exception as e:
        logger.error(f"Error fetching stock quote: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Error fetching stock quote: {str(e)}"
        )

@app.get("/stock-analysis/{symbol}")
async def get_stock_analysis(symbol: str, days: int = 365):
    """Get comprehensive stock analysis data including company profile, quote, financials, recommendations, and historical data"""
    try:
        analysis = portfolio_service.get_stock_analysis(symbol.upper(), days)
        return analysis
    except Exception as e:
        logger.error(f"Error fetching stock analysis: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Error fetching stock analysis: {str(e)}"
        )

@app.get("/compare-stocks")
async def compare_stocks(symbol1: str, symbol2: str, days: int = 365):
    """Compare two stocks with CAPM analysis"""
    try:
        result = portfolio_service.compare_stocks(symbol1.upper(), symbol2.upper(), days)
        return result
    except Exception as e:
        logger.error(f"Error comparing stocks: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Error comparing stocks: {str(e)}"
        )

@app.get("/portfolio-stocks")
async def get_portfolio_stocks():
    """Get list of all unique stocks across all portfolios"""
    try:
        stocks = portfolio_service.get_all_portfolio_stocks()
        return stocks
    except Exception as e:
        logger.error(f"Error fetching portfolio stocks: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Error fetching portfolio stocks: {str(e)}"
        )

@app.get("/earnings-calendar", response_model=List[EarningsEvent])
async def get_earnings_calendar():
    """Get earnings calendar for all portfolio stocks for the current + next 2 weeks"""
    try:
        events = portfolio_service.get_earnings_calendar()
        return events
    except Exception as e:
        logger.error(f"Error fetching earnings calendar: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Error fetching earnings calendar: {str(e)}"
        )

@app.get("/health")
async def health_check():
    return {"status": "healthy", "message": "Stock Portfolio Tracker API is running"}

@app.get("/")
async def root():
    return {
        "message": "Stock Portfolio Tracker API",
        "version": "1.0.0",
        "documentation": "/docs"
    }

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)