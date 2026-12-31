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

-- Loading in data from CSV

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
select sum(trips) as total_trips, round(sum(fare),2) as total_fare, avg(trips) as avg_daily_taxi_rides, round(avg(fare),2) as avg_daily_total_fare, Round(sum(fare)/sum(trips), 2) as avg_ride_fare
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
End as rain_categorization, count(r.date) as number_of_days, sum(t.fare) as total_fare, round(avg(t.fare),2) as avg_daily_revenue, round(STDDEV_SAMP(t.fare),2) as sd_daily_revenue, max(t.fare) as max_fare, min(t.fare) as min_fare, round(avg(t.trips),0) as avg_daily_taxi_rides, round(avg(t.cabs),0) as avg_daily_taxi_cabs, round(sum(t.fare)/sum(t.cabs),2) as avg_fare_per_cab, round(sum(t.fare)/sum(t.trips),2) as avg_fare_per_trip
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2024-12-31"
GROUP BY rain_categorization;


-- Figuring how month impacts totals 
select monthname(r.date) as month, count(r.date) as number_of_days, sum(t.fare) as total_fare, round(avg(t.fare),2) as avg_daily_revenue, round(STDDEV_SAMP(t.fare),2) as sd_daily_revenue, max(t.fare) as max_fare, min(t.fare) as min_fare, round(avg(t.trips),0) as avg_daily_taxi_rides, round(avg(t.cabs),0) as avg_daily_taxi_cabs, round(sum(t.fare)/sum(t.cabs),2) as avg_fare_per_cab, round(sum(t.fare)/sum(t.trips),2) as avg_fare_per_trip
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2024-12-31"
GROUP BY month;

-- Figuring how month and rain together impacts revenue per cab over 2 years

Select Case
When precipitation = 0.00 Then 'Dry day'
When precipitation > 0.00 Then 'Rainy day' 
End as rain_categorization, monthname(r.date) as month, count(r.date) as number_of_days, sum(t.fare) as total_fare, round(avg(t.fare),2) as avg_daily_revenue, ROUND(STDDEV_SAMP(t.fare / t.cabs), 2) AS sd_revenue_per_cab, max(t.fare) as max_fare, min(t.fare) as min_fare, round(avg(t.trips),0) as avg_daily_taxi_rides, round(avg(t.cabs),0) as avg_daily_taxi_cabs, round(sum(t.fare)/sum(t.cabs),2) as avg_fare_per_cab, round(sum(t.fare)/sum(t.trips),2) as avg_fare_per_trip
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2025-12-31"
GROUP BY month, rain_categorization;


-- Looking at how type of day and rain impacts revenue per cab over 2 years
Select Case
When precipitation = 0.00 Then 'Dry day'
When precipitation > 0.00 Then 'Rainy day' 
End as rain_categorization, dayname(r.date) as day, count(r.date) as number_of_days, sum(t.fare) as total_fare, round(avg(t.fare),2) as avg_daily_revenue, round(STDDEV_SAMP(t.fare / t.cabs),2) as sd_avg_cab_revenue, max(t.fare) as max_fare, min(t.fare) as min_fare, round(avg(t.trips),0) as avg_daily_taxi_rides, round(avg(t.cabs),0) as avg_daily_taxi_cabs, round(sum(t.fare)/sum(t.cabs),2) as revenue_per_cab_day, round(sum(t.fare)/sum(t.trips),2) as avg_fare_per_trip
from rain r join taxi t
on r.date = t.date
Where r.date between "2024-01-01" and "2025-12-31"
GROUP BY day, rain_categorization;
-- Looks like on wet Fridays there is the biggest drop in revenue

