#include <WiFi.h>
#include <WebServer.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>
#include <Wire.h>
#include <SPI.h>
#include <MFRC522.h>

// WiFi credentials
const char* ssid = "Phone";
const char* password = "chedichedi001";

// Web server setup
WebServer server(80);

// Servo motor setup
Servo wasteServo;
const int servoPin = 33;

// RFID setup
#define SS_PIN 5
#define RST_PIN 27
MFRC522 rfid(SS_PIN, RST_PIN);

// STOP button setup
const int stopButton = 18;
bool stopPressed = false;

// Variables to store classification results
String classificationResult = "No data yet";
int bottleCount = 0;
int canCount = 0;

void moveServo(String wasteType) {
    if (wasteType == "Cans") {
        wasteServo.write(0);
        delay(1000);
        wasteServo.write(90);
        canCount++;
        Serial.println("CANS detected. Total Cans: " + String(canCount));
    } else if (wasteType == "Bottles") {
        wasteServo.write(180);
        delay(1000);
        wasteServo.write(90);
        bottleCount++;
        Serial.println("BOTTLES detected. Total Bottles: " + String(bottleCount));
    }
    wasteServo.detach();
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

bool scanRFID() {
    Serial.println("Scan your RFID card...");
    while (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial()) {
        delay(100);
    }
    Serial.print("Card UID: ");
    String uid = "";
    for (byte i = 0; i < rfid.uid.size; i++) {
        uid += String(rfid.uid.uidByte[i], HEX);
    }
    Serial.println(uid);
    rfid.PICC_HaltA();
    return true;
}

void checkStopButton() {
    if (digitalRead(stopButton) == LOW) {
        Serial.println("STOP button pressed! Scan RFID to proceed.");
        if (scanRFID()) {
            int totalPoints = (bottleCount * 100) + (canCount * 150);
            Serial.println("Points to send: " + String(totalPoints));
            // Here, you can send the points to your backend or another module
        }
    }
}

void setup() {
    Serial.begin(115200);
    WiFi.begin(ssid, password);
    Serial.print("Connecting to WiFi");
    while (WiFi.status() != WL_CONNECTED) {
        delay(500);
        Serial.print(".");
    }
    Serial.println("\nWiFi connected");
    Serial.print("IP address: ");
    Serial.println(WiFi.localIP());

    SPI.begin();
    rfid.PCD_Init();
    pinMode(stopButton, INPUT_PULLUP);
    wasteServo.attach(servoPin);
    wasteServo.write(90);
    server.on("/update", HTTP_POST, handleUpdate);
    server.begin();
    Serial.println("HTTP server started");
}

void loop() {
    server.handleClient();
    checkStopButton();
}
