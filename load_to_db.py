import pandas as pd
import psycopg2
from psycopg2.extras import execute_values

# Database connection
conn = psycopg2.connect(
    dbname='cars_uae', user='postgres', password='adwaith', host='localhost', port='5432'
)
cur = conn.cursor()

# Read CSV
df = pd.read_csv('test_dubai2.csv')

# Clean data
df = df.applymap(lambda x: x.strip() if isinstance(x, str) else x)
df['year'] = pd.to_numeric(df['year'], errors='coerce').astype('Int64')
df['cylinder'] = pd.to_numeric(df['cylinder'], errors='coerce').astype('Int64')
df['mileage'] = pd.to_numeric(df['mileage'], errors='coerce')
df['seats'] = pd.to_numeric(df['seats'], errors='coerce').astype('Int64')
df['price'] = pd.to_numeric(df['price'], errors='coerce')

# Remove rows with missing essential data
df = df.dropna(subset=['manufacturer', 'model', 'year', 'location', 'price'])

# Helper: Insert unique values and get IDs
def get_or_create(table, column, value):
    cur.execute(f"SELECT {table}_id FROM {table} WHERE name = %s", (value,))
    res = cur.fetchone()
    if res:
        return res[0]
    cur.execute(f"INSERT INTO {table} (name) VALUES (%s) RETURNING {table}_id", (value,))
    conn.commit()
    return cur.fetchone()[0]

# Populate dimension tables
manufacturer_ids = {}
model_ids = {}
location_ids = {}
fuel_type_ids = {}
transmission_ids = {}
body_type_ids = {}

for _, row in df.iterrows():
    # Manufacturer
    man = row['manufacturer']
    if man not in manufacturer_ids:
        manufacturer_ids[man] = get_or_create('manufacturer', 'name', man)
    # Model
    mod = row['model']
    key = (mod, man)
    if key not in model_ids:
        cur.execute(
            "SELECT model_id FROM model WHERE name = %s AND manufacturer_id = %s",
            (mod, manufacturer_ids[man])
        )
        res = cur.fetchone()
        if res:
            model_ids[key] = res[0]
        else:
            cur.execute(
                "INSERT INTO model (name, manufacturer_id) VALUES (%s, %s) RETURNING model_id",
                (mod, manufacturer_ids[man])
            )
            conn.commit()
            model_ids[key] = cur.fetchone()[0]
    # Location
    loc = row['location']
    if loc not in location_ids:
        location_ids[loc] = get_or_create('location', 'name', loc)
    # Fuel Type
    fuel = row['fuel']
    if fuel not in fuel_type_ids:
        fuel_type_ids[fuel] = get_or_create('fuel_type', 'name', fuel)
    # Transmission
    trans = row['transmission']
    if trans not in transmission_ids:
        transmission_ids[trans] = get_or_create('transmission', 'name', trans)
    # Body Type
    body = row['body']
    if body not in body_type_ids:
        body_type_ids[body] = get_or_create('body_type', 'name', body)

# Prepare fact table data
fact_rows = []
for _, row in df.iterrows():
    man = row['manufacturer']
    mod = row['model']
    loc = row['location']
    fuel = row['fuel']
    trans = row['transmission']
    body = row['body']
    fact_rows.append((
        model_ids[(mod, man)],
        row['year'],
        fuel_type_ids[fuel],
        transmission_ids[trans],
        body_type_ids[body],
        row['cylinder'] if pd.notnull(row['cylinder']) else None,
        row['mileage'] if pd.notnull(row['mileage']) else None,
        row['seats'] if pd.notnull(row['seats']) else None,
        row['price'],
        location_ids[loc],
        row['image']
    ))

# Bulk insert into fact table
execute_values(cur, """
    INSERT INTO car_listings (
        model_id, year, fuel_type_id, transmission_id, body_type_id,
        cylinder, mileage, seats, price, location_id, image_url
    ) VALUES %s
""", fact_rows)
conn.commit()

cur.close()
conn.close()
