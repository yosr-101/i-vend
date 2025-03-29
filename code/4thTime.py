import cv2
import numpy as np
from keras.models import load_model
import requests

# Load the trained model
model = load_model('model/keras_model.h5')

# Load the labels
with open('model/labels.txt', 'r') as f:
    labels = f.read().splitlines()

# Function to preprocess the image
def preprocess_image(frame):
    frame = cv2.resize(frame, (224, 224))
    frame = frame.astype("float32") / 255.0
    frame = np.expand_dims(frame, axis=0)
    return frame

# Function to perform waste classification
def classify_waste(frame):
    preprocessed_frame = preprocess_image(frame)
    prediction = model.predict(preprocessed_frame)
    waste_type = labels[np.argmax(prediction)]
    confidence = float(np.max(prediction))  # Convert float32 to native Python float
    return waste_type, confidence

# Function to send waste type and confidence to the ESP32
def send_to_esp32(waste_type, confidence):
    esp32_ip = "http://192.168.43.135"  # Replace with your ESP32's IP address
    endpoint = "/update"  # Endpoint on the ESP32
    data = {
        "waste_type": waste_type,
        "confidence": round(confidence, 2)  # Round confidence to 2 decimal places
    }
    
    try:
        response = requests.post(f"{esp32_ip}{endpoint}", json=data)
        if response.status_code == 200:
            print("Data sent to ESP32 successfully!")
        else:
            print(f"Failed to send data. Status code: {response.status_code}")
    except Exception as e:
        print(f"An error occurred while sending data to ESP32: {e}")
# Open the webcam
#cap = cv2.VideoCapture('http://192.168.43.171/cam-hi.jpg')
cap = cv2.VideoCapture(0)
while True:
    ret, frame = cap.read()
    if not ret:
        break
    
    # Perform waste classification
    waste_type, confidence = classify_waste(frame)
    
    # Display the waste type and confidence
    cv2.putText(frame, f"Waste Type: {waste_type}", (20, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    cv2.putText(frame, f"Confidence: {confidence:.2f}", (20, 60), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    print(f"Detected Waste: {waste_type}, Confidence: {confidence:.2f}")
    
    # Send the waste type and confidence to ESP32
    send_to_esp32(waste_type, confidence)
    
    # Display the frame
    cv2.imshow('Waste Classification', frame)
    
    # Press 'q' to exit
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

# Release the camera and close all OpenCV windows
cap.release()
cv2.destroyAllWindows()
