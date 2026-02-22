#!/usr/bin/env python3

import pandas as pd
from datetime import datetime, timedelta
import random

# Sample portfolio data with Purchase Dates for testing Hold Time and CAGR functionality
portfolio_data = [
    {
        'Portfolio Name': 'Tech Portfolio',
        'Stock Symbol': 'AAPL',
        'Quantity': 100,
        'Average Cost': 150.00,
        'Purchase Date': '2022-01-15'
    },
    {
        'Portfolio Name': 'Tech Portfolio', 
        'Stock Symbol': 'GOOGL',
        'Quantity': 50,
        'Average Cost': 120.00,
        'Purchase Date': '2021-06-10'
    },
    {
        'Portfolio Name': 'Tech Portfolio',
        'Stock Symbol': 'MSFT',
        'Quantity': 75,
        'Average Cost': 280.00,
        'Purchase Date': '2020-03-20'
    },
    {
        'Portfolio Name': 'Growth Portfolio',
        'Stock Symbol': 'NVDA',
        'Quantity': 25,
        'Average Cost': 200.00,
        'Purchase Date': '2023-01-01'
    },
    {
        'Portfolio Name': 'Growth Portfolio',
        'Stock Symbol': 'TSLA',
        'Quantity': 40,
        'Average Cost': 180.00,
        'Purchase Date': '2022-09-15'
    },
    {
        'Portfolio Name': 'Value Portfolio',
        'Stock Symbol': 'BRK-B',
        'Quantity': 20,
        'Average Cost': 300.00,
        'Purchase Date': '2021-12-01'
    },
    {
        'Portfolio Name': 'Value Portfolio',
        'Stock Symbol': 'JPM',
        'Quantity': 60,
        'Average Cost': 140.00,
        'Purchase Date': '2022-05-10'
    }
]

# Create DataFrame
df = pd.DataFrame(portfolio_data)

# Save to Excel file
output_file = '/Users/raghuramgangaraju/Library/CloudStorage/OneDrive-Personal/Python_Raghu/my_new_app/sample_portfolio_with_purchase_dates.xlsx'
df.to_excel(output_file, index=False)

print(f"✅ Sample Excel file created: {output_file}")
print("\n📋 New Excel Format Requirements:")
print("Required columns:")
print("- Portfolio Name")
print("- Stock Symbol")  
print("- Quantity")
print("- Average Cost")
print("- Purchase Date (NEW - format: YYYY-MM-DD)")
print("\n❌ No longer needed:")
print("- Stock Name (automatically fetched from yfinance)")
print(f"\n📊 Generated {len(portfolio_data)} sample holdings across 3 portfolios")
print("💡 Upload this file to see Hold Time and CAGR calculations in action!")