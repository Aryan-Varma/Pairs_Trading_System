%GATHERING DATA FROM EXCEL AND HANDLING THE GIVEN DATA
data = readtable(fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'stock_prices.xlsx'));
% Extracting the relevant columns for Pepsi and Coke
company_index = ['JPM', 'WFC', 'BAC', 'GS', 'AAPL', 'MSFT', 'XOM', 'CVX', 'KO', 'PEP', 'DUK', 'SO'];
num1 = 1;
num2 = 2;

stock1 = data{:, num1};
stock2 = data{:, num2};
% Convert to log values
stock1_log = log(stock1);
stock2_log= log(stock2);

%seperating training and testing data
stock1t = stock1(1:900);
stock2t= stock2(1:900);

stock1_logt = stock1_log(1:900);
stock2_logt = stock2_log(1:900);

% Separating the testing data for both stocks
stock1T = stock1(901:end);
stock2T = stock2(901:end);

stock1_logT = stock1_log(901:end);
stock2_logT = stock2_log(901:end);

%ACTUAL MODELLING OF THE SPREAD
%Checking if the individual assets are stationary or not
[h1, pValue1, stat1, cValue1] = adftest(stock1t, 'Model','AR');
[h2, pValue2, stat2, cValue2] = adftest(stock2t, 'Model','AR');

%Running a regression to model their spread a function
beta = stock2_logt\stock1_logt;
spread = stock1_logt-beta*stock2_logt;

[h3, pValue3, stat3, cValue3] = adftest(spread, 'Model','AR');

%Checking the Z-score
spread_mean = mean(spread);
spread_std = std(spread);
z_score = (spread-spread_mean)/spread_std;

%PERFORMING BACKTESTING AND CHECKING PNL
%setting variables
initial_budget = 1000000;
budget = initial_budget;
entry_threshold = 1.0;
exit_threshold = 0;

%spread and z_score for Testing using trained parameters
spreadT = stock1_logT - beta * stock2_logT;
z_scoreT = (spreadT - spread_mean) / spread_std;

%backtest loop variables
pos = 0;
shares1 = 0;
shares2 = 0;
cash = budget;
daily_portfolio_value = zeros(length(z_scoreT), 1);

for i = 1:length(z_scoreT)
    current_z = z_scoreT(i);
    p1 = stock1T(i);
    p2 = stock2T(i);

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

        shares1 = -amount1 / p1;
        shares2 = amount2 / p2;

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
end 

final_value = cash + (shares1 * stock1T(end)) + (shares2 * stock2T(end));
shares1 = 0;
shares2 = 0;
total_pnl = final_value - initial_budget;

%PLOTS

%plot of spread
figure (1)
plot(spread)
title('Spread of given pair')
xlabel('day')
ylabel('spread')

%plot z-score
figure (2)
plot(z_score, '.')
title('Z-Score of the given spread')
hold on
plot(z_scoreT, '.')
xlabel('day')
ylabel('spread')

%plot of stock prices
figure (3)
plot(stock1t);
hold on 
plot(stock2t);
title('Stock prices that is being used for testing')
xlabel('day')
ylabel('price')


figure (4)
plot(daily_portfolio_value);
title('Daily PNL')
xlabel('day')
ylabel('PNL')







