-- Create the project database
CREATE DATABASE IF NOT EXISTS taxi_hedge;
USE taxi_hedge;

-- Define the weather, taxi and market tables

CREATE table rain (
   station char(11),
   `date` date primary key, 
   precipitation DECIMAL(10,2) Not Null check (precipitation >= 0)
);

Create table taxi(
    `date` date PRIMARY key, FOREIGN KEY(DATE) REFERENCES rain(date),
    trips INT Not Null check (trips >= 0),
    cabs INT Not Null check (cabs >= 0),
    fare DECIMAL(12,2) Not Null check (fare >= 0)
);

Create table kalshi(
    `date` date PRIMARY key,
    yes_price DECIMAL(5,4) check (yes_price between 0 and 1),
    no_price DECIMAL(5,4) check (no_price between 0 and 1),
    result varchar(3) Not Null check (result in ('yes','no'))
);




-- Load the three CSV files

LOAD DATA LOCAL INFILE 'data/Chicago_rain.csv'
INTO TABLE rain
fields terminated by ","  
enclosed by '"'
ignore 1 lines;

LOAD Data Local infile 'data/taxi_daily.csv'
Into TABLE taxi
fields terminated by ","
enclosed by '"'
ignore 1 lines
(@rawdate, trips, cabs, fare, @ignore)
SET `date` = LEFT(@rawdate, 10);

LOAD DATA LOCAL INFILE 'data/Chicago_Kalshi_Rain_Daily.csv'
Into TABLE kalshi
fields terminated by ","
enclosed by '"'
ignore 1 lines
(`date`, @ignore, @ignore, @yes, @no, @ignore, @ignore,
result, @ignore, @ignore, @ignore, @ignore)
SET yes_price = NULLIF(@yes,''),
no_price = NULLIF(@no,'');

-- Find the five highest daily precipitation totals and fare totals in 2024
select precipitation, date
from rain
Where date between "2024-01-01" and "2024-12-31"
ORDER BY precipitation DESC
Limit 5;

select date, trips, cabs, fare 
From taxi
Where date between "2024-01-01" and "2024-12-31"
Order by fare DESC
Limit 5;

-- Summarize taxi activity and fare revenue in 2024
select sum(trips) as total_trips, 
round(sum(fare),2) as total_fare, 
avg(trips) as avg_daily_taxi_rides, 
round(avg(fare),2) as avg_daily_total_fare, 
Round(sum(fare)/sum(trips), 2) as avg_ride_fare
From taxi
Where date between "2024-01-01" and "2024-12-31";


-- Calculate average daily precipitation in 2024
select avg(precipitation) as avg_precipitation
from rain
Where date between "2024-01-01" and "2024-12-31";

-- Compare average daily fare revenue on dry and wet days
Select Case
When precipitation = 0.00 Then 'Sunny day'
Else 'Rainy day'
End as rain_categorization, round(avg(t.fare),2) as avg_revenue
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2024-12-31"
GROUP BY rain_categorization;

-- Compare taxi activity and fares across precipitation ranges
Select Case
When precipitation = 0.00 Then 'Dry day'
When precipitation between 0.01 and 0.10 then 'Light rain'
When precipitation between 0.11 and 0.50 then 'Moderate rain'
When precipitation between 0.51 and 1.00 then 'Heavy rain'
Else 'Extreme Rain'
End as rain_categorization, count(r.date) as number_of_days, 
sum(t.fare) as total_fare, 
round(avg(t.fare),2) as avg_daily_revenue, 
round(STDDEV_SAMP(t.fare),2) as sd_daily_revenue, 
max(t.fare) as max_fare, 
min(t.fare) as min_fare, 
round(avg(t.trips),0) as avg_daily_taxi_rides, 
round(avg(t.cabs),0) as avg_daily_taxi_cabs, 
round(sum(t.fare)/sum(t.cabs),2) as avg_fare_per_cab, 
round(sum(t.fare)/sum(t.trips),2) as avg_fare_per_trip
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2024-12-31"
GROUP BY rain_categorization;


-- Summarize taxi activity and fares by month
select monthname(r.date) as month, 
count(r.date) as number_of_days, 
sum(t.fare) as total_fare, 
round(avg(t.fare),2) as avg_daily_revenue, 
round(STDDEV_SAMP(t.fare),2) as sd_daily_revenue, 
max(t.fare) as max_fare, 
min(t.fare) as min_fare, 
round(avg(t.trips),0) as avg_daily_taxi_rides, 
round(avg(t.cabs),0) as avg_daily_taxi_cabs, 
round(sum(t.fare)/sum(t.cabs),2) as avg_fare_per_cab, 
round(sum(t.fare)/sum(t.trips),2) as avg_fare_per_trip
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2024-12-31"
GROUP BY month;

-- Compare wet and dry days within each calendar month across 2024 and 2025

Select Case
When precipitation = 0.00 Then 'Dry day'
When precipitation > 0.00 Then 'Rainy day' 
End as rain_categorization, monthname(r.date) as month, 
count(r.date) as number_of_days, 
sum(t.fare) as total_fare, 
round(avg(t.fare),2) as avg_daily_revenue, 
ROUND(STDDEV_SAMP(t.fare / t.cabs), 2) AS sd_revenue_per_cab, 
max(t.fare) as max_fare, 
min(t.fare) as min_fare, 
round(avg(t.trips),0) as avg_daily_taxi_rides, 
round(avg(t.cabs),0) as avg_daily_taxi_cabs, 
round(sum(t.fare)/sum(t.cabs),2) as avg_fare_per_cab, 
round(sum(t.fare)/sum(t.trips),2) as avg_fare_per_trip
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2025-12-31"
GROUP BY month, rain_categorization;

-- Identify months with above-average precipitation in 2024 and 2025
With monthly_rain as (
Select year(date) as year,
monthname(date) as month,
sum(precipitation) as total_precipitation
from rain
Where date between "2024-01-01" and "2025-12-31"
GROUP BY year, month
)
Select month,
round(avg(total_precipitation),2) as avg_monthly_precipitation
from monthly_rain
GROUP BY month
Having avg(total_precipitation) > (
Select avg(total_precipitation)
from monthly_rain
)
ORDER BY avg_monthly_precipitation DESC;
-- July, August and June had the highest average monthly precipitation totals

-- Compare revenue per active cab by weekday and precipitation in 2024 and 2025
Select Case
When precipitation = 0.00 Then 'Dry day'
When precipitation > 0.00 Then 'Rainy day' 
End as rain_categorization, dayname(r.date) as day, 
count(r.date) as number_of_days, 
sum(t.fare) as total_fare, 
round(avg(t.fare),2) as avg_daily_revenue, 
round(STDDEV_SAMP(t.fare / t.cabs),2) as sd_avg_cab_revenue, 
max(t.fare) as max_fare, 
min(t.fare) as min_fare, 
round(avg(t.trips),0) as avg_daily_taxi_rides, 
round(avg(t.cabs),0) as avg_daily_taxi_cabs, 
round(sum(t.fare)/sum(t.cabs),2) as revenue_per_cab_day, 
round(sum(t.fare)/sum(t.trips),2) as avg_fare_per_trip
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2025-12-31"
GROUP BY day, rain_categorization;
-- Fridays showed the largest percentage decline in revenue per active cab on wet days

-- Compare wet and dry revenue per active cab side by side for each weekday
With weekday_analysis as (
Select dayname(r.date) as day,
sum(Case When r.precipitation = 0.00 Then t.fare End) /
sum(Case When r.precipitation = 0.00 Then t.cabs End) as dry_revenue,
sum(Case When r.precipitation > 0.00 Then t.fare End) /
sum(Case When r.precipitation > 0.00 Then t.cabs End) as wet_revenue,
STDDEV_SAMP(Case When r.precipitation = 0.00 Then t.fare/t.cabs End) as dry_sd,
STDDEV_SAMP(Case When r.precipitation > 0.00 Then t.fare/t.cabs End) as wet_sd
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2025-12-31"
GROUP BY day
)
Select day,
round(dry_revenue,2) as dry_revenue_per_cab,
round(wet_revenue,2) as wet_revenue_per_cab,
round((wet_revenue-dry_revenue)/dry_revenue*100,2) as pct_change,
round(dry_sd,2) as dry_sd,
round(wet_sd,2) as wet_sd
from weekday_analysis
ORDER BY FIELD(day,'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday');


-- Rank revenue per active cab within each weekday and examine the bottom decile
With revenue_ranking as (
Select r.date,
dayname(r.date) as day,
r.precipitation,
t.fare/t.cabs as revenue_per_cab,
NTILE(10) OVER (PARTITION BY dayname(r.date) ORDER BY t.fare/t.cabs) as revenue_decile
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2025-12-31"
and t.cabs > 0)

Select day,
count(*) as total_days,
sum(Case When revenue_decile = 1 Then 1 Else 0 End) as worst_days,
round(avg(Case When precipitation > 0 Then 1 Else 0 End)*100,2) as overall_wet_pct,
round(avg(Case When revenue_decile = 1 Then
Case When precipitation > 0 Then 1 Else 0 End End)*100,2) as worst_days_wet_pct,
round(avg(Case When revenue_decile = 1 Then revenue_per_cab End),2) as worst_days_avg_revenue
from revenue_ranking
GROUP BY day
ORDER BY FIELD(day,'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday');

-- Precipitation occurred on 38 of 104 Fridays and 6 of the 11 lowest-revenue Fridays

-- Check whether the Friday revenue gap persisted from January through November 2026
Select Case
When precipitation = 0.00 Then 'Dry day'
When precipitation > 0.00 Then 'Rainy day'
End as rain_categorization,
count(r.date) as number_of_days,
round(sum(t.fare)/sum(t.cabs),2) as revenue_per_cab_day,
round(STDDEV_SAMP(t.fare/t.cabs),2) as sd_revenue_per_cab,
round(avg(t.trips),0) as avg_daily_taxi_rides,
round(avg(t.cabs),0) as avg_daily_taxi_cabs
from rain r join taxi t
on r.date = t.date
Where r.date between "2026-01-01" and "2026-11-30"
and dayname(r.date) = 'Friday'
and t.cabs > 0
GROUP BY rain_categorization;
-- Revenue per active cab averaged $198.08 on dry Fridays and $191.45 on wet Fridays

-- Test fixed YES contract sizes using the last recorded trade before each eligible Friday
With friday_hedge as (
Select r.date,
t.fare/t.cabs as revenue_per_cab,
k.yes_price,
k.result,
Case
When k.result = 'yes' Then 1 - k.yes_price
When k.result = 'no' Then 0 - k.yes_price
End as profit_per_contract
from rain r join taxi t
on r.date = t.date
join kalshi k
on r.date = k.date
Where dayname(r.date) = 'Friday'
and r.date between "2026-01-01" and "2026-11-30"
and k.yes_price is not null
and t.cabs > 0
),
contract_sizes as (
Select 0 as contracts
Union all Select 1
Union all Select 5
Union all Select 10
Union all Select 15
Union all Select 20
Union all Select 25
Union all Select 30
Union all Select 40
Union all Select 50
)
Select contracts,
count(*) as number_of_fridays,
round(avg(yes_price*contracts),2) as avg_contract_cost,
round(avg(revenue_per_cab + profit_per_contract*contracts),2) as avg_hedged_revenue,
round(STDDEV_SAMP(revenue_per_cab + profit_per_contract*contracts),2) as hedged_sd,
round(min(revenue_per_cab + profit_per_contract*contracts),2) as min_hedged_revenue,
round(max(revenue_per_cab + profit_per_contract*contracts),2) as max_hedged_revenue,
round(sum(profit_per_contract*contracts),2) as total_hedge_profit,
round((1 - VAR_SAMP(revenue_per_cab + profit_per_contract*contracts) /
VAR_SAMP(revenue_per_cab))*100,2) as variance_reduction
from friday_hedge
cross join contract_sizes
GROUP BY contracts
ORDER BY contracts;
-- Ten contracts reduced variance by 3.10% and lost $35.40 across 19 Fridays before fees

-- Buy YES contracts only in June, July and August and keep all eligible Fridays in the comparison
With friday_hedge as (
Select r.date,
t.fare/t.cabs as revenue_per_cab,
Case
When month(r.date) in (6,7,8) Then k.yes_price
Else 0
End as contract_cost,
Case
When month(r.date) not in (6,7,8) Then 0
When k.result = 'yes' Then 1 - k.yes_price
When k.result = 'no' Then 0 - k.yes_price
End as profit_per_contract
from rain r join taxi t
on r.date = t.date
join kalshi k
on r.date = k.date
Where dayname(r.date) = 'Friday'
and r.date between "2026-01-01" and "2026-11-30"
and k.yes_price is not null
and t.cabs > 0
),
contract_sizes as (
Select 0 as contracts
Union all Select 1
Union all Select 5
Union all Select 10
Union all Select 15
Union all Select 20
Union all Select 25
Union all Select 30
Union all Select 40
Union all Select 50
)
Select contracts,
count(*) as number_of_fridays,
sum(Case When month(date) in (6,7,8) and contracts > 0 Then 1 Else 0 End) as hedged_fridays,
round(avg(contract_cost*contracts),2) as avg_contract_cost,
round(avg(revenue_per_cab + profit_per_contract*contracts),2) as avg_hedged_revenue,
round(STDDEV_SAMP(revenue_per_cab + profit_per_contract*contracts),2) as hedged_sd,
round(min(revenue_per_cab + profit_per_contract*contracts),2) as min_hedged_revenue,
round(max(revenue_per_cab + profit_per_contract*contracts),2) as max_hedged_revenue,
round(sum(profit_per_contract*contracts),2) as total_hedge_profit,
round((1 - VAR_SAMP(revenue_per_cab + profit_per_contract*contracts) /
VAR_SAMP(revenue_per_cab))*100,2) as variance_reduction
from friday_hedge
cross join contract_sizes
GROUP BY contracts
ORDER BY contracts;