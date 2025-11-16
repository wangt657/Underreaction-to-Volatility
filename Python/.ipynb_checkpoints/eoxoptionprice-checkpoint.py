import numpy as np
import pandas as pd
from concurrent.futures import ProcessPoolExecutor
import time

def american_option_pricing(S, K, T, r, q, sigma, option_type, steps=1000):
    """
    Price an American option using the binomial model.
    
    Parameters:
    - S: float, Current stock price
    - K: float, Strike price
    - T: float, Time to maturity (in years)
    - r: float, Risk-free interest rate (annualized)
    - q: float, Continuous dividend yield (annualized)
    - sigma: float, Volatility (annualized)
    - option_type: str, "call" for a call option, "put" for a put option
    - steps: int, Number of steps in the binomial tree
    
    Returns:
    - float, Price of the American option
    """
    # Time step
    dt = T / steps
    
    # Discount factor per step
    discount = np.exp(-r * dt)
    
    # Up and down factors
    u = np.exp(sigma * np.sqrt(dt))
    d = 1 / u
    
    # Probability of up movement
    p = (np.exp((r - q) * dt) - d) / (u - d)
    
    # Probability of down movement
    one_minus_p = 1 - p
    
    # Stock prices at maturity
    stock_prices = np.zeros(steps + 1)
    for i in range(steps + 1):
        stock_prices[i] = S * (u ** i) * (d ** (steps - i))
    
    # Option values at maturity
    option_values = np.zeros(steps + 1)
    if option_type == "call":
        option_values = np.maximum(stock_prices - K, 0)
    elif option_type == "put":
        option_values = np.maximum(K - stock_prices, 0)
    else:
        raise ValueError("Invalid option_type. Use 'call' or 'put'.")
    
    # Step back through the tree
    for step in range(steps - 1, -1, -1):
        for i in range(step + 1):
            # Discounted expected value
            continuation_value = discount * (p * option_values[i + 1] + one_minus_p * option_values[i])
            # Stock price at current node
            stock_price = S * (u ** i) * (d ** (step - i))
            # Early exercise value
            if option_type == "call":
                exercise_value = max(stock_price - K, 0)
            elif option_type == "put":
                exercise_value = max(K - stock_price, 0)
            # Option value at this node
            option_values[i] = max(continuation_value, exercise_value)
    
    return option_values[0]

start_time = time.time()

# Load data from CSV file
input_file = '/home/ou/wangt657/Underreaction to volatility/tables/update2024/Dissection/eoxinput.csv'  # Replace with your input file name
output_file = '/home/ou/wangt657/Underreaction to volatility/tables/update2024/Dissection/option_pricing_results.csv'  # Output file name

# Read the CSV file
data = pd.read_csv(input_file)


# Loop through each row in the input data

    
def calculate_option_prices(row):    
    S = row["spindx"]
    K = row["strike"]
    T = row["startT"]
    r = row["rf"]
    q = row["startq"]
    sigma = row["startiv"]
    Te=row["endT"]
    qe=row["endq"]
    sigmae=row["endiv"]
    Se=row["futspindx"]
    steps = int(row.get("steps", 1000))  # Default to 1000 steps if not provided
    
    # Calculate call and put prices
    call_price1 = american_option_pricing(S, K, T, r, q, sigma, "call", steps)
    put_price1 = american_option_pricing(S, K, T, r, q, sigma, "put", steps)
    call_price2 = american_option_pricing(Se, K, Te, r, qe, sigmae, "call", steps)
    put_price2 = american_option_pricing(Se, K, Te, r, qe, sigmae, "put", steps)
    return call_price1, call_price2, put_price1, put_price2

    
with ProcessPoolExecutor() as executor:
    results = list(executor.map(calculate_option_prices, [row for _, row in data.iterrows()]))

# Split results into call and put prices
call_prices1, call_prices2, put_prices1, put_prices2 = zip(*results)


# Add results to the DataFrame
data["Call Price1"] = call_prices1
data["Put Price1"] = put_prices1
data["Call Price2"] = call_prices2
data["Put Price2"] = put_prices2

# Save results to a new CSV file
data.to_csv(output_file, index=False)
print(f"Option prices saved to {output_file}")

end_time = time.time()
run_time = end_time - start_time

print(f"Run time: {run_time:.2f} seconds")