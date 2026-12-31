-- Creating database
CREATE DATABASE IF NOT EXISTS taxi_hedge;
USE taxi_hedge;

-- Creating tables to load data into 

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




-- Loading in data from CSV's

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

-- Finding outliers for amount of precipitation and fare in 2024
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

-- Finding taxi averages in 2024
select sum(trips) as total_trips, 
round(sum(fare),2) as total_fare, 
avg(trips) as avg_daily_taxi_rides, 
round(avg(fare),2) as avg_daily_total_fare, 
Round(sum(fare)/sum(trips), 2) as avg_ride_fare
From taxi
Where date between "2024-01-01" and "2024-12-31";


-- Finding rain averages in 2024 
select avg(precipitation) as avg_precipitation
from rain
Where date between "2024-01-01" and "2024-12-31";

-- Joining tables and creating a case for rain to find average fare on rainy dayes
Select Case
When precipitation = 0.00 Then 'Sunny day'
Else 'Rainy day'
End as rain_categorization, round(avg(t.fare),2) as avg_revenue
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2024-12-31"
GROUP BY rain_categorization;

-- Figuring how rain impacts all categories 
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


-- Figuring how month impacts totals 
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

-- Figuring how month and rain together impacts revenue per cab over 2 years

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

-- Identifying months with above average precipitation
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
--July, August, and June are the 3 rainiest months 

-- Looking at how type of day and rain impacts revenue per cab over 2 years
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
-- Looks like on wet Fridays there is the biggest drop in revenue

-- Comparing wet and dry revenue per active cab by weekday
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


-- Investigating precipitation on the worst 10% of revenue days by weekday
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

-- Precipitation occurred on 36.54% of Fridays but 54.55% of the lowest revenue Fridays
-- Friday stands out consistently through different queries of seeing bigges drop in revenue with rain

-- Seeing if the decline in revenue on wet Fridays persists in 2026 to check 2026 Kalshi data for a potential hedge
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
-- seems too

-- Testing different numbers of YES contracts to hedge Friday revenue assuming you buy a friday contract in the beginning of every week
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
--PNL drops with adding in these contracts although there seems to be a drop in variance when purchasing contracts - maybe if only buying during rainy months that'll be different

-- Testing a seasonal hedge by purchasing YES contracts only during the three months with the highest historical precipitation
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