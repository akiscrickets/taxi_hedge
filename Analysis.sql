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

