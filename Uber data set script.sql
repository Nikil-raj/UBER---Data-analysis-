-- creation of databases 
create database uber_analytics ;
use  uber_analytics;
-- creation of dimesnion tables 
create table dim_city (city_id int auto_increment primary key ,city varchar(50), region varchar(20) , city_tier varchar(10));
INSERT INTO dim_city (city, region, city_tier) VALUES
('Bengaluru','South','Tier 1'),
('Chennai','South','Tier 1'),
('Hyderabad','South','Tier 1'),
('Mumbai','West','Tier 1'),
('Pune','West','Tier 2'),
('Delhi','North','Tier 1'),
('Noida','North','Tier 2'),
('Kolkata','East','Tier 1');

-- creation of fact table 

create table uber_rides (ride_id int auto_increment primary key , ride_date_time datetime ,city_id int ,ride_type varchar (50),distance_km decimal(5,2), duration_min int ,
revenue decimal (8,2),cancelled boolean ,driver_rating decimal (2,1), foreign key (city_id) references dim_city(city_id));

INSERT INTO uber_rides (
    ride_date_time,
    city_id,
    ride_type,
    distance_km,
    duration_min,
    revenue,
    cancelled,
    driver_rating
)
SELECT
    TIMESTAMP(
        DATE_ADD('2024-01-01',
        INTERVAL FLOOR(RAND()*730) DAY),
        MAKETIME(
            FLOOR(6 + RAND()*16),
            FLOOR(RAND()*60),
            0
        )
    ),
    FLOOR(1 + RAND()*8),
    ELT(FLOOR(1 + RAND()*3),'Uber Go','Uber Premier','Uber Auto'),
    ROUND(2 + RAND()*25,2),
    FLOOR(10 + RAND()*60),
    0,
    IF(RAND() < 0.06, TRUE, FALSE),
    NULL
FROM
    information_schema.tables
LIMIT 40000;
select * from uber_rides;

-- inserted values into revenue 
UPDATE uber_rides
SET revenue =
CASE
    WHEN ride_type = 'Uber Go' THEN distance_km * (12 + RAND()*3)
    WHEN ride_type = 'Uber Premier' THEN distance_km * (18 + RAND()*4)
    WHEN ride_type = 'Uber Auto' THEN distance_km * (8 + RAND()*2)
END;

-- inserted values into driver rating
UPDATE uber_rides
SET driver_rating =
CASE
    WHEN cancelled = TRUE THEN NULL
    WHEN distance_km > 20 THEN ROUND(3.8 + RAND()*0.8,1)
    ELSE ROUND(4.2 + RAND()*0.7,1)
END;

select * from uber_rides;

SELECT COUNT(*) FROM uber_rides;
SELECT canceled, COUNT(*) FROM uber_rides GROUP BY canceled;
SELECT ride_type, AVG(revenue) FROM uber_rides GROUP BY ride_type;
	

select distinct ride_date_time from uber_rides  order by ride_date_time asc;

CREATE TABLE numbers (n INT);
INSERT INTO numbers (n)
SELECT a.N + b.N * 10 + c.N * 100 + d.N * 1000 + 1
FROM
(SELECT 0 N UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 
 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) a,
(SELECT 0 N UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 
 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b,
(SELECT 0 N UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 
 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c,
(SELECT 0 N UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3) d;
truncate table uber_rides;
desc uber_rides;
INSERT INTO uber_rides (
    ride_date_time,
    city_id,
    ride_type,
    distance_km,
    duration_min,
    revenue,
    cancelled,
    driver_rating
)
SELECT
    TIMESTAMP(
        DATE_ADD('2024-01-01', INTERVAL FLOOR(RAND()*730) DAY),
        MAKETIME(FLOOR(6 + RAND()*16), FLOOR(RAND()*60), 0)
    ),
    FLOOR(1 + RAND()*8),
    ELT(FLOOR(1 + RAND()*3),'Uber Go','Uber Premier','Uber Auto'),
    ROUND(2 + RAND()*25,2),
    FLOOR(10 + RAND()*60),
    0,
    IF(RAND() < 0.06, TRUE, FALSE),
    NULL
FROM numbers;

-- inserted values into revenue
UPDATE uber_rides
SET revenue =
CASE
    WHEN ride_type = 'Uber Go' THEN distance_km * (12 + RAND()*3)
    WHEN ride_type = 'Uber Premier' THEN distance_km * (18 + RAND()*4)
    WHEN ride_type = 'Uber Auto' THEN distance_km * (8 + RAND()*2)
END;
-- inserted values into uber rating
UPDATE uber_rides
SET driver_rating =
CASE
    WHEN cancelled = TRUE THEN NULL
    WHEN distance_km > 20 THEN ROUND(3.8 + RAND()*0.8,1)
    ELSE ROUND(4.2 + RAND()*0.7,1)
END;

select * from uber_rides;
select count(cancelled) from uber_rides where cancelled = 0 ;

-- creating view 
CREATE VIEW vw_daily_rides AS
SELECT
    DATE(ride_date_time) AS ride_date,
    COUNT(*) AS total_rides,
    SUM(revenue) AS total_revenue,
    ROUND(AVG(distance_km),2) AS avg_distance,
    ROUND(AVG(driver_rating),2) AS avg_rating
FROM uber_rides
WHERE cancelled = FALSE
GROUP BY DATE(ride_date_time);

select * from  vw_daily_rides;

CREATE VIEW vw_hourly_demand AS
SELECT
    HOUR(ride_date_time) AS hour_of_day,
    COUNT(*) AS total_rides,
    ROUND(AVG(revenue),2) AS avg_revenue
FROM uber_rides
WHERE cancelled = FALSE
GROUP BY HOUR(ride_date_time)
ORDER BY total_rides DESC;


CREATE VIEW vw_city_performance AS
SELECT
    c.city,
    c.region,
    c.city_tier,
    COUNT(r.ride_id) AS total_rides,
    ROUND(SUM(r.revenue),2) AS total_revenue,
    ROUND(AVG(r.driver_rating),2) AS avg_rating
FROM uber_rides r
JOIN dim_city c ON r.city_id = c.city_id
WHERE r.cancelled = FALSE
GROUP BY c.city, c.region, c.city_tier;

select * from vw_city_performance;


CREATE VIEW vw_ride_type_analysis AS
SELECT
    ride_type,
    COUNT(*) AS total_rides,
    ROUND(SUM(revenue),2) AS total_revenue,
    ROUND(AVG(revenue),2) AS avg_revenue_per_ride,
    ROUND(AVG(driver_rating),2) AS avg_rating
FROM uber_rides
WHERE cancelled = FALSE
GROUP BY ride_type;

CREATE VIEW vw_cancellation_impact AS
SELECT
    COUNT(*) AS cancelled_rides,
    ROUND(SUM(distance_km * 15),2) AS estimated_lost_revenue
FROM uber_rides
WHERE cancelled = TRUE;

SELECT * FROM vw_city_performance ORDER BY total_revenue DESC;



CREATE OR REPLACE VIEW vw_daily_rides AS
SELECT
    DATE(ride_date_time) AS ride_date,
    ride_type,
    COUNT(*) AS total_rides,
    SUM(revenue) AS total_revenue,
    AVG(driver_rating) AS avg_rating
FROM uber_rides
WHERE cancelled = FALSE
GROUP BY DATE(ride_date_time), ride_type;	

use uber_analytics ;
UPDATE uber_rides
SET ride_date_time =
CASE
    WHEN RAND() < 0.45 THEN
        TIMESTAMP(
            DATE(ride_date_time),
            MAKETIME(
                ELT(FLOOR(1 + RAND()*5), 8, 9, 18, 19, 20),
                FLOOR(RAND()*60),
                0
            )
        )
    ELSE ride_date_time
END;	









