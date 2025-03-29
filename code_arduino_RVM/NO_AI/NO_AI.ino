#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>
#include <Wire.h>

// Servo motor setup
Servo wasteServo;
const int servoPin = 33;

// Variables to store classification results
int bottleCount = 0;
int canCount = 0;

void moveServo(String wasteType) {
    if (wasteType == "Cans") {
        wasteServo.write(20); // Move left
        delay(1000); // Stop for 1 second
        wasteServo.write(90);
        delay(1000);
        canCount++; // Increase cans count
        Serial.println("CANS detected. Total Cans: " + String(canCount));
    } else if (wasteType == "Bottles") {
        wasteServo.write(160); // Move right
        delay(1000); // Stop for 1 second
        wasteServo.write(90);
        delay(1000);
        bottleCount++; // Increase bottles count
        Serial.println("BOTTLES detected. Total Bottles: " + String(bottleCount));
    }
}

void setup() {
    Serial.begin(115200);
    // Initialize servo
    wasteServo.attach(servoPin);
    wasteServo.write(90); // Start at middle position
    delay(1000);
    Serial.println("Ready to receive waste type commands (Cans/Bottles)");
}

void loop() {
    if (Serial.available() > 0) {
        String input = Serial.readStringUntil('\n');
        input.trim(); // Remove any leading/trailing spaces
        
        if (input == "Cans" || input == "Bottles") {
            moveServo(input);
        } else {
            Serial.println("Invalid input. Please enter 'Cans' or 'Bottles'.");
        }
    }
}
