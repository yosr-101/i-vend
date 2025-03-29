import cv2
import numpy as np
from keras.models import load_model 

# Load the trained model
model = load_model('model/keras_model.h5')

# Load the labels
with open('model/labels.txt', 'r') as f:
    labels = f.read().splitlines()

print("Loaded labels:", labels)  # Debug: show loaded labels

# Function to preprocess the image
def preprocess_image(frame):
    frame = cv2.resize(frame, (224, 224))
    frame = frame.astype("float") / 255.0
    frame = np.expand_dims(frame, axis=0)
    return frame

# Function to perform waste classification
def classify_waste(frame):
    preprocessed_frame = preprocess_image(frame)
    prediction = model.predict(preprocessed_frame)
    
    # Debug: print prediction and its shape
    print("Prediction:", prediction)
    print("Prediction shape:", prediction.shape)
    
    predicted_index = np.argmax(prediction)
    
    # Check if the predicted index is within the bounds of the labels list.
    if predicted_index >= len(labels):
        print(f"Warning: Predicted index ({predicted_index}) is out of range for labels list of size {len(labels)}.")
        Quality = "Unknown"
    else:
        Quality = labels[predicted_index]
        
    confidence = np.max(prediction)
    return Quality, confidence

# Open the network stream URL
url = 'http://192.168.100.236/cam-hi.jpg'
cap = cv2.VideoCapture(url)  # Initialize VideoCapture once

while True:
    ret, frame = cap.read()
    if not ret:
        print("Failed to grab frame, exiting...")
        break
    
    # Perform waste classification
    Waste_type, confidence = classify_waste(frame)
    
    # Display the quality type and confidence on the frame
    cv2.putText(frame, f"Quality: {Waste_type}", (20, 30),
                cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    cv2.putText(frame, f"Confidence: {confidence:.2f}", (20, 60),
                cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    print("Waste type:", Waste_type)
    
    # Display the frame
    cv2.imshow('Quality Classification', frame)
    
    # Press 'q' to exit
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

# Release the camera and close all OpenCV windows
cap.release()
cv2.destroyAllWindows()
