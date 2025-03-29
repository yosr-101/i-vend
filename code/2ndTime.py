import cv2
import numpy as np
from keras.models import load_model 

# Load the trained model
model = load_model('model/keras_model.h5')

# Load the labels
with open('model/labels.txt', 'r') as f:
    labels = f.read().splitlines()

# Function to preprocess the image
def preprocess_image(frame):
    frame = cv2.resize(frame, (224, 224))
    frame = frame.astype("float") / 255.0
    frame = np.expand_dims(frame, axis=0)
    return frame

# Function to perform quality classification
def classify_waste(frame):
    preprocessed_frame = preprocess_image(frame)
    prediction = model.predict(preprocessed_frame)
    Quality = labels[np.argmax(prediction)]
    confidence = np.max(prediction)
    return Quality, confidence

# Open the network stream
url = 'http://192.168.100.236/cam-hi.jpg'


while True:
    cap = cv2.VideoCapture(url)
    ret, frame = cap.read()
    if not ret:
        break
    
    # Perform quality classification
    Waste_type, confidence = classify_waste(frame)
    
    # Display the qyality type and confidence
    cv2.putText(frame, f"Quality: {Waste_type}", (20, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    cv2.putText(frame, f"Confidence: {confidence:.2f}", (20, 60), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    print(Waste_type)
    

    # Display the frame
    cv2.imshow('Quality Classification', frame)
    
    # Press 'q' to exit
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

# Release the camera and close all OpenCV windows
cap.release()
cv2.destroyAllWindows()