import requests
from bs4 import BeautifulSoup
import json
import pandas as pd

url = "https://www.dubicars.com/search?o=&did=&gen=&trg=&moc=&c=new-and-used&ul=AE&cr=AED&k=&ma=&mo=0&yf=&yt=&set=bu&pf=&pt=&emif=&emit=&kf=&kt=&eo%5B%5D=can-be-exported&eo%5B%5D=not-for-export&l=7"

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
    'Accept-Language': 'en-US,en;q=0.9',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
    'Connection': 'keep-alive'
}

cars_data = []

try:
    response = requests.get(url, headers=headers, timeout=10)
    response.raise_for_status()
    content = response.content
    parsed_content = BeautifulSoup(content, 'html.parser')

    car_listings = parsed_content.find_all("li", {"class": "serp-list-item"})

    for car in car_listings:
        mixpanel_details = car.get("data-mixpanel-detail", "{}")
        try:
            mixpanel_details = mixpanel_details.replace("'", '"')
            mixpanel_data = json.loads(mixpanel_details)
            cars_data.append({
                "manufacturer": mixpanel_data.get("item_make", "N/A"),
                "model": mixpanel_data.get("item_model", "N/A"),
                "year": mixpanel_data.get("item_year", "N/A"),
                "fuel": mixpanel_data.get("item_fuel_type", "N/A"),
                "transmission": mixpanel_data.get("item_gearbox", "N/A"),
                "body": mixpanel_data.get("item_body_type", "N/A"),
                "cylinder": mixpanel_data.get("item_cylinder", "N/A"),
                "mileage": mixpanel_data.get("item_mileage", "N/A"),
                "seats": mixpanel_data.get("item_seats", "N/A"),
                "location": mixpanel_data.get("item_location", "N/A"),
                "price": mixpanel_data.get("item_local_price", "N/A"),
                "image": mixpanel_data.get("image_url", "N/A")
            })
        except (json.JSONDecodeError, AttributeError):
            continue

    print(f"{len(cars_data)} cars scraped from the front page.")

    # Save to CSV
    df = pd.DataFrame(cars_data)
    df.to_csv('test_Umm al-Quwain.csv', index=False)
    print("Data saved to 'test_Umm al-Quwain.csv'")

except requests.exceptions.RequestException as e:
    print(f"Request failed: {e}")
