#include <WiFi.h>
#include <WebServer.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <HTTPClient.h>
#include <SPI.h>
#include <MFRC522.h>
#include "esp_sleep.h"

// ----- Pin Definitions -----
#define BUTTON_WAKE      25   // Wakeup button (active LOW)
#define BUTTON_FINAL     26   // Finalization button
#define IR_SENSOR_PIN    17   // IR sensor digital output
#define SERVO_IR_PIN     33   // Servo for IR detection
#define SERVO_WASTE_PIN  32   // Servo for waste classification
#define RFID_SS_PIN      5    // RFID SDA pin
#define RFID_RST_PIN     4    // RFID RST pin

// ----- Global Objects -----
LiquidCrystal_I2C lcd(0x27, 20, 4);
Servo irServo;      // Servo for IR detection
Servo wasteServo;   // Servo for waste classification
WebServer server(80);
MFRC522 mfrc522(RFID_SS_PIN, RFID_RST_PIN);

// ----- WiFi & Firebase Configurations -----
const char* ssid = "YOSR";
const char* password = "123456789";
const String firebaseHost = "https://ivend-1ca68-default-rtdb.europe-west1.firebasedatabase.app/";

// ----- Variables for Classification & Counts -----
String classificationResult = "No data yet";
int bottleCount = 0;
int canCount = 0;
bool aiResultReceived = false;
String wasteType = "";
float confidence = 0.0;
bool irHandled = false;   // Process IR detection only once per wake cycle
String userRFID = "";     // Global RFID

// --- RFID Reading ---
String readRFID() {
  if (!mfrc522.PICC_IsNewCardPresent() || !mfrc522.PICC_ReadCardSerial()) {
    return "";
  }
  String uidStr = "";
  for (byte i = 0; i < mfrc522.uid.size; i++) {
    uidStr += String(mfrc522.uid.uidByte[i], HEX);
  }
  uidStr.toUpperCase();
  mfrc522.PICC_HaltA();
  return uidStr;
}

// --- Check RFID Existence in Firebase ---
bool checkRFIDExists(String userID) {
  String path = "/utilisateur/" + userID + "/coins";
  HTTPClient http;
  String fullPath = firebaseHost + path + ".json";
  http.begin(fullPath);
  int httpCode = http.GET();
  if (httpCode == 200) {
    String payload = http.getString();
    if (payload != "null") {  // User exists
      int coins = payload.toInt();
      Serial.print("Scanned RFID: ");
      Serial.println(userID);
      Serial.print("User coins: ");
      Serial.println(coins);
      http.end();
      return true;
    } else {
      Serial.println("User not found in database");
      http.end();
      return false;
    }
  } else {
    Serial.print("Failed to check RFID, HTTP code: ");
    Serial.println(httpCode);
    http.end();
    return false;
  }
}

// --- Firebase Update ---
void updateFirebase(const String& userID, int sumToAdd) {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Not connected to WiFi, cannot update Firebase!");
    return;
  }
  String getPath = firebaseHost + "/utilisateur/" + userID + "/coins.json";
  HTTPClient http;
  http.begin(getPath);
  int httpCode = http.GET();
  int currentCoins = 0;
  if (httpCode == 200) {
    String payload = http.getString();
    currentCoins = payload.toInt();
    Serial.print("Current coins in DB: ");
    Serial.println(currentCoins);
  } else if (httpCode == 404) {
    Serial.println("User not found in DB, creating new entry...");
  } else {
    Serial.print("Error retrieving user coins: ");
    Serial.println(httpCode);
    http.end();
    return;
  }
  http.end();
  int newCoins = currentCoins + sumToAdd;
  String putPath = firebaseHost + "/utilisateur/" + userID + "/coins.json";
  http.begin(putPath);
  http.addHeader("Content-Type", "application/json");
  String body = String(newCoins);
  int putCode = http.PUT(body);
  if (putCode == 200) {
    Serial.println("Firebase updated successfully");
  } else {
    Serial.print("Error updating Firebase: ");
    Serial.println(putCode);
  }
  http.end();
}

// --- Waste Servo Movement ---
void moveServo(String wasteType) {
  const int center = 90;
  const int leftPosition = 20;
  const int rightPosition = 160;
  if (wasteType == "Cans") {
    wasteServo.write(leftPosition);
    delay(1000);
    wasteServo.write(center);
    delay(1000);
    canCount++;
    irServo.write(40);
  } else if (wasteType == "Bottles") {
    wasteServo.write(rightPosition);
    delay(1000);
    wasteServo.write(center);
    delay(1000);
    bottleCount++;
    Serial.println("BOTTLES detected. Total Bottles: " + String(bottleCount));
    irServo.write(40);
  }
}

// --- LCD Update ---
void updateLCD(String wasteType, float confidence) {
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Waste: ");
  lcd.print(wasteType);
  lcd.setCursor(0, 1);
  lcd.print("Confidence: ");
  lcd.print(String(confidence, 2));
}

// --- HTTP Update Handler ---  
// Called when the Python AI server POSTs the classification result to "/update"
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
  wasteType = doc["waste_type"].as<String>();
  confidence = doc["confidence"].as<float>();
  classificationResult = "Waste: " + wasteType + ", Confidence: " + String(confidence, 2);
  Serial.println(classificationResult);
  aiResultReceived = true;
  server.send(200, "text/plain", "Data received");
}

// --- Trigger Python Classification ---  
// Sends an HTTP POST to your Python server to trigger the AI classification.
void triggerPythonClassification() {
  HTTPClient http;
  // *** UPDATE the IP address and port below to match your PC running the Python server ***
  String pythonServer = "http://192.168.137.145:5000/classify";
  http.begin(pythonServer);
  http.addHeader("Content-Type", "application/json");
  int httpResponseCode = http.POST("{}");  // POST an empty JSON payload
  Serial.printf("Triggered Python classification, response: %d\n", httpResponseCode);
  http.end();
}

// --- IR Sensor Detection ---  
// Waits up to 7 seconds for object detection.
bool checkIRSensor(unsigned long timeout) {
  unsigned long startTime = millis();
  while (millis() - startTime < timeout) {
    if (digitalRead(IR_SENSOR_PIN) == LOW) { // LOW indicates detection
      Serial.println("Object detected!");
      return true;
    }
    if (digitalRead(BUTTON_FINAL) == LOW) {
      delay(50); // Debounce
      if (digitalRead(BUTTON_FINAL) == LOW) {
        handleButtonPress();
      }
    }
    delay(100);
  }
  Serial.println("No object detected within timeout.");
  return false;
}

// --- Finalization Routine ---
void handleButtonPress() {
  Serial.println("Button pressed, finalizing...");
  int sum = (bottleCount * 20) + (canCount * 40);
  Serial.print("Sum to add: ");
  Serial.println(sum);
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Processing...");
  if (userRFID != "") {
    updateFirebase(userRFID, sum);
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Thank you for");
    lcd.setCursor(0, 1);
    lcd.print("saving the world!");
    Serial.println("Balance updated, thanks displayed.");
    irServo.write(90);
  }
  bottleCount = 0;
  canCount = 0;
  delay(2000);
  Serial.println("Going back to deep sleep...");
  pinMode(BUTTON_WAKE, INPUT_PULLUP);
  esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_WAKE, 0);
  esp_deep_sleep_start();
  irServo.write(90);
}

// --- Setup ---
void setup() {
  Serial.begin(115200);
  delay(100);
  
  // ----- Deep Sleep Wakeup Check -----
  esp_sleep_wakeup_cause_t wakeupReason = esp_sleep_get_wakeup_cause();
  if (wakeupReason != ESP_SLEEP_WAKEUP_EXT0) {
    Serial.println("Not woken by wake button. Entering deep sleep...");
    pinMode(BUTTON_WAKE, INPUT_PULLUP);
    esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_WAKE, 0);
    esp_deep_sleep_start();
  } else {
    Serial.println("Woken up by wake button. System is awake.");
  }
  
  pinMode(IR_SENSOR_PIN, INPUT);
  pinMode(BUTTON_FINAL, INPUT_PULLUP);
  
  irServo.attach(SERVO_IR_PIN);
  irServo.write(90); // Start at 90°
  wasteServo.attach(SERVO_WASTE_PIN);
  wasteServo.write(90); // Center position
  
  lcd.init();
  lcd.backlight();
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("System Awake");
  
  SPI.begin();
  mfrc522.PCD_Init();
  Serial.println("RFID reader initialized.");
  
  Serial.print("Connecting to WiFi");
  WiFi.begin(ssid, password);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\nWiFi connected");
  Serial.print("IP address: ");
  Serial.println(WiFi.localIP());
  
  // ----- RFID Scan -----
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Scan RFID now...");
  lcd.setCursor(0, 1);
  lcd.print("You have 10s!");
  unsigned long startTime = millis();
  while (millis() - startTime < 10000) {
    userRFID = readRFID();
    if (userRFID != "") break;
    delay(100);
  }
  
  if (userRFID != "") {
    Serial.print("RFID scanned: ");
    Serial.println(userRFID);
    if (!checkRFIDExists(userRFID)) {
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("RFID not found");
      lcd.setCursor(0, 1);
      lcd.print("in database!");
      delay(2000);
      Serial.println("Going back to deep sleep...");
      pinMode(BUTTON_WAKE, INPUT_PULLUP);
      esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_WAKE, 0);
      esp_deep_sleep_start();
    } else {
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("RFID Verified");
      delay(1000);
      irServo.write(40); // Optionally adjust IR servo
    }
  } else {
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("No RFID scanned");
    lcd.setCursor(0, 1);
    lcd.print("Shutting down...");
    delay(2000);
    Serial.println("Going back to deep sleep...");
    pinMode(BUTTON_WAKE, INPUT_PULLUP);
    esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_WAKE, 0);
    esp_deep_sleep_start();
  }
  
  // ----- Start HTTP Server -----
  server.on("/update", HTTP_POST, handleUpdate);
  server.begin();
  Serial.println("HTTP server started");
}

// --- Main Loop ---
void loop() {
  server.handleClient();
  
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Waiting for object");
  lcd.setCursor(0, 1);
  lcd.print("within 7 seconds...");
  
  if (checkIRSensor(7000)) {
    irServo.write(90); // Open IR servo
    delay(2000);       // Allow object to pass
    // Call the AI classification trigger:
    triggerPythonClassification();
    aiResultReceived = false;
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Waiting for AI...");
    unsigned long aiWaitStart = millis();
    while (!aiResultReceived && (millis() - aiWaitStart < 10000)) {
      server.handleClient();
      if (digitalRead(BUTTON_FINAL) == LOW) {
        delay(50);
        if (digitalRead(BUTTON_FINAL) == LOW) {
          handleButtonPress();
        }
      }
      delay(100);
    }
    if (aiResultReceived) {
      moveServo(wasteType);
      updateLCD(wasteType, confidence);
      delay(2000);
    } else {
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("No AI result");
      delay(2000);
    }
    irServo.write(40); // Close IR servo
  } else {
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("No object detected");
    delay(2000);
  }
}