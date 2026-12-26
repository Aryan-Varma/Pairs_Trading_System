%GATHERING DATA FROM EXCEL AND HANDLING THE GIVEN DATA
data = readtable(fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'stock_prices.xlsx'));
% Extracting the relevant columns for Pepsi and Coke
company_index = ['JPM', 'WFC', 'BAC', 'GS', 'AAPL', 'MSFT', 'XOM', 'CVX', 'KO', 'PEP', 'DUK', 'SO'];
num1 = 1;
num2 = 2;
window_length = 30;

stock1 = data{:, num1};
stock2 = data{:, num2};
% Convert to log values
stock1_log = log(stock1);
stock2_log= log(stock2);

%SIMULTANEOUS MODELLING AND TESTING
%setting variables
initial_budget = 1000000;
budget = initial_budget;
entry_threshold = 1.0;
exit_threshold = 0;

%backtest loop variables
pos = 0;
shares1 = 0;
shares2 = 0;
cash = budget;
daily_portfolio_value = zeros(length(stock1_log)-window_length, 1);
daily_h_value = zeros(length(stock2_log)-window_length, 1);
h_count = 0;

for i = 1:length(stock1)-window_length
    %modelling matrices
    stock1m = stock1_log(i:i+window_length-1);
    stock2m = stock2_log(i:i+window_length-1);

    %model paramters
    beta = stock2m\stock1m;
    spread = stock1m-beta*stock2m;
    spread_mean = mean(spread);
    spread_std = std(spread);

    [h, pValue, stat, cValue] = adftest(spread, 'Model','AR');
    daily_h_value(i) = h;
    
    if h == 1 || h_count <= 5
        if h == 0
            h_count = h_count + 1;
        elseif h == 1
            h_count = 0;
        end
        %variables for current value
        p1 = stock1(i+window_length);
        p2 = stock2(i+window_length);
        p1_log = stock1_log(i+window_length);
        p2_log = stock2_log(i+window_length);
    
        spread_curr = p1_log - beta*p2_log;
        current_z = (spread_curr - spread_mean)/spread_std;
    
        % Trading logic based on z-score thresholds
        %exit signal
        if (pos == 1 && current_z <= exit_threshold) || (pos == -1 && current_z>=exit_threshold)
            cash = cash + shares1*p1 + shares2*p2;
            shares1 = 0;
            shares2 = 0;
            pos = 0;
        
        %entry signal 1 
        elseif pos == 0 && current_z > entry_threshold
            pos = -1;
    
            amount1 = (beta / (1 + beta)) * cash;
            amount2 = cash - amount1;
    
            shares1 = pos*amount1 / p1;
            shares2 = -pos*amount2 / p2;
    
            cash = cash - (shares1 * p1) - (shares2 * p2);
    
        elseif pos == 0 && current_z < -entry_threshold
            pos = 1;
    
            amount1 = (beta / (1 + beta)) * cash;
            amount2 = cash - amount1;
    
            shares1 = amount1 / p1;
            shares2 = -amount2 / p2;
    
            cash = cash - (shares1 * p1) - (shares2 * p2);
        end
        daily_portfolio_value(i) = cash + (shares1 * p1) + (shares2 * p2);
    elseif h_count>5
        cash = cash + p1*shares1 + p2*shares2;
        shares2 = 0;
        shares1 = 0;
        daily_portfolio_value(i) = cash;
        pos = 0;
    end

end
final_value = cash + (shares1 * p1) + (shares2 * p2);
shares1 = 0;
shares2 = 0;
total_pnl = final_value - initial_budget;


plot(daily_portfolio_value);
hold on 
plot([0, 1000], [1000000, 1000000])
title('Daily PNL')
xlabel('day')
ylabel('PNL')