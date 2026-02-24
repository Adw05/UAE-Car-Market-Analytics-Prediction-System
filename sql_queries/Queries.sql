/*Purpose: Identify the top 5 manufacturers by average car price, including the number of listings, 
total market value, and their market share based on listings in Dubai, for cars newer than 2015 with 
mileage under 100,000 km.*/
WITH manufacturer_stats AS (
    SELECT 
        m.name AS manufacturer_name,
        COUNT(cl.car_id) AS listing_count,
        ROUND(AVG(cl.price), 2) AS avg_price,
        SUM(cl.price) AS total_value,
        ROUND(COUNT(cl.car_id) * 100.0 / SUM(COUNT(cl.car_id)) OVER (), 2) AS market_share_percentage
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN location l ON cl.location_id = l.location_id
    WHERE 
        cl.year > 2015
        AND cl.mileage < 100000
        AND l.name = 'Dubai'
    GROUP BY m.name
)
SELECT 
    manufacturer_name,
    listing_count,
    avg_price,
    total_value,
    market_share_percentage,
    RANK() OVER (ORDER BY avg_price DESC) AS price_rank
FROM manufacturer_stats
WHERE listing_count > 5
ORDER BY avg_price DESC
LIMIT 20;

/*Purpose: Analyze how car prices depreciate over time for specific models, 
comparing the average price of used cars (with mileage > 0) to the price of 
new cars (mileage = 0) for the same model, grouped by year.*/

WITH price_comparison AS (
    SELECT 
        m.name AS manufacturer_name,
        mo.name AS model_name,
        cl.year,
        AVG(CASE WHEN cl.mileage = 0 THEN cl.price END) AS avg_new_price,
        AVG(CASE WHEN cl.mileage > 0 THEN cl.price END) AS avg_used_price,
        COUNT(CASE WHEN cl.mileage = 0 THEN 1 END) AS new_car_count,
        COUNT(CASE WHEN cl.mileage > 0 THEN 1 END) AS used_car_count
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    WHERE cl.year >= 2010
    GROUP BY m.name, mo.name, cl.year
    HAVING 
        COUNT(CASE WHEN cl.mileage = 0 THEN 1 END) > 0
        AND COUNT(CASE WHEN cl.mileage > 0 THEN 1 END) > 0
)
SELECT 
    manufacturer_name,
    model_name,
    year,
    avg_new_price,
    avg_used_price,
    ROUND(((avg_new_price - avg_used_price) / avg_new_price * 100), 2) AS depreciation_percentage,
    new_car_count,
    used_car_count
FROM price_comparison
WHERE avg_new_price IS NOT NULL AND avg_used_price IS NOT NULL
ORDER BY depreciation_percentage desc, manufacturer_name, model_name, year;

/*Purpose: Identify the most popular body types in each location, segmented by fuel type, 
and provide the price distribution (min, max, median) for cars with fewer than 50,000 km.*/

WITH body_type_stats AS (
    SELECT 
        l.name AS location_name,
        ft.name AS fuel_type_name,
        bt.name AS body_type_name,
        COUNT(cl.car_id) AS listing_count,
        MIN(cl.price) AS min_price,
        MAX(cl.price) AS max_price,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY cl.price) AS median_price
    FROM car_listings cl
    JOIN location l ON cl.location_id = l.location_id
    JOIN fuel_type ft ON cl.fuel_type_id = ft.fuel_type_id
    JOIN body_type bt ON cl.body_type_id = bt.body_type_id
    WHERE cl.mileage < 50000
    GROUP BY l.name, ft.name, bt.name
),
ranked_body_types AS (
    SELECT 
        location_name,
        fuel_type_name,
        body_type_name,
        listing_count,
        min_price,
        max_price,
        median_price,
        RANK() OVER (PARTITION BY location_name, fuel_type_name ORDER BY listing_count DESC) AS rank
    FROM body_type_stats
    WHERE min_price > 0 AND max_price > 0 AND median_price > 0
)
SELECT 
    location_name,
    fuel_type_name,
    body_type_name,
    listing_count,
    min_price,
    max_price,
    ROUND(median_price::NUMERIC, 2) AS median_price
FROM ranked_body_types
WHERE rank = 1
ORDER BY location_name, fuel_type_name, listing_count DESC;

/*Purpose: Segment luxury cars (price > 200,000 AED) by cylinder count and transmission type, 
calculating the average mileage, price, and listing count, and identifying the top model 
per segment based on listing count.*/
WITH luxury_cars AS (
    SELECT 
        m.name AS manufacturer_name,
        mo.name AS model_name,
        cl.cylinder,
        t.name AS transmission_name,
        COUNT(cl.car_id) AS listing_count,
        ROUND(AVG(cl.mileage), 2) AS avg_mileage,
        ROUND(AVG(cl.price), 2) AS avg_price
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN transmission t ON cl.transmission_id = t.transmission_id
    WHERE cl.price > 200000
    GROUP BY m.name, mo.name, cl.cylinder, t.name
),
top_models AS (
    SELECT 
        cylinder,
        transmission_name,
        manufacturer_name,
        model_name,
        listing_count,
        avg_mileage,
        avg_price,
        ROW_NUMBER() OVER (PARTITION BY cylinder, transmission_name ORDER BY listing_count DESC) AS model_rank
    FROM luxury_cars
)
SELECT 
    cylinder,
    transmission_name,
    manufacturer_name,
    model_name,
    listing_count,
    avg_mileage,
    avg_price
FROM top_models
WHERE model_rank = 1
ORDER BY cylinder, transmission_name;

/*Depreciation Rates of Electric Cars in Dubai, Ranked by Highest Depreciation*/
WITH electric_car_prices AS (
    SELECT 
        m.name AS manufacturer_name,
        mo.name AS model_name,
        AVG(CASE WHEN cl.mileage = 0 THEN cl.price END) AS avg_new_price,
        AVG(CASE WHEN cl.mileage > 0 THEN cl.price END) AS avg_used_price,
        COUNT(CASE WHEN cl.mileage = 0 THEN 1 END) AS new_car_count,
        COUNT(CASE WHEN cl.mileage > 0 THEN 1 END) AS used_car_count,
        AVG(CASE WHEN cl.mileage > 0 THEN cl.mileage END) AS avg_used_mileage
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN fuel_type ft ON cl.fuel_type_id = ft.fuel_type_id
    JOIN location l ON cl.location_id = l.location_id
    WHERE 
        ft.name = 'Electric'
        AND l.name = 'Dubai'
        AND cl.price > 0
    GROUP BY m.name, mo.name
    HAVING 
        COUNT(CASE WHEN cl.mileage = 0 THEN 1 END) > 0
        AND COUNT(CASE WHEN cl.mileage > 0 THEN 1 END) > 0
),
depreciation_calc AS (
    SELECT 
        manufacturer_name,
        model_name,
        avg_new_price,
        avg_used_price,
        avg_used_mileage,
        new_car_count,
        used_car_count,
        ROUND(((avg_new_price - avg_used_price) / avg_new_price * 100)::NUMERIC, 2) AS depreciation_percentage,
        RANK() OVER (ORDER BY ((avg_new_price - avg_used_price) / avg_new_price * 100) DESC) AS depreciation_rank
    FROM electric_car_prices
    WHERE 
        avg_new_price IS NOT NULL 
        AND avg_used_price IS NOT NULL
)
SELECT 
    depreciation_rank,
    manufacturer_name,
    model_name,
    ROUND(avg_new_price::NUMERIC, 2) AS avg_new_price,
    ROUND(avg_used_price::NUMERIC, 2) AS avg_used_price,
    ROUND(avg_used_mileage::NUMERIC, 2) AS avg_used_mileage,
    new_car_count,
    used_car_count,
    depreciation_percentage
FROM depreciation_calc
ORDER BY depreciation_rank, manufacturer_name, model_name;


/*Query: Depreciation Rates of Lamborghini Models in Dubai, Ranked by Highest Depreciation*/
WITH lamborghini_prices AS (
    SELECT 
        m.name AS manufacturer_name,
        mo.name AS model_name,
        AVG(CASE WHEN cl.mileage = 0 THEN cl.price END) AS avg_new_price,
        AVG(CASE WHEN cl.mileage > 0 THEN cl.price END) AS avg_used_price,
        COUNT(CASE WHEN cl.mileage = 0 THEN 1 END) AS new_car_count,
        COUNT(CASE WHEN cl.mileage > 0 THEN 1 END) AS used_car_count,
        AVG(CASE WHEN cl.mileage > 0 THEN cl.mileage END) AS avg_used_mileage
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN location l ON cl.location_id = l.location_id
    WHERE 
        m.name = 'Lamborghini'
        AND l.name = 'Dubai'
        AND cl.price > 0
    GROUP BY m.name, mo.name
    HAVING 
        COUNT(CASE WHEN cl.mileage = 0 THEN 1 END) > 0
        AND COUNT(CASE WHEN cl.mileage > 0 THEN 1 END) > 0
),
depreciation_calc AS (
    SELECT 
        manufacturer_name,
        model_name,
        avg_new_price,
        avg_used_price,
        avg_used_mileage,
        new_car_count,
        used_car_count,
        ROUND(((avg_new_price - avg_used_price) / avg_new_price * 100)::NUMERIC, 2) AS depreciation_percentage,
        RANK() OVER (ORDER BY ((avg_new_price - avg_used_price) / avg_new_price * 100) DESC) AS depreciation_rank
    FROM lamborghini_prices
    WHERE 
        avg_new_price IS NOT NULL 
        AND avg_used_price IS NOT NULL
)
SELECT 
    depreciation_rank,
    manufacturer_name,
    model_name,
    ROUND(avg_new_price::NUMERIC, 2) AS avg_new_price,
    ROUND(avg_used_price::NUMERIC, 2) AS avg_used_price,
    ROUND(avg_used_mileage::NUMERIC, 2) AS avg_used_mileage,
    new_car_count,
    used_car_count,
    depreciation_percentage
FROM depreciation_calc
ORDER BY depreciation_rank, model_name;

/*New Car Brands in Dubai in 2023 with No Prior History*/
WITH dubai_2023_listings AS (
    SELECT DISTINCT
        m.name AS manufacturer_name
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN location l ON cl.location_id = l.location_id
    WHERE 
        l.name = 'Dubai'
        AND cl.year = 2023
        AND cl.price > 0
),
prior_listings AS (
    SELECT DISTINCT
        m.name AS manufacturer_name
    FROM car_listings cl
    JOIN model mo ON cl.model_id = mo.model_id
    JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
    JOIN location l ON cl.location_id = l.location_id
    WHERE 
        l.name = 'Dubai'
        AND cl.year < 2023
)
SELECT 
    d.manufacturer_name AS new_brand
FROM dubai_2023_listings d
LEFT JOIN prior_listings p ON d.manufacturer_name = p.manufacturer_name
WHERE p.manufacturer_name IS NULL
ORDER BY d.manufacturer_name;