import pandas as pd
import numpy as np
from joblib import Parallel, delayed
import wrds

# Establish a connection to WRDS
conn = wrds.Connection()

# SQL Query to extract daily stock returns for common stocks (shrcd = 10 or 11)
query = """
SELECT permno, date, ret
FROM crsp.dsf
WHERE permno<40000 and date BETWEEN '2021-01-01' AND '2022-12-31'
"""

# Execute the query and store the result in a pandas DataFrame
daily_returns = conn.raw_sql(query)

# Ensure DATE is in datetime format
daily_returns['date'] = pd.to_datetime(daily_returns['date'])

# Print column names to verify 'date' exists
print(daily_returns.columns)

# Sort daily_returns by permno and date
daily_returns = daily_returns.sort_values(['permno', 'date'])

# Set 'date' as index
daily_returns.set_index('date', inplace=True)

# Calculate weekly returns for each PERMNO
weekly_returns = daily_returns.groupby('permno')['ret'].apply(lambda x: (x + 1).resample('W-Wed').prod() - 1).dropna()

# Convert weekly_returns to a DataFrame
weekly_returns = weekly_returns.to_frame('Weekly Return').reset_index()

# Rename 'date' column to 'Week Ending'
weekly_returns.rename(columns={'date': 'Week Ending'}, inplace=True)

# Add a column to track the number of observations used to calculate each weekly return
#weekly_returns['Num Observations'] = daily_returns.groupby('permno')['ret'].resample('W-Wed').count().values
def calculate_correlations(weekly_returns, date):
    # Filter data up to the given date
    filtered_data = weekly_returns[weekly_returns['Week Ending'] <= date]
    
    # Select the most recent 52 weeks
    recent_data = filtered_data[filtered_data['Week Ending'] >= (date - pd.DateOffset(weeks=52))]
    
    # Pivot data to have stocks as columns
    pivoted_data = recent_data.pivot(index='Week Ending', columns='permno', values='Weekly Return')
    
    # Filter out stocks with less than 52 returns or missing returns
    stock_counts = recent_data['permno'].value_counts()
    valid_stocks = stock_counts[stock_counts >= 50].index
    pivoted_data = pivoted_data[valid_stocks]
    
    # Calculate pairwise correlations
    correlations = pivoted_data.corr(method='pearson')
    
    return correlations
# Get the minimum and maximum dates in weekly_returns
min_date = weekly_returns['Week Ending'].min()
max_date = weekly_returns['Week Ending'].max()

# Generate a list of dates for the end of June and December
dates = pd.date_range(min_date, max_date, freq='MS')  # Generate dates for the start of each month
dates = dates[dates.month.isin([6, 12])]  # Select only June and December dates
dates = dates + pd.DateOffset(months=1, days=-1)  # Move dates to the end of the month

# Use parallel computing to calculate correlations for each date
correlations = Parallel(n_jobs=-1)(delayed(calculate_correlations)(weekly_returns, date) for date in dates)

# Store correlations in a dictionary with dates as keys
correlations_dict = {date: correlation for date, correlation in zip(dates, correlations)}

data = []

# Iterate over the correlations_dict
for date, correlations in correlations_dict.items():
    # Iterate over the correlations matrix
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
correlations_df = pd.DataFrame(data)
#print(correlations_dict)
correlations_df.to_csv('pairwise_correlations.csv', index=False)
# Close the WRDS connection
conn.close()