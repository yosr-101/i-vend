import requests

# Replace with the ESP32's IP address
esp32_ip = "http://192.168.137.22"  # Replace with your ESP32's actual IP address
endpoint = "/update"  # Replace with the endpoint your ESP32 is listening on

# The data to send
data = {
    "variable": "Hello, ESP32!",  # Replace with the variable you want to send
}

try:
    # Send a POST request to the ESP32
    response = requests.post(f"{esp32_ip}{endpoint}", json=data)
    if response.status_code == 200:
        print("Data sent successfully!")
    else:
        print(f"Failed to send data. Status code: {response.status_code}")
except Exception as e:
    print(f"An error occurred: {e}")
