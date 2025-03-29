#include <WiFi.h>
#include <WebServer.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

// WiFi credentials
const char* ssid = "YOSR";
const char* password = "123456789";

// Web server setup
WebServer server(80);

// Servo motor setup
Servo wasteServo;
const int servoPin = 33;

// LCD setup
LiquidCrystal_I2C lcd(0x27, 20, 4); // Adjust I2C address if needed

// Variables to store classification result and counts
String classificationResult = "No data yet";
int bottleCount = 0;
int canCount = 0;

void moveServo(String wasteType) {
    // Define positions (adjust these values to fine-tune your servo motion)
    const int center = 90;        // Start/center position
    const int leftPosition = 20;    // Left swing position for "Cans"
    const int rightPosition = 160;  // Right swing position for "Bottles"

    if (wasteType == "Cans") {
        wasteServo.write(leftPosition); // Turn left
        delay(1000); // Hold the left position for 1 second
        //wasteServo.write(center);       // Return to center
        wasteServo.write(center);       // Return to center
        delay(1000);
        canCount++; // Increase can count
        Serial.println("CANS detected. Total Cans: " + String(canCount));
    } 
    else if (wasteType == "Bottles") {
        wasteServo.write(rightPosition); // Turn right
        delay(1000); // Hold the right position for 1 second
        //wasteServo.write(center);        // Return to center
        wasteServo.write(center); // Turn left
        delay(1000);
        bottleCount++; // Increase bottle count
        Serial.println("BOTTLES detected. Total Bottles: " + String(bottleCount));
    }
}

void updateLCD(String wasteType, float confidence) {
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Waste: ");
    lcd.print(wasteType);
    lcd.setCursor(0, 1);
    lcd.print("Confidence: ");
    lcd.print(String(confidence, 2));
}

void handleUpdate() {
    if (!server.hasArg("plain")) {
        server.send(400, "text/plain", "No data received");
        return;
    }
    
    String body = server.arg("plain");
    Serial.println("Received data: " + body);
    
    StaticJsonDocument<200> doc;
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
    updateLCD(wasteType, confidence);
    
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
    Serial.println(WiFi.localIP());
    Serial.println();
    Serial.println("WiFi connected");
    Serial.print("IP address: ");
    Serial.println(WiFi.localIP());
    
    // Initialize servo at the center position
    wasteServo.attach(servoPin);
    wasteServo.write(90);
    
    // Initialize LCD
    lcd.init();
    lcd.backlight();
    lcd.setCursor(0, 0);
    lcd.print("Waiting for data...");
    
    server.on("/update", HTTP_POST, handleUpdate);
    server.begin();
    Serial.println("HTTP server started");
}

void loop() {
    server.handleClient();
}
