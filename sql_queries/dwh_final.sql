-- Dimension Tables

CREATE TABLE manufacturer (
    manufacturer_id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE model (
    model_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    manufacturer_id INT REFERENCES manufacturer(manufacturer_id)
);

CREATE TABLE location (
    location_id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE fuel_type (
    fuel_type_id SERIAL PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE transmission (
    transmission_id SERIAL PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE body_type (
    body_type_id SERIAL PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL
);

-- Fact Table

CREATE TABLE car_listings (
    car_id SERIAL PRIMARY KEY,
    model_id INT REFERENCES model(model_id),
    year INT,
    fuel_type_id INT REFERENCES fuel_type(fuel_type_id),
    transmission_id INT REFERENCES transmission(transmission_id),
    body_type_id INT REFERENCES body_type(body_type_id),
    cylinder INT,
    mileage NUMERIC,
    seats INT,
    price NUMERIC,
    location_id INT REFERENCES location(location_id),
    image_url TEXT
);

-- (B-tree by default)
CREATE INDEX idx_car_listings_model_id ON car_listings(model_id);
CREATE INDEX idx_car_listings_year ON car_listings(year);
CREATE INDEX idx_car_listings_fuel_type_id ON car_listings(fuel_type_id);
CREATE INDEX idx_car_listings_transmission_id ON car_listings(transmission_id);
CREATE INDEX idx_car_listings_body_type_id ON car_listings(body_type_id);
CREATE INDEX idx_car_listings_location_id ON car_listings(location_id);
CREATE INDEX idx_car_listings_price ON car_listings(price);


SELECT
    cl.car_id,
    mfr.name AS manufacturer,
    mdl.name AS model,
    cl.year,
    ft.name AS fuel_type,
    tr.name AS transmission,
    bt.name AS body_type,
    cl.cylinder,
    cl.mileage,
    cl.seats,
    cl.price,
    loc.name AS location,
    cl.image_url
FROM
    car_listings cl
    JOIN model mdl ON cl.model_id = mdl.model_id
    JOIN dim_manufacturer mfr ON mdl.manufacturer_id = mfr.manufacturer_id
    JOIN fuel_type ft ON cl.fuel_type_id = ft.fuel_type_id
    JOIN transmission tr ON cl.transmission_id = tr.transmission_id
    JOIN body_type bt ON cl.body_type_id = bt.body_type_id
    JOIN location loc ON cl.location_id = loc.location_id
ORDER BY
    cl.car_id;

ALTER TABLE manufacturer RENAME TO dim_manufacturer;

SELECT 
    cl.car_id,
    dm.name AS manufacturer,
    m.name AS model,
    cl.year,
    f.name AS fuel_type,
    t.name AS transmission,
    b.name AS body_type,
    cl.cylinder,
    cl.mileage,
    cl.seats,
    cl.price,
    l.name AS location,
    cl.image_url
FROM car_listings cl
JOIN model m ON cl.model_id = m.model_id
JOIN dim_manufacturer dm ON m.manufacturer_id = dm.manufacturer_id
JOIN location l ON cl.location_id = l.location_id
JOIN fuel_type f ON cl.fuel_type_id = f.fuel_type_id
JOIN transmission t ON cl.transmission_id = t.transmission_id
JOIN body_type b ON cl.body_type_id = b.body_type_id
ORDER BY cl.car_id;

SELECT 
    cl.car_id,
    m.name AS manufacturer_name,
    mo.name AS model_name,
    cl.year,
    cl.price,
    cl.mileage,
    ft.name AS fuel_type,
    bt.name AS body_type,
    t.name AS transmission
FROM car_listings cl
JOIN model mo ON cl.model_id = mo.model_id
JOIN dim_manufacturer m ON mo.manufacturer_id = m.manufacturer_id
JOIN location l ON cl.location_id = l.location_id
JOIN fuel_type ft ON cl.fuel_type_id = ft.fuel_type_id
JOIN body_type bt ON cl.body_type_id = bt.body_type_id
JOIN transmission t ON cl.transmission_id = t.transmission_id
WHERE 
    l.name = 'Dubai'
    AND cl.price > 0
ORDER BY cl.car_id;

