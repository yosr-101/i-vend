#include <WiFi.h>
#include <WebServer.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>
#include <Wire.h>

// WiFi credentials
const char* ssid = "YOSR";
const char* password = "123456789";

// Web server setup
WebServer server(80);

// Servo motor setup
Servo wasteServo;
const int servoPin = 33;

// Variables to store classification results
String classificationResult = "No data yet";
int bottleCount = 0;
int canCount = 0;

void moveServo(String wasteType) {
    if (wasteType == "Cans") {
        wasteServo.write(0); // Move left
        delay(1000); // Stop for 1 second
        wasteServo.write(90);
        canCount++; // Increase cans count
        Serial.println("CANS detected. Total Cans: " + String(canCount));
    } else if (wasteType == "Bottles") {
        wasteServo.write(180); // Move right
        delay(1000); // Stop for 1 second
        wasteServo.write(90);
        bottleCount++; // Increase bottles count
        Serial.println("BOTTLES detected. Total Bottles: " + String(bottleCount));
    }
    
    wasteServo.detach(); // Stop the servo
}

void handleUpdate() {
    if (!server.hasArg("plain")) {
        server.send(400, "text/plain", "No data received");
        return;
    }
    
    String body = server.arg("plain");
    Serial.println("Received data: " + body);
    
    StaticJsonDocument<512> doc;
    DeserializationError error = deserializeJson(doc, body);
    if (error) {
        Serial.println("Failed to parse JSON");
        server.send(400, "text/plain", "Invalid JSON");
        return;
    }
    
    String wasteType = doc["waste_type"].as<String>();
    float confidence = doc["confidence"].as<float>();
    
    classificationResult = "Waste: " + wasteType + ", Confidence: " + String(confidence, 2);
    Serial.println(classificationResult);
    
    moveServo(wasteType);
    
    server.send(200, "text/plain", "Data received");
}

void setup() {
    Serial.begin(115200);
    WiFi.begin(ssid, password);
    Serial.print("Connecting to WiFi");
    while (WiFi.status() != WL_CONNECTED) {
        delay(500);
        Serial.print(".");
    }
    Serial.println();
    Serial.println("WiFi connected");
    Serial.print("IP address: ");
    Serial.println(WiFi.localIP());
    
    // Initialize servo
    wasteServo.attach(servoPin);
    wasteServo.write(90); // Start at middle position
    
    server.on("/update", HTTP_POST, handleUpdate);
    server.begin();
    Serial.println("HTTP server started");
}

void loop() {
    server.handleClient();
}
