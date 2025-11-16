import pandas as pd
import numpy as np
from joblib import Parallel, delayed
import wrds
import time
import psutil


# Create a process object to track memory usage
process = psutil.Process()

# Print memory usage every second
def print_memory_usage():
    while True:
        print(process.memory_info().rss)
        time.sleep(1)

# Start printing memory usage in a separate thread
import threading
threading.Thread(target=print_memory_usage).start()

start_time = time.time()

# Establish a connection to WRDS
conn = wrds.Connection()

# SQL Query to extract daily stock returns for common stocks (shrcd = 10 or 11)
query =query = """
    SELECT a.permno, a.date, a.ret, b.shrcd
    FROM crsp.dsf a
    LEFT JOIN crsp.stocknames b
    ON a.permno = b.permno
    WHERE a.date BETWEEN '1997-06-01' AND '2000-12-31'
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

def calculate_correlations(recent_data, date):
    # Filter data up to the given date
    #filtered_data = weekly_returns[weekly_returns['Week Ending'] <= date]
    
    # Select the most recent 52 weeks
    #recent_data = filtered_data[filtered_data['Week Ending'] >= (date - pd.DateOffset(weeks=52))]
    
    # Pivot data to have stocks as columns
    pivoted_data = recent_data.pivot(index='Week Ending', columns='permno', values='Weekly Return')
    
    # Filter out stocks with less than 52 returns or missing returns
    stock_counts = recent_data['permno'].value_counts()
    valid_stocks = stock_counts[stock_counts >= 50].index
    pivoted_data = pivoted_data[valid_stocks]
    
    # Calculate pairwise correlations
    correlations = pivoted_data.corr(method='pearson')
    
    data = []
    for i in range(len(correlations.columns)):
        for j in range(i+1, len(correlations.columns)):
            # Append the data to the list
            data.append({
                'Date': date,
                'Permno1': correlations.columns[i],
                'Permno2': correlations.columns[j],
                'Correlation': correlations.iloc[i, j]
            })

    # Convert the list to a DataFrame
    correlations_df = pd.DataFrame(data, columns=['Date', 'Permno1', 'Permno2', 'Correlation'])

    # Sort by Correlation and keep top 100 for each Permno1
    
    correlations_df = correlations_df.sort_values(['Permno1', 'Correlation'], ascending=[True, False]).groupby('Permno1').head(100)

    return correlations_df

# Get the minimum and maximum dates in weekly_returns
min_date = weekly_returns['Week Ending'].min()
max_date = weekly_returns['Week Ending'].max()

# Generate a list of dates for the end of June and December
dates = pd.date_range(min_date, max_date, freq='MS')  # Generate dates for the start of each month
dates = dates[dates.month.isin([6, 12])]  # Select only June and December dates
dates = dates + pd.DateOffset(months=1, days=-1)  # Move dates to the end of the month


# Pre-process data into chunks
chunks = [weekly_returns[(weekly_returns['Week Ending'] <= date) & (weekly_returns['Week Ending'] >= date - pd.DateOffset(weeks=52))] for date in dates]

# Parallelize the calculation
correlations = Parallel(n_jobs=-1)(delayed(calculate_correlations)(chunk, date) for chunk, date in zip(chunks, dates))

# Use parallel computing to calculate correlations for each date
#correlations = Parallel(n_jobs=-1)(delayed(calculate_correlations)(weekly_returns, date) for date in dates)

# Stack the DataFrames together
correlations_df = pd.concat(correlations, ignore_index=True)

# Save the output to a CSV file
correlations_df.to_csv('pairwise_correlations96.csv', index=False)

# Close the WRDS connection
conn.close()


end_time = time.time()
run_time = end_time - start_time

print(f"Run time: {run_time:.2f} seconds")