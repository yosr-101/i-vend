#include <ESP32Servo.h>

Servo myServo;
String receivedData;

void setup() {
  Serial.begin(9600);
  myServo.attach(26); // Attach the servo to pin 9
}

void loop() {
  if (Serial.available() > 0) {
    receivedData = Serial.readStringUntil('\n'); // Read the incoming data until a newline character

    // Control the servo based on the received classification
    if (receivedData == "Class1") {
      myServo.write(0); // Move to position 0 degrees
      Serial.println("paquet");
    } else if (receivedData == "Class2") {
      myServo.write(90); // Move to position 90 degrees
      Serial.println("RFID");
      myServo.write(180); // Move to position 180 degrees
      Serial.println("fil");
    }
  }
}