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
// Wakeup button (active LOW) – used for deep sleep wakeup.
#define BUTTON_WAKE      25   
// Finalization button – used to trigger RFID/Firebase update.
#define BUTTON_FINAL     26   
// IR sensor digital output (assumed LOW when an object is detected).
#define IR_SENSOR_PIN    17   
// Servo for IR detection motion.
#define SERVO_IR_PIN     33  
// Servo for waste classification movement.
#define SERVO_WASTE_PIN  32  

// RFID Pins for the MFRC522 module.
#define RFID_SS_PIN      5    // SDA pin
#define RFID_RST_PIN     4    // RST pin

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

// Flag to ensure IR detection is processed only once per wake cycle.
bool irHandled = false;

//
// --- RFID Reading ---
// Returns the card UID as an uppercase hexadecimal string,
// or an empty string if no card is present.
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

//
// --- Firebase Update ---
// Gets the current coin count from Firebase for the given user (by RFID),
// adds the new coins, and then updates the value.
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
  } 
  else if (httpCode == 404) {
    Serial.println("User not found in DB, creating new entry...");
  } 
  else {
    Serial.print("Error retrieving user coins: ");
    Serial.println(httpCode);
    Serial.println(http.getString());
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
    Serial.println(http.getString());
  }
  http.end();
}

//
// --- Waste Servo Movement ---
// Moves the waste servo based on the waste type received from the camera/ML code.
// Adjusts angles for "Cans" and "Bottles" and increments the respective count.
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
    Serial.println("CANS detected. Total Cans: " + String(canCount));
  } 
  else if (wasteType == "Bottles") {
    wasteServo.write(rightPosition);
    delay(1000);
    wasteServo.write(center);
    delay(1000);
    bottleCount++;
    Serial.println("BOTTLES detected. Total Bottles: " + String(bottleCount));
  }
}

//
// --- LCD Update ---
// Displays the waste type and confidence level.
void updateLCD(String wasteType, float confidence) {
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Waste: ");
  lcd.print(wasteType);
  lcd.setCursor(0, 1);
  lcd.print("Confidence: ");
  lcd.print(String(confidence, 2));
}

//
// --- HTTP Update Handler ---
// Called when the HTTP POST /update endpoint is hit (e.g., by camera/ML code).
// Expects JSON with keys "waste_type" and "confidence".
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

//
// --- IR Sensor Detection ---
// Waits up to 5 seconds for the IR sensor to detect an object.
// If detected, gradually rotates the IR servo from 90° to 180° (then returns to center).
void handleIRDetection() {
  if (irHandled) return;
  
  unsigned long startTime = millis();
  bool objectDetected = false;
  while (millis() - startTime < 5000) {
    if (digitalRead(IR_SENSOR_PIN) == LOW) { // Assuming LOW indicates detection
      objectDetected = true;
      break;
    }
    delay(100);
  }
  
  lcd.clear();
  lcd.setCursor(0, 0);
  
  if (objectDetected) {
    Serial.println("Object detected! Rotating IR servo.");
    lcd.print("Object Detected");
    for (int angle = 90; angle <= 110; angle++) {
      irServo.write(angle);
      delay(15);
    }
    Serial.println("IR Servo reached 180°.");
    delay(2000);
    irServo.write(90); // Return to center
  } else {
    Serial.println("No object detected by IR sensor.");
    lcd.print("Nothing detected");
    delay(2000);
    Serial.println("Going back to deep sleep...");
    pinMode(BUTTON_WAKE, INPUT_PULLUP);
    esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_WAKE, 0);
    esp_deep_sleep_start();
  }
  
  irHandled = true; // Mark IR detection as handled for this cycle.
  delay(1000);
}

//
// --- Finalization Routine ---
// When the finalization button (BUTTON_FINAL) is pressed, calculates coin sum,
// prompts the user to scan their RFID (within 10 seconds), updates Firebase,
// displays a thank-you message, and then goes back to deep sleep.
void handleButtonPress() {
  int sum = (bottleCount * 20) + (canCount * 40);
  Serial.print("Sum to add: ");
  Serial.println(sum);
  
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Scan RFID now...");
  lcd.setCursor(0, 1);
  lcd.print("You have 10s!");
  
  unsigned long startTime = millis();
  String rfidTag = "";
  while (millis() - startTime < 10000) {
    rfidTag = readRFID();
    if (rfidTag != "") break;
    delay(100);
  }
  
  if (rfidTag != "") {
    Serial.print("RFID scanned: ");
    Serial.println(rfidTag);
    updateFirebase(rfidTag, sum);
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Thank you for");
    lcd.setCursor(0, 1);
    lcd.print("saving the world!");
    Serial.println("Balance updated, thanks displayed.");
  } else {
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("No RFID scanned");
    lcd.setCursor(0, 1);
    lcd.print("Try again later!");
    Serial.println("No RFID was scanned.");
  }
  
  // Reset coin counters
  bottleCount = 0;
  canCount = 0;
  delay(2000);
  
  Serial.println("Going back to deep sleep...");
  pinMode(BUTTON_WAKE, INPUT_PULLUP);
  esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_WAKE, 0);
  esp_deep_sleep_start();
}

//
// --- Setup ---
// Checks if the device was woken up by the wake button;
// if not, configures wakeup and enters deep sleep.
// Then initializes peripherals, WiFi, HTTP server, RFID, etc.
void setup() {
  Serial.begin(115200);
  delay(100);
  
  // ----- Deep Sleep Wakeup Check -----
  esp_sleep_wakeup_cause_t wakeupReason = esp_sleep_get_wakeup_cause();
  if (wakeupReason != ESP_SLEEP_WAKEUP_EXT0) {
    Serial.println("Not woken by wake button. Configuring wakeup and entering deep sleep...");
    pinMode(BUTTON_WAKE, INPUT_PULLUP);
    esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_WAKE, 0);
    delay(100);
    esp_deep_sleep_start();
  } else {
    Serial.println("Woken up by wake button. System is awake.");
  }
  
  // ----- Initialize Peripherals -----
  pinMode(IR_SENSOR_PIN, INPUT);
  pinMode(BUTTON_FINAL, INPUT_PULLUP);
  
  irServo.attach(SERVO_IR_PIN);
  irServo.write(90);
  wasteServo.attach(SERVO_WASTE_PIN);
  wasteServo.write(90);
  
  lcd.init();
  lcd.backlight();
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("System Awake");
  
  // ----- Initialize RFID Reader -----
  SPI.begin();
  mfrc522.PCD_Init();
  Serial.println("RFID reader initialized.");
  
  // ----- Connect to WiFi -----
  Serial.print("Connecting to WiFi");
  WiFi.begin(ssid, password);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();
  Serial.println("WiFi connected");
  Serial.print("IP address: ");
  Serial.println(WiFi.localIP());
  
  // ----- Start HTTP Server -----
  server.on("/update", HTTP_POST, handleUpdate);
  server.begin();
  Serial.println("HTTP server started");
  
  // Process IR detection once per wake cycle.
  handleIRDetection();
}

//
// --- Main Loop ---
// Handles incoming HTTP requests and monitors the finalization button (BUTTON_FINAL).
// When the finalization button is pressed, the handleButtonPress() routine is executed.
void loop() {
  server.handleClient();
  
  if (digitalRead(BUTTON_FINAL) == LOW) {  // Button pressed (active LOW)
    delay(50); // Debounce
    if (digitalRead(BUTTON_FINAL) == LOW) {
      handleButtonPress();
      // Wait until button is released to avoid re-triggering.
      while (digitalRead(BUTTON_FINAL) == LOW) {
        delay(10);
      }
    }
  }
  
  // You can add additional logic or low-power delays here if needed.
}
