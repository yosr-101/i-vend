#include <ESP32Servo.h>

// Servo motor setup
Servo wasteServo;
const int servoPin = 33;

void setup() {
    Serial.begin(115200);
    
    // Initialize servo
    wasteServo.attach(servoPin);
    wasteServo.write(90); // Start at middle position
    
    Serial.println("Servo control started");
}

void loop() {
    Serial.println("Moving left");
    wasteServo.write(0);
    delay(1000);
    
    Serial.println("Moving right");
    wasteServo.write(180);
    delay(1000);
    
    Serial.println("Returning to middle");
    wasteServo.write(90);
    delay(1000);
}
