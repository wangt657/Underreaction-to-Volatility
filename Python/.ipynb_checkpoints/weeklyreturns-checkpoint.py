import pandas as pd
import numpy as np
from joblib import Parallel, delayed
import wrds
import time
import psutil



start_time = time.time()

# Establish a connection to WRDS
conn = wrds.Connection()

# SQL Query to extract daily stock returns for common stocks (shrcd = 10 or 11)
query =query = """
    SELECT a.permno, a.date, a.ret, b.shrcd,b.exchcd
    FROM crsp.dsf a
    LEFT JOIN crsp.stocknames b
    ON a.permno = b.permno
    WHERE a.date BETWEEN '1986-01-01' AND '2022-12-31'
    AND b.namedt <= a.date AND a.date <= b.nameenddt
"""

# Execute the query and store the result in a pandas DataFrame
daily_returns = conn.raw_sql(query)

# Ensure DATE is in datetime format
daily_returns['date'] = pd.to_datetime(daily_returns['date'])

# Sort daily_returns by permno and date
daily_returns = daily_returns.sort_values(['permno', 'date']).drop_duplicates(subset=['permno', 'date'], keep='first')

# Filter rows where shrcd is 10 or 11
daily_returns = daily_returns[(daily_returns['shrcd'] == 10) | (daily_returns['shrcd'] == 11)]
daily_returns = daily_returns[(daily_returns['exchcd'] == 1) | (daily_returns['exchcd'] == 2)| (daily_returns['exchcd'] == 3)]

# Drop the shrcd column
daily_returns = daily_returns.drop('shrcd', axis=1)

# Set 'date' as index
daily_returns.set_index('date', inplace=True)

# Calculate weekly returns for each PERMNO
weekly_returns = daily_returns.groupby('permno')['ret'].apply(lambda x: (x + 1).resample('W-Wed').prod() - 1).dropna()

# Convert weekly_returns to a DataFrame
weekly_returns = weekly_returns.to_frame('Weekly Return').reset_index()

# Rename 'date' column to 'Week Ending'
weekly_returns.rename(columns={'date': 'Week Ending'}, inplace=True)

weekly_returns.to_csv('weeklyreturns.csv', index=False)