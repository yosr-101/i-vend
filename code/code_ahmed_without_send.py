import numpy as np
from tensorflow import keras
import cv2

# Load the trained model
model = keras.models.load_model(r"C:\Users\yosrc\Desktop\_pfe\code\model\FINAL.keras")

# Function to preprocess an image
def preprocess_image(img, target_size=(256, 256)):
    img = cv2.resize(img, target_size)
    img_array = np.expand_dims(img, axis=0) / 255.0
    return img_array

# ESP32-CAM stream URL
stream_url = "http://192.168.137.181/stream"  # Try without :80 first

# Open the video stream
cap = cv2.VideoCapture(stream_url)

if not cap.isOpened():
    print("Error: Could not open video stream.")
    exit()

# Process one frame only
ret, frame = cap.read()
if not ret:
    print("Error: Could not read frame.")
else:
    frame_rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
    img_array = preprocess_image(frame_rgb)

    prediction = model.predict(img_array)
    class_prob = float(prediction[0][0])  # Convert NumPy float to Python float
    class_label = "Bottles" if class_prob > 0.5 else "Cans"

    text = f"Predicted: {class_label} ({class_prob:.4f})"
    cv2.putText(frame, text, (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 255, 0), 2, cv2.LINE_AA)

    cv2.imshow("ESP32-CAM Classification", frame)

    # Wait for a key press before closing
    cv2.waitKey(0)

cap.release()
cv2.destroyAllWindows()
