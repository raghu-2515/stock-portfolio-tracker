import pandas as pd
import yfinance as yf
from typing import List, Dict, Any, Optional
from datetime import datetime, timedelta
from concurrent.futures import ThreadPoolExecutor, as_completed
from models import Portfolio, StockHolding, HistoricalDataPoint
import logging
import time
import requests

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class PortfolioService:
    def __init__(self):
        self.portfolios = {}
        self.last_api_call = 0
        self.min_api_interval = 0.1  # 100ms between API calls
        self.price_cache = {}  # Simple cache for current prices
    
    def process_excel_file(self, file_path: str) -> List[Portfolio]:
        try:
            # Clear existing portfolios to replace with new data
            self.portfolios.clear()
            logger.info("Cleared existing portfolios for new upload")

            df = pd.read_excel(file_path)

            # Coerce key columns to their expected types so numeric-looking names work
            if 'Portfolio Name' in df.columns:
                df['Portfolio Name'] = df['Portfolio Name'].astype(str).str.strip()
            if 'Stock Symbol' in df.columns:
                df['Stock Symbol'] = df['Stock Symbol'].astype(str).str.strip().str.upper()

            required_columns = ['Portfolio Name', 'Stock Symbol', 'Quantity', 'Average Cost']
            optional_columns = ['Purchase Date']

            missing_columns = [col for col in required_columns if col not in df.columns]

            if missing_columns:
                raise ValueError(f"Missing required columns: {', '.join(missing_columns)}")

            # Check for optional columns and warn if missing
            missing_optional = [col for col in optional_columns if col not in df.columns]
            if missing_optional:
                logger.warning(f"Optional columns missing (will use defaults): {', '.join(missing_optional)}")

            # Step 1: Consolidate all holdings across all portfolios first
            grouped = df.groupby('Portfolio Name')
            all_consolidated = {}
            for portfolio_name, group in grouped:
                all_consolidated[portfolio_name] = self._consolidate_holdings(group)

            # Step 2: Collect all unique symbols across all portfolios
            all_symbols = list({
                symbol
                for holdings in all_consolidated.values()
                for symbol in holdings
            })
            logger.info(f"Batch fetching data for {len(all_symbols)} unique symbols: {all_symbols}")

            # Step 3: Batch fetch current prices (1 API call instead of N)
            current_prices, prev_closes = self._batch_fetch_prices(all_symbols)

            # Step 4: Batch fetch stock info in parallel (N parallel calls instead of N sequential)
            stock_infos = self._batch_fetch_stock_info(all_symbols)

            # Step 5: Batch fetch historical data (1 API call instead of N)
            stock_histories = self._batch_fetch_historical_data(all_symbols)
            year_start_prices = self._get_year_start_prices(stock_histories)

            # Step 6: Build portfolios from pre-fetched data
            portfolios = []
            for portfolio_name, consolidated_holdings in all_consolidated.items():
                holdings = []

                for symbol, holding_data in consolidated_holdings.items():
                    try:
                        current_price = current_prices.get(symbol)
                        if current_price is None:
                            logger.warning(f"Could not fetch price for {symbol}, using weighted average cost")
                            current_price = holding_data['weighted_avg_cost']

                        stock_info = stock_infos.get(symbol, {})

                        total_value = holding_data['total_quantity'] * current_price
                        total_cost = holding_data['total_quantity'] * holding_data['weighted_avg_cost']
                        gain_loss = total_value - total_cost
                        gain_loss_percent = (gain_loss / total_cost) * 100 if total_cost != 0 else 0

                        stock_name = stock_info.get('longName') or symbol
                        beta = stock_info.get('beta', 1.0)
                        logger.info(f"Beta for {symbol}: {beta}")

                        purchase_date = holding_data['earliest_purchase_date']
                        cagr = self._calculate_cagr(holding_data['weighted_avg_cost'], current_price, purchase_date) if purchase_date else None
                        hold_time = self._calculate_hold_time(purchase_date) if purchase_date else "Unknown"

                        holding = StockHolding(
                            symbol=symbol,
                            stockName=stock_name,
                            quantity=holding_data['total_quantity'],
                            avgCost=holding_data['weighted_avg_cost'],
                            currentPrice=current_price,
                            totalValue=total_value,
                            gainLoss=gain_loss,
                            gainLossPercent=gain_loss_percent,
                            purchaseDate=purchase_date,
                            holdTime=hold_time,
                            cagr=cagr,
                            sector=stock_info.get('sector'),
                            industry=stock_info.get('industry'),
                            beta=beta
                        )
                        holdings.append(holding)

                    except Exception as e:
                        logger.error(f"Error processing consolidated holding for {symbol}: {e}")
                        continue

                if holdings:
                    total_value = sum(holding.totalValue for holding in holdings)
                    total_gain_loss = sum(holding.gainLoss for holding in holdings)
                    total_cost = total_value - total_gain_loss
                    percentage_change = (total_gain_loss / total_cost) * 100 if total_cost != 0 else 0

                    weighted_beta = self._calculate_weighted_beta(holdings, total_cost)
                    historical_data = self._compute_portfolio_history(holdings, stock_histories)
                    daily_change, daily_pct, ytd_change, ytd_pct = self._compute_change_metrics(
                        holdings, prev_closes, year_start_prices
                    )

                    portfolio = Portfolio(
                        portfolioName=portfolio_name,
                        holdings=holdings,
                        totalValue=total_value,
                        totalGainLoss=total_gain_loss,
                        percentageChange=percentage_change,
                        weightedBeta=weighted_beta,
                        historicalData=historical_data,
                        dailyChange=daily_change,
                        dailyChangePercent=daily_pct,
                        ytdChange=ytd_change,
                        ytdChangePercent=ytd_pct
                    )
                    portfolios.append(portfolio)
                    self.portfolios[portfolio_name] = portfolio

            return portfolios

        except Exception as e:
            logger.error(f"Error processing Excel file: {e}")
            raise

    def _batch_fetch_prices(self, symbols: List[str]) -> tuple:
        """Fetch current and previous close prices for all symbols in one yf.download() call.

        Returns (prices, prev_closes) dicts keyed by symbol.
        """
        if not symbols:
            return {}, {}
        try:
            data = yf.download(symbols, period='5d', auto_adjust=True, progress=False)
            prices = {}
            prev_closes = {}
            if data.empty:
                return prices, prev_closes

            close = data.get('Close')
            if len(symbols) == 1:
                if close is not None:
                    series = close.dropna()
                    if not series.empty:
                        prices[symbols[0]] = float(series.iloc[-1])
                        if len(series) >= 2:
                            prev_closes[symbols[0]] = float(series.iloc[-2])
            else:
                if close is not None and isinstance(close, pd.DataFrame):
                    for symbol in symbols:
                        if symbol in close.columns:
                            series = close[symbol].dropna()
                            if not series.empty:
                                prices[symbol] = float(series.iloc[-1])
                                if len(series) >= 2:
                                    prev_closes[symbol] = float(series.iloc[-2])

            logger.info(f"Batch fetched prices for {len(prices)}/{len(symbols)} symbols")
            return prices, prev_closes
        except Exception as e:
            logger.error(f"Error batch fetching prices: {e}")
            return {}, {}

    def _batch_fetch_stock_info(self, symbols: List[str]) -> Dict[str, Dict[str, Any]]:
        """Fetch ticker.info for all symbols in parallel using a thread pool."""
        if not symbols:
            return {}

        results = {}

        def fetch_one(symbol: str) -> tuple:
            try:
                info = yf.Ticker(symbol).info
                return symbol, {
                    'longName': info.get('longName'),
                    'shortName': info.get('shortName'),
                    'sector': info.get('sector'),
                    'industry': info.get('industry'),
                    'beta': info.get('beta'),
                }
            except Exception as e:
                logger.warning(f"Could not fetch info for {symbol}: {e}")
                return symbol, {'longName': symbol, 'sector': None, 'industry': None, 'beta': None}

        with ThreadPoolExecutor(max_workers=min(10, len(symbols))) as executor:
            futures = {executor.submit(fetch_one, s): s for s in symbols}
            for future in as_completed(futures):
                symbol, info = future.result()
                results[symbol] = info

        logger.info(f"Batch fetched stock info for {len(results)}/{len(symbols)} symbols")
        return results

    def _batch_fetch_historical_data(self, symbols: List[str]) -> Dict[str, Any]:
        """Fetch 5-year daily history for all symbols in one yf.download() call."""
        if not symbols:
            return {}
        try:
            end_date = datetime.now()
            start_date = end_date - timedelta(days=365 * 5)
            data = yf.download(
                symbols, start=start_date, end=end_date,
                interval='1d', auto_adjust=True, progress=False
            )
            stock_histories = {}
            if data.empty:
                return stock_histories

            if len(symbols) == 1:
                close = data.get('Close')
                if close is not None and not close.empty:
                    stock_histories[symbols[0]] = close
            else:
                close = data.get('Close')
                if close is not None and isinstance(close, pd.DataFrame):
                    for symbol in symbols:
                        if symbol in close.columns:
                            series = close[symbol].dropna()
                            if not series.empty:
                                stock_histories[symbol] = series

            logger.info(f"Batch fetched historical data for {len(stock_histories)}/{len(symbols)} symbols")
            return stock_histories
        except Exception as e:
            logger.error(f"Error batch fetching historical data: {e}")
            return {}

    def _get_year_start_prices(self, stock_histories: Dict[str, Any]) -> Dict[str, float]:
        """Get each stock's last close before Jan 1 of the current year from pre-fetched history."""
        year_start_prices = {}
        for symbol, series in stock_histories.items():
            try:
                cutoff = pd.Timestamp(datetime.now().year, 1, 1)
                idx = series.index
                if getattr(idx, 'tz', None) is not None:
                    cutoff = cutoff.tz_localize(idx.tz)
                prior = series[idx < cutoff]
                if not prior.empty:
                    year_start_prices[symbol] = float(prior.iloc[-1])
            except Exception as e:
                logger.warning(f"Could not determine year-start price for {symbol}: {e}")
        return year_start_prices

    def _compute_change_metrics(
        self,
        holdings: List[StockHolding],
        prev_closes: Dict[str, float],
        year_start_prices: Dict[str, float],
    ) -> tuple:
        """Compute portfolio daily and YTD change ($ and %) from per-symbol baselines."""
        daily_change = 0.0
        daily_base = 0.0
        ytd_change = 0.0
        ytd_base = 0.0
        year_start = datetime(datetime.now().year, 1, 1)

        for holding in holdings:
            prev = prev_closes.get(holding.symbol)
            if prev:
                daily_change += holding.quantity * (holding.currentPrice - prev)
                daily_base += holding.quantity * prev

            purchase_date = holding.purchaseDate
            if purchase_date is not None and purchase_date.tzinfo is not None:
                purchase_date = purchase_date.replace(tzinfo=None)
            bought_this_year = purchase_date is not None and purchase_date >= year_start

            # Stocks bought this year measure YTD from purchase cost, not Jan 1 price
            ys_price = year_start_prices.get(holding.symbol)
            baseline = holding.avgCost if (bought_this_year or ys_price is None) else ys_price
            if baseline:
                ytd_change += holding.quantity * (holding.currentPrice - baseline)
                ytd_base += holding.quantity * baseline

        daily_pct = (daily_change / daily_base) * 100 if daily_base else 0.0
        ytd_pct = (ytd_change / ytd_base) * 100 if ytd_base else 0.0
        return daily_change, daily_pct, ytd_change, ytd_pct

    def _compute_portfolio_history(
        self, holdings: List[StockHolding], stock_histories: Dict[str, Any]
    ) -> List[HistoricalDataPoint]:
        """Compute portfolio value over time from pre-fetched stock history data."""
        try:
            relevant = {h.symbol: stock_histories[h.symbol] for h in holdings if h.symbol in stock_histories}
            if not relevant:
                return []

            all_dates = None
            for series in relevant.values():
                dates = set(series.index)
                all_dates = dates if all_dates is None else all_dates.intersection(dates)

            if not all_dates:
                return []

            historical_data = []
            for date in sorted(all_dates):
                total_value = 0.0
                valid = True
                for holding in holdings:
                    if holding.symbol in relevant:
                        try:
                            total_value += holding.quantity * float(relevant[holding.symbol].loc[date])
                        except (KeyError, ValueError):
                            valid = False
                            break
                    else:
                        valid = False
                        break
                if valid and total_value > 0:
                    historical_data.append(HistoricalDataPoint(date=date, value=total_value))

            logger.info(f"Generated {len(historical_data)} historical data points")
            return historical_data
        except Exception as e:
            logger.error(f"Error computing portfolio history: {e}")
            return []
    
    def _consolidate_holdings(self, group: pd.DataFrame) -> Dict[str, Dict[str, Any]]:
        """
        Consolidate multiple transactions for the same stock symbol using weighted average cost.
        
        Args:
            group: DataFrame containing all transactions for a portfolio
            
        Returns:
            Dictionary with symbol as key and consolidated holding data as value
        """
        consolidated = {}
        
        for _, row in group.iterrows():
            try:
                symbol = str(row['Stock Symbol']).strip().upper()
                quantity = int(row['Quantity'])
                avg_cost = float(row['Average Cost'])
                
                # Parse purchase date
                purchase_date = None
                if 'Purchase Date' in row and pd.notna(row['Purchase Date']):
                    try:
                        purchase_date = pd.to_datetime(row['Purchase Date'])
                    except:
                        logger.warning(f"Invalid purchase date format for {symbol}: {row['Purchase Date']}")
                
                if symbol not in consolidated:
                    # First transaction for this symbol
                    consolidated[symbol] = {
                        'total_quantity': quantity,
                        'total_cost': quantity * avg_cost,
                        'weighted_avg_cost': avg_cost,
                        'transactions': 1,
                        'earliest_purchase_date': purchase_date,
                        'purchase_dates': [purchase_date] if purchase_date else []
                    }
                else:
                    # Additional transaction for existing symbol
                    existing = consolidated[symbol]
                    
                    # Calculate new totals
                    new_total_quantity = existing['total_quantity'] + quantity
                    new_total_cost = existing['total_cost'] + (quantity * avg_cost)
                    
                    # Calculate weighted average cost
                    weighted_avg_cost = new_total_cost / new_total_quantity if new_total_quantity != 0 else 0
                    
                    # Track the earliest purchase date for CAGR calculation
                    if purchase_date:
                        if existing['earliest_purchase_date'] is None or purchase_date < existing['earliest_purchase_date']:
                            existing['earliest_purchase_date'] = purchase_date
                        existing['purchase_dates'].append(purchase_date)
                    
                    # Update consolidated data
                    consolidated[symbol].update({
                        'total_quantity': new_total_quantity,
                        'total_cost': new_total_cost,
                        'weighted_avg_cost': weighted_avg_cost,
                        'transactions': existing['transactions'] + 1
                    })
                    
                    logger.info(f"Consolidated {symbol}: {existing['transactions'] + 1} transactions, "
                              f"Total quantity: {new_total_quantity}, "
                              f"Weighted avg cost: ${weighted_avg_cost:.2f}")
                    
            except Exception as e:
                logger.error(f"Error consolidating transaction for {row.get('Stock Symbol', 'unknown')}: {e}")
                continue
        
        return consolidated
    
    def _get_current_price(self, symbol: str) -> float:
        # Check cache first
        if symbol in self.price_cache:
            cache_time, price = self.price_cache[symbol]
            if time.time() - cache_time < 300:  # Cache for 5 minutes
                return price
        
        # Rate limiting
        current_time = time.time()
        if current_time - self.last_api_call < self.min_api_interval:
            time.sleep(self.min_api_interval)
        
        try:
            # Try simpler API call first with 1-day history
            ticker = yf.Ticker(symbol)
            hist = ticker.history(period="1d", interval="1m")
            
            if not hist.empty:
                price = float(hist['Close'].iloc[-1])
                self.price_cache[symbol] = (current_time, price)
                self.last_api_call = time.time()
                logger.info(f"Fetched current price for {symbol}: ${price:.2f}")
                return price
            else:
                # Fallback to longer period
                hist = ticker.history(period="5d")
                if not hist.empty:
                    price = float(hist['Close'].iloc[-1])
                    self.price_cache[symbol] = (current_time, price)
                    self.last_api_call = time.time()
                    logger.info(f"Fetched fallback price for {symbol}: ${price:.2f}")
                    return price
                    
        except Exception as e:
            if "429" in str(e):
                logger.warning(f"Rate limited for {symbol}, waiting longer...")
                time.sleep(2)  # Wait 2 seconds for rate limit
                # Try one more time with basic data
                try:
                    ticker = yf.Ticker(symbol)
                    hist = ticker.history(period="2d")
                    if not hist.empty:
                        price = float(hist['Close'].iloc[-1])
                        self.price_cache[symbol] = (current_time, price)
                        return price
                except:
                    pass
            logger.error(f"Error fetching price for {symbol}: {e}")
        
        self.last_api_call = time.time()
        return None
    
    def _get_stock_info(self, symbol: str) -> Dict[str, Any]:
        """Fetch comprehensive stock information using yfinance with rate limiting"""
        # Rate limiting
        current_time = time.time()
        if current_time - self.last_api_call < self.min_api_interval:
            time.sleep(self.min_api_interval)
        
        try:
            ticker = yf.Ticker(symbol)
            
            # Try to get basic info without triggering too many API calls
            try:
                info = ticker.info
                self.last_api_call = time.time()
                
                return {
                    'longName': info.get('longName'),
                    'shortName': info.get('shortName'),
                    'sector': info.get('sector'),
                    'industry': info.get('industry'),
                    'country': info.get('country'),
                    'website': info.get('website'),
                    'marketCap': info.get('marketCap'),
                    'employeeCount': info.get('fullTimeEmployees'),
                    'beta': info.get('beta')
                }
            except Exception as e:
                if "429" in str(e):
                    logger.warning(f"Rate limited for stock info {symbol}, using minimal data")
                    time.sleep(1)
                else:
                    logger.error(f"Error fetching stock info for {symbol}: {e}")
                
                # Return minimal info if rate limited
                return {
                    'longName': symbol,
                    'shortName': symbol,
                    'sector': 'Unknown',
                    'industry': 'Unknown',
                    'beta': None
                }
                
        except Exception as e:
            logger.error(f"Error fetching stock info for {symbol}: {e}")
            self.last_api_call = time.time()
            return {
                'longName': symbol,
                'shortName': symbol,
                'sector': 'Unknown',
                'industry': 'Unknown',
                'beta': None
            }
    
    def _calculate_weighted_beta(self, holdings: List[StockHolding], total_portfolio_cost: float) -> float:
        """Calculate portfolio weighted beta based on purchase cost weightings"""
        if not holdings or total_portfolio_cost == 0:
            return 1.0
        
        weighted_beta_sum = 0.0
        for holding in holdings:
            if holding.beta is not None:
                holding_cost = holding.quantity * holding.avgCost
                weight = holding_cost / total_portfolio_cost
                weighted_beta_sum += holding.beta * weight
            else:
                # If beta is not available, assume market beta of 1.0
                holding_cost = holding.quantity * holding.avgCost
                weight = holding_cost / total_portfolio_cost
                weighted_beta_sum += 1.0 * weight
        
        return round(weighted_beta_sum, 2)
    
    def _calculate_cagr(self, purchase_price: float, current_price: float, purchase_date: datetime) -> float:
        """Calculate Compound Annual Growth Rate (CAGR)"""
        if purchase_date is None or purchase_price <= 0:
            return 0.0
        
        now = datetime.now()
        years = (now - purchase_date).days / 365.25
        
        if years <= 0:
            return 0.0
        
        if current_price <= 0:
            return -100.0  # Total loss
        
        cagr = ((current_price / purchase_price) ** (1 / years) - 1) * 100
        return round(cagr, 2)
    
    def _calculate_hold_time(self, purchase_date: datetime) -> str:
        """Hold time in completed calendar months, minimum 1."""
        if purchase_date is None:
            return "Unknown"

        now = datetime.now()
        months = (now.year - purchase_date.year) * 12 + (now.month - purchase_date.month)
        if now.day < purchase_date.day:
            months -= 1
        return f"{max(1, months)}m"
    
    def get_portfolio(self, portfolio_name: str, sort_by: str = "symbol", sort_order: str = "asc") -> Portfolio:
        if portfolio_name not in self.portfolios:
            raise ValueError(f"Portfolio '{portfolio_name}' not found")
        
        portfolio = self.portfolios[portfolio_name]
        sorted_portfolio = self._sort_portfolio_holdings(portfolio, sort_by, sort_order)
        return sorted_portfolio
    
    def get_all_portfolios(self) -> List[Portfolio]:
        return list(self.portfolios.values())
    
    def refresh_portfolio_prices(self, portfolio_name: str, sort_by: str = "symbol", sort_order: str = "asc") -> Portfolio:
        """Refresh current prices for all holdings in a portfolio"""
        if portfolio_name not in self.portfolios:
            raise ValueError(f"Portfolio '{portfolio_name}' not found")
        
        portfolio = self.portfolios[portfolio_name]
        
        # Clear price cache to force fresh data
        self.price_cache.clear()
        
        logger.info(f"Refreshing prices for portfolio: {portfolio_name}")
        
        for holding in portfolio.holdings:
            try:
                # Get fresh current price
                current_price = self._get_current_price(holding.symbol)
                
                if current_price and current_price != holding.currentPrice:
                    # Update holding with new price
                    holding.currentPrice = current_price
                    holding.totalValue = holding.quantity * current_price
                    total_cost = holding.quantity * holding.avgCost
                    holding.gainLoss = holding.totalValue - total_cost
                    holding.gainLossPercent = (holding.gainLoss / total_cost) * 100 if total_cost != 0 else 0
                    
                    logger.info(f"Updated {holding.symbol}: ${current_price:.2f} (was ${holding.currentPrice:.2f})")
                
            except Exception as e:
                logger.error(f"Error refreshing price for {holding.symbol}: {e}")
                continue
        
        # Recalculate portfolio totals
        portfolio.totalValue = sum(holding.totalValue for holding in portfolio.holdings)
        portfolio.totalGainLoss = sum(holding.gainLoss for holding in portfolio.holdings)
        total_cost = portfolio.totalValue - portfolio.totalGainLoss
        portfolio.percentageChange = (portfolio.totalGainLoss / total_cost) * 100 if total_cost != 0 else 0
        
        # Return sorted portfolio
        sorted_portfolio = self._sort_portfolio_holdings(portfolio, sort_by, sort_order)
        return sorted_portfolio
    
    def get_stock_quote(self, symbol: str) -> Dict[str, Any]:
        try:
            # Use our improved price fetching method
            current_price = self._get_current_price(symbol)
            
            if current_price is None:
                return {
                    'symbol': symbol,
                    'currentPrice': 0,
                    'previousClose': 0,
                    'changePercent': 0,
                    'marketCap': 0,
                    'volume': 0,
                    'message': 'Price data temporarily unavailable due to rate limiting'
                }
            
            # For previous close, try a simple historical call
            previous_close = None
            try:
                ticker = yf.Ticker(symbol)
                hist = ticker.history(period="2d")
                if len(hist) >= 2:
                    previous_close = float(hist['Close'].iloc[-2])
                elif len(hist) == 1:
                    previous_close = current_price  # Use current as previous if only one day
            except:
                previous_close = current_price  # Fallback
            
            change_percent = 0
            if previous_close and previous_close != 0:
                change_percent = ((current_price - previous_close) / previous_close) * 100
            
            return {
                'symbol': symbol,
                'currentPrice': current_price,
                'previousClose': previous_close or 0,
                'changePercent': change_percent,
                'marketCap': 0,  # Skip market cap to avoid rate limiting
                'volume': 0     # Skip volume to avoid rate limiting
            }
            
        except Exception as e:
            logger.error(f"Error fetching quote for {symbol}: {e}")
            # Return graceful fallback instead of raising exception
            return {
                'symbol': symbol,
                'currentPrice': 0,
                'previousClose': 0,
                'changePercent': 0,
                'marketCap': 0,
                'volume': 0,
                'error': str(e)
            }
    
    def _sort_portfolio_holdings(self, portfolio: Portfolio, sort_by: str, sort_order: str) -> Portfolio:
        """Sort portfolio holdings by the specified column and order"""
        
        # Valid sortable columns
        valid_sort_fields = {
            'symbol': 'symbol',
            'stockName': 'stockName', 
            'quantity': 'quantity',
            'avgCost': 'avgCost',
            'currentPrice': 'currentPrice',
            'totalValue': 'totalValue',
            'gainLoss': 'gainLoss',
            'gainLossPercent': 'gainLossPercent',
            'holdTime': 'holdTime',
            'cagr': 'cagr',
            'sector': 'sector',
            'industry': 'industry',
            'beta': 'beta'
        }
        
        # Validate sort field
        if sort_by not in valid_sort_fields:
            logger.warning(f"Invalid sort field '{sort_by}', using default 'symbol'")
            sort_by = 'symbol'
        
        # Validate sort order
        if sort_order.lower() not in ['asc', 'desc']:
            logger.warning(f"Invalid sort order '{sort_order}', using default 'asc'")
            sort_order = 'asc'
        
        # Create a copy of the portfolio to avoid modifying the original
        import copy
        sorted_portfolio = copy.deepcopy(portfolio)
        
        # Sort holdings based on the specified field
        reverse_order = sort_order.lower() == 'desc'
        
        def get_sort_key(holding: StockHolding):
            """Get the value to sort by, handling None values appropriately"""
            # Hold time strings don't sort numerically; use purchase date instead
            # (negated so ascending hold time = most recent purchase first)
            if sort_by == 'holdTime':
                if holding.purchaseDate is None:
                    return float('inf') if not reverse_order else float('-inf')
                return -holding.purchaseDate.timestamp()

            value = getattr(holding, sort_by, None)

            if value is None:
                # Put None values at the end regardless of sort order
                return float('inf') if not reverse_order else float('-inf')
            
            # Handle string sorting case-insensitively  
            if isinstance(value, str):
                return value.lower()
                
            return value
        
        try:
            sorted_portfolio.holdings = sorted(
                sorted_portfolio.holdings,
                key=get_sort_key,
                reverse=reverse_order
            )
            
            logger.info(f"Sorted portfolio '{portfolio.portfolioName}' by {sort_by} ({sort_order})")
            
        except Exception as e:
            logger.error(f"Error sorting portfolio holdings: {e}")
            # Return original portfolio if sorting fails
            return portfolio

        return sorted_portfolio

    def _get_risk_free_rate(self) -> float:
        """Fetch 10-Year Treasury yield (^TNX) as risk-free rate"""
        try:
            tnx = yf.Ticker("^TNX")
            hist = tnx.history(period="5d")
            if not hist.empty:
                rate = float(hist['Close'].iloc[-1]) / 100  # Convert from percentage
                logger.info(f"Risk-free rate (10Y Treasury): {rate:.4f}")
                return rate
        except Exception as e:
            logger.warning(f"Could not fetch risk-free rate: {e}")
        return 0.04  # Default fallback 4%

    def _get_market_return(self) -> float:
        """Calculate 5-year annualized S&P 500 return"""
        try:
            sp500 = yf.Ticker("^GSPC")
            hist = sp500.history(period="5y")
            if not hist.empty and len(hist) > 1:
                start_price = float(hist['Close'].iloc[0])
                end_price = float(hist['Close'].iloc[-1])
                years = len(hist) / 252  # Trading days per year
                annualized_return = (end_price / start_price) ** (1 / years) - 1
                logger.info(f"Market return (S&P 500 5Y annualized): {annualized_return:.4f}")
                return annualized_return
        except Exception as e:
            logger.warning(f"Could not calculate market return: {e}")
        return 0.10  # Default fallback 10%

    def _calculate_capm_data(self, symbol: str, info: Dict, risk_free_rate: float, market_return: float) -> Dict[str, Any]:
        """Calculate CAPM data for a stock"""
        from models import CAPMData

        beta = info.get('beta')
        dividend_yield = info.get('dividendYield', 0) or 0  # Raw decimal from yfinance
        current_price = info.get('currentPrice', info.get('regularMarketPrice'))
        target_price = info.get('targetMeanPrice')
        debt_to_equity = info.get('debtToEquity')

        capm_return = None
        expected_return = None
        potential_upside = None

        if beta is not None:
            capm_return = risk_free_rate + beta * (market_return - risk_free_rate)
            expected_return = capm_return + dividend_yield/100

        if current_price and target_price and current_price > 0:
            potential_upside = ((target_price - current_price) / current_price) * 100

        return CAPMData(
            riskFreeRate=round(risk_free_rate * 100, 2) if risk_free_rate else None,
            marketReturn=round(market_return * 100, 2) if market_return else None,
            beta=round(beta, 4) if beta is not None else None,
            dividendYield=round(dividend_yield , 2) if dividend_yield else None,
            capmReturn=round(capm_return * 100, 2) if capm_return is not None else None,
            expectedReturn=round(expected_return * 100, 2) if expected_return is not None else None,
            currentPrice=round(current_price, 2) if current_price else None,
            targetPrice=round(target_price, 2) if target_price else None,
            potentialUpside=round(potential_upside, 2) if potential_upside is not None else None,
            debtToEquity=round(debt_to_equity, 2) if debt_to_equity is not None else None,
        ).dict()

    def compare_stocks(self, symbol1: str, symbol2: str, days: int = 365) -> Dict[str, Any]:
        """Compare two stocks with shared CAPM parameters"""
        risk_free_rate = self._get_risk_free_rate()
        market_return = self._get_market_return()

        stock1 = self.get_stock_analysis(symbol1, days, risk_free_rate=risk_free_rate, market_return=market_return)
        stock2 = self.get_stock_analysis(symbol2, days, risk_free_rate=risk_free_rate, market_return=market_return)

        return {
            "stock1": stock1,
            "stock2": stock2,
            "riskFreeRate": round(risk_free_rate * 100, 2),
            "marketReturn": round(market_return * 100, 2),
        }

    def get_stock_analysis(self, symbol: str, days: int = 365, risk_free_rate: float = None, market_return: float = None) -> Dict[str, Any]:
        """Get comprehensive stock analysis data"""
        try:
            from models import (CompanyProfile, StockQuoteDetailed, PriceTarget,
                               RecommendationTrend, BasicFinancials, CandleData,
                               StockAnalysis)

            ticker = yf.Ticker(symbol)
            info = ticker.info

            # Company Profile
            company_profile = CompanyProfile(
                symbol=symbol,
                longName=info.get('longName'),
                industry=info.get('industry'),
                sector=info.get('sector'),
                country=info.get('country'),
                website=info.get('website'),
                marketCap=info.get('marketCap'),
                currency=info.get('currency', 'USD'),
                description=info.get('longBusinessSummary')
            )

            # Detailed Quote
            current_price = info.get('currentPrice', info.get('regularMarketPrice', 0))
            previous_close = info.get('previousClose', 0)
            change = current_price - previous_close
            change_percent = (change / previous_close * 100) if previous_close > 0 else 0

            quote = StockQuoteDetailed(
                symbol=symbol,
                currentPrice=current_price,
                change=change,
                changePercent=change_percent,
                high=info.get('dayHigh', info.get('regularMarketDayHigh', 0)),
                low=info.get('dayLow', info.get('regularMarketDayLow', 0)),
                open=info.get('open', info.get('regularMarketOpen', 0)),
                previousClose=previous_close,
                volume=info.get('volume', info.get('regularMarketVolume'))
            )

            # Price Target
            price_target = PriceTarget(
                targetMean=info.get('targetMeanPrice'),
                targetHigh=info.get('targetHighPrice'),
                targetLow=info.get('targetLowPrice'),
                numberOfAnalysts=info.get('numberOfAnalystOpinions')
            )

            # Recommendations
            recommendations = None
            try:
                recs = ticker.recommendations
                if recs is not None and len(recs) > 0:
                    latest = recs.tail(10)
                    rec_counts = latest['To Grade'].value_counts() if 'To Grade' in latest.columns else {}

                    buy_count = (rec_counts.get('Buy', 0) + rec_counts.get('Strong Buy', 0) +
                               rec_counts.get('Outperform', 0))
                    hold_count = rec_counts.get('Hold', 0) + rec_counts.get('Neutral', 0)
                    sell_count = (rec_counts.get('Sell', 0) + rec_counts.get('Strong Sell', 0) +
                                rec_counts.get('Underperform', 0))

                    recommendations = RecommendationTrend(
                        buy=int(buy_count),
                        hold=int(hold_count),
                        sell=int(sell_count)
                    )
            except Exception as e:
                logger.warning(f"Could not fetch recommendations for {symbol}: {e}")

            # Basic Financials
            financials = BasicFinancials(
                peRatio=info.get('trailingPE'),
                forwardPE=info.get('forwardPE'),
                priceToBook=info.get('priceToBook'),
                dividendYield=info.get('dividendYield', 0) if info.get('dividendYield') else None,
                beta=info.get('beta'),
                fiftyTwoWeekHigh=info.get('fiftyTwoWeekHigh'),
                fiftyTwoWeekLow=info.get('fiftyTwoWeekLow'),
                marketCap=info.get('marketCap')
            )

            # Historical Candles — fetch 5y once, use it for both the
            # requested candle window and the YTD/1Y/5Y change metrics
            candles = []
            try:
                history = ticker.history(period="5y", interval='1d')

                if not history.empty:
                    closes = history['Close']
                    tz = closes.index.tz
                    now = datetime.now()

                    def to_ts(dt):
                        ts = pd.Timestamp(dt)
                        return ts.tz_localize(tz) if tz is not None else ts

                    def pct_from(baseline):
                        if baseline and current_price:
                            return (current_price - baseline) / baseline * 100
                        return None

                    ytd_prior = closes[closes.index < to_ts(datetime(now.year, 1, 1))]
                    if not ytd_prior.empty:
                        quote.ytdChangePercent = pct_from(float(ytd_prior.iloc[-1]))

                    year_prior = closes[closes.index <= to_ts(now - timedelta(days=365))]
                    if not year_prior.empty:
                        quote.oneYearChangePercent = pct_from(float(year_prior.iloc[-1]))

                    quote.fiveYearChangePercent = pct_from(float(closes.iloc[0]))

                    window = history[history.index >= to_ts(now - timedelta(days=days))]
                    for idx, row in window.iterrows():
                        candle = CandleData(
                            timestamp=int(idx.timestamp()),
                            open=float(row['Open']),
                            high=float(row['High']),
                            low=float(row['Low']),
                            close=float(row['Close']),
                            volume=int(row['Volume'])
                        )
                        candles.append(candle)
            except Exception as e:
                logger.warning(f"Could not fetch historical data for {symbol}: {e}")

            quote.purchasePrice = self._get_avg_purchase_price(symbol)

            # CAPM Calculation
            capm_data = None
            try:
                if risk_free_rate is None:
                    risk_free_rate = self._get_risk_free_rate()
                if market_return is None:
                    market_return = self._get_market_return()
                capm_data = self._calculate_capm_data(symbol, info, risk_free_rate, market_return)
            except Exception as e:
                logger.warning(f"Could not calculate CAPM data for {symbol}: {e}")

            analysis = StockAnalysis(
                symbol=symbol,
                companyProfile=company_profile,
                quote=quote,
                priceTarget=price_target,
                recommendations=recommendations,
                financials=financials,
                candles=candles,
                capmData=capm_data
            )

            return analysis.dict()

        except Exception as e:
            logger.error(f"Error fetching stock analysis for {symbol}: {e}")
            raise

    def _get_avg_purchase_price(self, symbol: str) -> Optional[float]:
        """Weighted average cost of a symbol across all loaded portfolios."""
        total_qty = 0
        total_cost = 0.0
        for portfolio in self.portfolios.values():
            for holding in portfolio.holdings:
                if holding.symbol == symbol:
                    total_qty += holding.quantity
                    total_cost += holding.quantity * holding.avgCost
        return (total_cost / total_qty) if total_qty else None

    def get_all_portfolio_stocks(self) -> List[Dict[str, str]]:
        """Get list of all unique stocks across all portfolios"""
        stocks = set()
        for portfolio in self.portfolios.values():
            for holding in portfolio.holdings:
                stocks.add((holding.symbol, holding.stockName))

        return [{"symbol": symbol, "name": name} for symbol, name in sorted(stocks)]

    def get_earnings_calendar(self) -> List[Dict]:
        """Get earnings calendar for all unique portfolio stocks, current + next 2 weeks"""
        all_stocks = self.get_all_portfolio_stocks()
        today = datetime.now().date()
        end_date = today + timedelta(days=21)

        earnings_events = []

        for stock in all_stocks:
            symbol = stock['symbol']
            try:
                ticker = yf.Ticker(symbol)
                calendar = ticker.calendar

                if calendar is None:
                    continue

                # calendar may be a dict or a DataFrame depending on yfinance version
                if hasattr(calendar, 'to_dict'):
                    cal_dict = {k: v[0] if hasattr(v, '__getitem__') else v
                                for k, v in calendar.to_dict().items()}
                else:
                    cal_dict = calendar

                raw_dates = cal_dict.get('Earnings Date', [])
                if not isinstance(raw_dates, list):
                    raw_dates = [raw_dates]

                eps_estimate = None
                revenue_estimate = None
                try:
                    raw_eps = cal_dict.get('Earnings Average') or cal_dict.get('EPS Estimate')
                    raw_rev = cal_dict.get('Revenue Average') or cal_dict.get('Revenue Estimate')
                    if raw_eps is not None:
                        eps_estimate = float(raw_eps)
                    if raw_rev is not None:
                        revenue_estimate = float(raw_rev)
                except (TypeError, ValueError):
                    pass

                valid_dates = []
                for d in raw_dates:
                    if d is None:
                        continue
                    if hasattr(d, 'date'):
                        d = d.date()
                    elif isinstance(d, str):
                        try:
                            d = datetime.strptime(d, '%Y-%m-%d').date()
                        except ValueError:
                            continue
                    if today <= d <= end_date:
                        valid_dates.append(d)

                if valid_dates:
                    valid_dates.sort()
                    date_start = valid_dates[0]
                    date_end = valid_dates[-1] if len(valid_dates) > 1 and valid_dates[-1] != date_start else None

                    earnings_events.append({
                        'symbol': symbol,
                        'stockName': stock['name'],
                        'earningsDate': date_start.isoformat(),
                        'earningsDateEnd': date_end.isoformat() if date_end else None,
                        'epsEstimate': eps_estimate,
                        'revenueEstimate': revenue_estimate,
                    })

            except Exception as e:
                logger.warning(f"Could not fetch earnings calendar for {symbol}: {e}")

        return sorted(earnings_events, key=lambda x: x['earningsDate'])