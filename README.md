# UAE Cars Data Warehousing Project

A comprehensive data warehousing and machine learning project for analyzing and predicting car prices across the UAE automotive market.

## 📊 Project Overview

This project implements a complete data pipeline for collecting, storing, analyzing, and predicting car prices from the UAE market. It combines web scraping, data warehousing with PostgreSQL, and machine learning using TensorFlow/Keras to build a sophisticated car price prediction system.

## 🏗️ Architecture

### Data Collection Layer
- **Web Scraping**: Automated scraping of car listings from Dubicars.com across multiple UAE emirates
- **Coverage**: Dubai, Abu Dhabi, Sharjah, Ajman, Al Ain, Fujairah, Ras Al-Khaimah, Umm Al-Quwain
- **Data Points**: Manufacturer, model, year, price, mileage, fuel type, transmission, body type, seats, cylinders, location, images

### Data Storage Layer
- **Database**: PostgreSQL with star schema architecture
- **Dimension Tables**: Manufacturer, Model, Location, Fuel Type, Transmission, Body Type
- **Fact Table**: Car listings with all measurable attributes
- **Optimization**: Indexed columns for efficient querying

### Analytics & ML Layer
- **Preprocessing**: Data cleaning, feature engineering, outlier removal
- **Model**: Deep neural network with TensorFlow/Keras
- **Performance**: R² score of ~0.86 on test data
- **Features**: 143K parameters with dropout regularization

## 📁 Project Structure

```
├── pythonScrape_script/          # Web scraping scripts
│   ├── scrape_Dubai.py
│   ├── scrape_AbuDhabi.py
│   ├── scrape_Sharjah.py
│   ├── scrape_Ajman.py
│   ├── scrape_AlAin.py
│   └── scrape_AlAin_page1.py
├── sql_queries/                  # Database schema and queries
│   ├── dwh_final.sql            # Main DWH schema
│   ├── Queries.sql              # Analytical queries
│   └── Queries2.sql             # Additional queries
├── ML/                          # Machine learning components
│   ├── cars_uae_dwh.ipynb       # Main ML notebook
│   └── models/                  # Saved models
├── scraped_data/                # Raw scraped datasets
│   ├── cars_dubai.csv
│   ├── cars_dubai2.csv
│   ├── cars_AbuDhabi.csv
│   ├── cars_Sharjah.csv
│   └── ... (other emirates)
├── load_to_db.py               # ETL pipeline
└── Report.pdf                  # Project documentation
```

## 🚀 Getting Started

### Prerequisites
- Python 3.8+
- PostgreSQL 12+
- Required Python packages (see requirements.txt)

### Installation

1. **Clone the repository**
```bash
git clone <repository-url>
cd Adwaith_K_Manoj_DataWarehousing_Project
```

2. **Install dependencies**
```bash
pip install -r requirements.txt
```

3. **Set up PostgreSQL database**
```sql
CREATE DATABASE cars_uae;
CREATE USER postgres WITH PASSWORD 'adwaith';
```

4. **Execute database schema**
```bash
psql -d cars_uae -f sql_queries/dwh_final.sql
```

### Data Pipeline Execution

1. **Scrape Data**
```bash
cd pythonScrape_script
python scrape_Dubai.py  # Repeat for other emirates
```

2. **Load to Database**
```bash
python load_to_db.py
```

3. **Run ML Analysis**
```bash
jupyter notebook ML/cars_uae_dwh.ipynb
```

## 📊 Database Schema

### Dimension Tables
- **dim_manufacturer**: Car manufacturers (Toyota, Honda, etc.)
- **model**: Car models linked to manufacturers
- **location**: UAE emirates and cities
- **fuel_type**: Petrol, Diesel, Hybrid, Electric
- **transmission**: Manual, Automatic
- **body_type**: Sedan, SUV, Coupe, etc.

### Fact Table
- **car_listings**: Central fact table with all car attributes and foreign keys to dimensions

## 🤖 Machine Learning Model

### Features
- **Numerical**: Mileage, seats, cylinders, age
- **Categorical**: Manufacturer, model, fuel type, transmission, body type, location

### Architecture
- **Input Layer**: 128 neurons with ReLU activation
- **Hidden Layers**: 64 and 32 neurons with dropout regularization
- **Output Layer**: Single neuron for price prediction
- **Optimizer**: Adam with learning rate 0.001
- **Loss**: Mean Squared Error

### Performance Metrics
- **R² Score**: 0.86 (86% variance explained)
- **MAE**: ~29,351 AED
- **MSE**: ~2.4B AED²

## 📈 Sample Usage

### Price Prediction
```python
import pandas as pd
import joblib
from tensorflow import keras

# Load model and preprocessor
model = keras.models.load_model('ML/models/car_price_predictor.h5')
preprocessor = joblib.load('ML/models/preprocessor.pkl')

# Predict price for new car
new_car = pd.DataFrame({
    'manufacturer': ['Hyundai'],
    'model': ['Sonata'],
    'fuel_type': ['Petrol'],
    'transmission': ['Automatic'],
    'body_type': ['Sedan'],
    'cylinder': [4],
    'mileage': [48769],
    'seats': [5],
    'location': ['Dubai'],
    'age': [5]
})

predicted_price = model.predict(preprocessor.transform(new_car))[0][0]
print(f"Predicted price: AED {predicted_price:,.2f}")
```

### Database Queries
```sql
-- Get all cars in Dubai with price > 0
SELECT 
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
WHERE l.name = 'Dubai' AND cl.price > 0
ORDER BY cl.price DESC;
```

## 🔧 Technical Specifications

### Web Scraping
- **Library**: BeautifulSoup4, Requests
- **Rate Limiting**: 5-10 second delays between requests
- **Error Handling**: Robust exception handling with retries
- **Data Format**: JSON extraction from HTML attributes

### ETL Pipeline
- **Framework**: Pandas, Psycopg2
- **Data Cleaning**: String trimming, type conversion, null handling
- **Bulk Operations**: Efficient batch inserts with execute_values
- **Transaction Management**: ACID compliance

### Machine Learning
- **Framework**: TensorFlow 2.x, Keras
- **Preprocessing**: StandardScaler, OneHotEncoder
- **Validation**: 80/20 train-test split with early stopping
- **Deployment**: H5 model format with joblib preprocessor

## 📊 Data Insights

### Market Coverage
- **Total Records**: ~1.5M car listings
- **Emirates**: 8 major UAE locations
- **Time Period**: Recent market data
- **Price Range**: Various segments from economy to luxury

### Popular Manufacturers
- Toyota, Honda, Hyundai, Nissan, Mercedes-Benz
- Wide range of models across all segments

## 🚀 Future Enhancements

1. **Real-time Data Pipeline**: Automated daily scraping and updates
2. **Advanced Features**: Market trend analysis, depreciation modeling
3. **API Development**: RESTful API for price predictions
4. **Dashboard**: Interactive visualization dashboard
5. **Model Optimization**: Ensemble methods, hyperparameter tuning
6. **Geospatial Analysis**: Location-based price variations

## 📝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is for educational and research purposes. Please ensure compliance with website terms of service when scraping data.

## 👥 Authors

- **Adwaith K Manoj** - Project Lead

## 📞 Contact

For questions or collaborations, please refer to the project documentation or create an issue in the repository.

---

**Note**: This project demonstrates a complete end-to-end data warehousing solution with practical machine learning applications in the automotive domain.
