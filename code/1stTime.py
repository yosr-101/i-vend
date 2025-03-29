from cvzone.ClassificationModule import Classifier
import cv2

cap = cv2.VideoCapture(0)  # Initialize video capture
#path = "C:/Users/yosrc/Desktop/terminale/_pfe"
Classifier = Classifier('model/keras_model.h5', 'model/labels.txt')

while True:
    _, img = cap.read()  # Capture frame-by-frame
    prediction = Classifier.getPrediction(img)
    print(prediction)  # Print prediction result
  

    cv2.imshow("Image", img)
    cv2.waitKey(1)  # Wait for a key press

