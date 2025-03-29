#include <ESP32Servo.h>

// Servo setup
Servo wasteServo;
const int servoPin = 33;

void setup() {
    Serial.begin(115200);
    
    // Start with servo centered (stopped)
    wasteServo.attach(servoPin);
    wasteServo.write(90); // Neutral position (stopped)
    delay(1500);
    wasteServo.detach();

    Serial.println("Starting servo test...");
    delay(1000); // Give a moment before starting

    // Move right and back
    wasteServo.attach(servoPin);
    wasteServo.write(20); // Turn right (clockwise)
    delay(1500); // Short delay for partial turn
    wasteServo.write(90); // Back to middle
    delay(1500); // Time to settle
    wasteServo.detach();
    Serial.println("Moved right and back");
    delay(1000); // Pause between moves

    // Move left and back
    wasteServo.attach(servoPin);
    wasteServo.write(160); // Turn left (counterclockwise)
    delay(1500); // Short delay for partial turn
    wasteServo.write(90); // Back to middle
    delay(1500); // Time to settle
    wasteServo.detach();
    Serial.println("Moved left and back");
}

void loop() {
    // Nothing in loop, just runs once for simplicity
}