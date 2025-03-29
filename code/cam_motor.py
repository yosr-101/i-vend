import requests
import cv2
import numpy as np
import time

# ... other imports and functions ...

def classify_waste(frame):
    # Preprocess the image
    preprocessed_frame = preprocess_image(frame)

    # Send the image to the ESP32 server
    url = "http://your_esp32_ip/classify"
    response = requests.post(url, json={"image": preprocessed_frame.tolist()})

    # Parse the response
    result = response.json()
    waste_type = result["waste_type"]
    confidence = result["confidence"]

    return waste_type, confidence

# ... main loop ...

while True:
    # ... capture frame, preprocess, and classify ...

    # Display the result
    cv2.putText(frame, f"Waste Type: {waste_type}", (20, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    cv2.putText(frame, f"Confidence: {confidence:.2f}", (20, 60), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    cv2.imshow('Quality Classification', frame)