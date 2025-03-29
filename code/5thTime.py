import cv2
import numpy as np
from keras.models import load_model

# Load the trained model
model = load_model('model/imageclassifiercansBottv2.h5')

# Load the labels
labels_file = 'model/labels.txt'
try:
    with open(labels_file, 'r') as f:
        labels = f.read().splitlines()
    if not labels:
        raise ValueError("Labels file is empty!")
except FileNotFoundError:
    print("Error: labels.txt not found! Please ensure the file exists.")
    exit()

# Function to preprocess the image
def preprocess_image(frame):
    frame = cv2.resize(frame, (224, 224))  # Resize to match model input size
    frame = frame.astype("float32") / 255.0  # Normalize pixel values
    frame = np.expand_dims(frame, axis=0)  # Expand dimensions for model
    return frame

# Open the webcam (0 = default webcam, change to 1 or 2 if using an external camera)
cap = cv2.VideoCapture(0)

if not cap.isOpened():
    print("Error: Could not open webcam.")
    exit()

while True:
    ret, frame = cap.read()
    if not ret:
        print("Failed to capture frame.")
        break

    # Perform waste classification
    preprocessed_frame = preprocess_image(frame)
    prediction = model.predict(preprocessed_frame)
    waste_type = labels[np.argmax(prediction)]
    confidence = float(np.max(prediction))  # Convert to native Python float

    # Display the waste type and confidence on the video feed
    cv2.putText(frame, f"Waste Type: {waste_type}", (20, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    cv2.putText(frame, f"Confidence: {confidence:.2f}", (20, 60), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)

    print(f"Detected Waste: {waste_type}, Confidence: {confidence:.2f}")

    # Show the video feed with predictions
    cv2.imshow('Waste Classification', frame)

    # Press 'q' to exit
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

# Release the camera and close all OpenCV windows
cap.release()
cv2.destroyAllWindows()
