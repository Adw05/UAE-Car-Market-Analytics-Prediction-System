/*Pricing Anomalies for Used Cars in Dubai*/
WITH model_price_stats AS (
    SELECT 
        mo.model_id,
        m.name AS manufacturer_name,
        mo.name AS model_name,
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY cl.price) AS q1_price,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY cl.price) AS q3_price,
        AVG(cl.price) AS avg_price,
        COUNT(cl.car_id) AS listing_count
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN location l ON cl.location_id = l.location_id
    WHERE 
        l.name = 'Dubai'
        AND cl.mileage > 0
        AND cl.price > 0
        AND cl.year >= 2015
    GROUP BY mo.model_id, m.name, mo.name
    HAVING COUNT(cl.car_id) >= 3
),
anomaly_detection AS (
    SELECT 
        cl.car_id,
        m.name AS manufacturer_name,
        mo.name AS model_name,
        cl.year,
        cl.price,
        cl.mileage,
        s.q1_price,
        s.q3_price,
        s.avg_price,
        (s.q3_price - s.q1_price) * 1.5 AS iqr_range,
        CASE 
            WHEN cl.price < (s.q1_price - 1.5 * (s.q3_price - s.q1_price)) THEN 'Underpriced'
            WHEN cl.price > (s.q3_price + 1.5 * (s.q3_price - s.q1_price)) THEN 'Overpriced'
            ELSE 'Normal'
        END AS price_status
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN location l ON cl.location_id = l.location_id
    JOIN model_price_stats s ON mo.model_id = s.model_id
    WHERE 
        l.name = 'Dubai'
        AND cl.mileage > 0
        AND cl.price > 0
        AND cl.year >= 2015
)
SELECT 
    car_id,
    manufacturer_name,
    model_name,
    year,
    price,
    mileage,
    ROUND(q1_price::NUMERIC, 2) AS q1_price,
    ROUND(q3_price::NUMERIC, 2) AS q3_price,
    ROUND(avg_price::NUMERIC, 2) AS avg_price,
    price_status
FROM anomaly_detection
WHERE price_status IN ('Underpriced','Overpriced')
ORDER BY price_status, manufacturer_name, model_name, price DESC
LIMIT 20;

/*Luxury Car Resale Value Trends by Mileage Brackets and Year*/
WITH luxury_cars AS (
    SELECT 
        m.name AS manufacturer_name,
        mo.name AS model_name,
        cl.year,
        CASE 
            WHEN cl.mileage BETWEEN 0 AND 20000 THEN '0-20K km'
            WHEN cl.mileage BETWEEN 20001 AND 50000 THEN '20K-50K km'
            WHEN cl.mileage BETWEEN 50001 AND 100000 THEN '50K-100K km'
            ELSE '100K+ km'
        END AS mileage_bracket,
        AVG(cl.price) AS avg_price,
        COUNT(cl.car_id) AS listing_count,
        AVG(cl.mileage) AS avg_mileage,
        (2025 - cl.year) AS car_age
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN location l ON cl.location_id = l.location_id
    WHERE 
        l.name = 'Dubai'
        AND cl.price > 200000
        AND cl.price > 0
        AND cl.year >= 2015
    GROUP BY m.name, mo.name, cl.year, mileage_bracket
    HAVING COUNT(cl.car_id) >= 3
),
price_differences AS (
    SELECT 
        manufacturer_name,
        model_name,
        year,
        mileage_bracket,
        avg_price,
        listing_count,
        avg_mileage,
        car_age,
        (avg_price - LAG(avg_price) OVER (PARTITION BY manufacturer_name, model_name, mileage_bracket ORDER BY year)) / LAG(avg_price) OVER (PARTITION BY manufacturer_name, model_name, mileage_bracket ORDER BY year) * 100 AS annual_depreciation
    FROM luxury_cars
),
depreciation_trend AS (
    SELECT 
        manufacturer_name,
        model_name,
        year,
        mileage_bracket,
        avg_price,
        listing_count,
        avg_mileage,
        car_age,
        ROUND(AVG(annual_depreciation) FILTER (WHERE annual_depreciation IS NOT NULL)::NUMERIC, 2) AS avg_annual_depreciation_percentage
    FROM price_differences
    GROUP BY manufacturer_name, model_name, year, mileage_bracket, avg_price, listing_count, avg_mileage, car_age
)
SELECT 
    manufacturer_name,
    model_name,
    year,
    mileage_bracket,
    ROUND(avg_price::NUMERIC, 2) AS avg_price,
    listing_count,
    ROUND(avg_mileage::NUMERIC, 2) AS avg_mileage,
    car_age,
    avg_annual_depreciation_percentage,
    ROUND(avg_price * (1 - COALESCE(avg_annual_depreciation_percentage, 0) / 100)::NUMERIC, 2) AS predicted_next_year_price
FROM depreciation_trend
WHERE avg_annual_depreciation_percentage IS NOT NULL
ORDER BY manufacturer_name, model_name, year, mileage_bracket;
