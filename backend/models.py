from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime

class StockHolding(BaseModel):
    symbol: str
    stockName: str
    quantity: int
    avgCost: float
    currentPrice: float
    totalValue: float
    gainLoss: float
    gainLossPercent: float
    purchaseDate: Optional[datetime] = None
    holdTime: Optional[str] = None
    cagr: Optional[float] = None
    sector: Optional[str] = None
    industry: Optional[str] = None
    beta: Optional[float] = None

class HistoricalDataPoint(BaseModel):
    date: datetime
    value: float

class Portfolio(BaseModel):
    portfolioName: str
    holdings: List[StockHolding]
    totalValue: float
    totalGainLoss: float
    percentageChange: float
    weightedBeta: Optional[float] = None
    historicalData: List[HistoricalDataPoint] = []
    dailyChange: Optional[float] = None
    dailyChangePercent: Optional[float] = None
    ytdChange: Optional[float] = None
    ytdChangePercent: Optional[float] = None

class UploadResponse(BaseModel):
    success: bool
    message: str
    portfolios: List[Portfolio] = []

class StockQuote(BaseModel):
    symbol: str
    currentPrice: float
    previousClose: float
    changePercent: float
    marketCap: Optional[float] = None
    volume: Optional[int] = None

class CompanyProfile(BaseModel):
    symbol: str
    longName: Optional[str] = None
    industry: Optional[str] = None
    sector: Optional[str] = None
    country: Optional[str] = None
    website: Optional[str] = None
    marketCap: Optional[float] = None
    currency: Optional[str] = None
    description: Optional[str] = None

class StockQuoteDetailed(BaseModel):
    symbol: str
    currentPrice: float
    change: float
    changePercent: float
    high: float
    low: float
    open: float
    previousClose: float
    volume: Optional[int] = None
    purchasePrice: Optional[float] = None
    ytdChangePercent: Optional[float] = None
    oneYearChangePercent: Optional[float] = None
    fiveYearChangePercent: Optional[float] = None

class PriceTarget(BaseModel):
    targetMean: Optional[float] = None
    targetHigh: Optional[float] = None
    targetLow: Optional[float] = None
    numberOfAnalysts: Optional[int] = None

class RecommendationTrend(BaseModel):
    buy: int = 0
    hold: int = 0
    sell: int = 0

class BasicFinancials(BaseModel):
    peRatio: Optional[float] = None
    forwardPE: Optional[float] = None
    priceToBook: Optional[float] = None
    dividendYield: Optional[float] = None
    beta: Optional[float] = None
    fiftyTwoWeekHigh: Optional[float] = None
    fiftyTwoWeekLow: Optional[float] = None
    marketCap: Optional[float] = None

class CandleData(BaseModel):
    timestamp: int
    open: float
    high: float
    low: float
    close: float
    volume: int

class CAPMData(BaseModel):
    riskFreeRate: Optional[float] = None
    marketReturn: Optional[float] = None
    beta: Optional[float] = None
    dividendYield: Optional[float] = None
    capmReturn: Optional[float] = None          # Rf + β*(Rm-Rf)
    expectedReturn: Optional[float] = None       # capmReturn + dividendYield
    currentPrice: Optional[float] = None
    targetPrice: Optional[float] = None
    potentialUpside: Optional[float] = None
    debtToEquity: Optional[float] = None

class StockAnalysis(BaseModel):
    symbol: str
    companyProfile: CompanyProfile
    quote: StockQuoteDetailed
    priceTarget: Optional[PriceTarget] = None
    recommendations: Optional[RecommendationTrend] = None
    financials: Optional[BasicFinancials] = None
    candles: List[CandleData] = []
    capmData: Optional[CAPMData] = None

class PerformanceMetrics(BaseModel):
    totalReturn: float
    avgDailyClose: float
    highestClose: float
    lowestClose: float
    volatility: float
    avgVolume: float
    priceRange: str
    dataPoints: int
    dateRange: str

class EarningsEvent(BaseModel):
    symbol: str
    stockName: str
    earningsDate: str
    earningsDateEnd: Optional[str] = None
    epsEstimate: Optional[float] = None
    revenueEstimate: Optional[float] = None