import random
import requests
from bs4 import BeautifulSoup
import json
import time
import pandas as pd
base_url = "https://www.dubicars.com/search?c=new-and-used&cr=AED&did=&emif=&emit=&eo%5B0%5D=can-be-exported&eo%5B1%5D=not-for-export&gen=&k=&kf=&kt=&l=1&ma=&mo=0&moc=&o=&pf=&pt=&set=bu&trg=&ul=AE&yf=&yt=&"
pages = 10  
cars_data = []

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
    'Accept-Language': 'en-US,en;q=0.9',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
    'Connection': 'keep-alive'
}

for i in range(2, pages + 1):
    print(f"Scraping page {i}")


    url = f"{base_url}page={i}"
    try:
        
        response = requests.get(url, headers=headers, timeout=10)  # , proxies=proxies)
        response.raise_for_status()  
        content = response.content
        parsed_content = BeautifulSoup(content, 'html.parser')

        
        car_listings = parsed_content.find_all("li", {"class": "serp-list-item"})

        for car in car_listings:
    
           
            mixpanel_details = car.get("data-mixpanel-detail", "{}")
            try:
                
                mixpanel_details = mixpanel_details.replace("'", '"')
                mixpanel_data = json.loads(mixpanel_details)
                car_manufacturer = mixpanel_data.get("item_make", "N/A")
                car_model = mixpanel_data.get("item_model", "N/A")
                car_year = mixpanel_data.get("item_year", "N/A")
                car_fuel = mixpanel_data.get("item_fuel_type", "N/A")
                car_transmission = mixpanel_data.get("item_gearbox", "N/A")
                car_body = mixpanel_data.get("item_body_type", "N/A")
                car_cylinder = mixpanel_data.get("item_cylinder", "N/A")
                car_mileage = mixpanel_data.get("item_mileage", "N/A")
                car_seats = mixpanel_data.get("item_seats", "N/A")
                car_location= mixpanel_data.get("item_location", "N/A")
                car_price = mixpanel_data.get("item_local_price", "N/A")
                #car_seller = mixpanel_data.get("seller_name", "N/A")
                car_image = mixpanel_data.get("image_url", "N/A")
            except (json.JSONDecodeError, AttributeError):
                car_image = "N/A"

            cars_data.append({
                    "manufacturer": car_manufacturer,
                    "model": car_model,
                    "year": car_year,
                    "fuel": car_fuel,
                    "transmission": car_transmission,
                    "body": car_body,
                    "cylinder": car_cylinder,
                    "mileage": car_mileage,
                    "seats": car_seats,
                    "price": car_price,
                    "location":car_location,
                    "image": car_image,
                })
        print(f"   ---> {len(cars_data)} total cars scraped")
    except requests.exceptions.RequestException as e:
        print(f"Error on page {i}: {e}")
        time.sleep(30)  # Wait longer before retrying
        continue

    #Random delay between 5 and 10 seconds to avoid detection

    delay = random.uniform(5, 10)
    print(f"Waiting {delay:.2f} seconds before next request...")
    time.sleep(delay)


    

# Save data to CSV
df = pd.DataFrame(cars_data)
df.to_csv('test_AbuDhabi.csv', index=False)
print("Data saved to 'test_AbuDhabi.csv'")

#Print the scraped data
for car in cars_data:
    print(f"Car: {car['manufacturer']}, Model: {car['model']}, Price: {car['price']}, Image: {car['image']}")