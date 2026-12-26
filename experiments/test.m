% GATHERING DATA FROM EXCEL AND HANDLING THE GIVEN DATA
data = readtable(fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'stock_prices.xlsx'));

% Extracting the relevant columns (e.g., 1 and 2)
company_index = {'JPM', 'WFC', 'BAC', 'GS', 'AAPL', 'MSFT', 'XOM', 'CVX', 'KO', 'PEP', 'DUK', 'SO'};
num1 = 3;
num2 = 4;
window_length = 30;

stock1 = data{:, num1};
stock2 = data{:, num2};

% Convert to log values
stock1_log = log(stock1);
stock2_log = log(stock2);

% Calculate beta and raw spread (corrected variable names)
beta = stock2_log \ stock1_log; 
spread = stock1_log - beta * stock2_log;

% --- LTI FILTER IMPLEMENTATION ---
% Define the pole location alpha (must be 0 < alpha < 1 for stability)
% A higher alpha approaches 1, creating a heavier smoothing effect (EMA).
alpha = 0.9; 

% Numerator coefficient (b) from H(z): 1 - alpha
b = 1 - alpha;
% Denominator coefficients (a) from H(z): 1 - alpha*z^-1
a = [1, -alpha];

% Apply the Difference Equation using MATLAB's filter function
filtered_spread = filter(b, a, spread);


% --- PLOTTING ---
figure(1)
% Plot raw spread e[n] in a lighter color so it sits in the background
plot(spread, 'Color', [0.7 0.7 0.7], 'DisplayName', 'Raw Spread e[n]') 
hold on

% Plot the filtered state s[n] on top
plot(filtered_spread, 'b', 'LineWidth', 1.5, 'DisplayName', 'Filtered Spread s[n]')
hold off

title('Pairs Trading Spread: Raw vs. LTI Filtered')
xlabel('Day')
ylabel('Spread')
legend('show')
grid on