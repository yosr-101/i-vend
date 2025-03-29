#include <WiFi.h>
#include <WebServer.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <HTTPClient.h>

// -- NEW INCLUDES FOR RFID --
#include <SPI.h>
#include <MFRC522.h>

// ----------- WiFi credentials -----------
const char* ssid = "YOSR";
const char* password = "123456789";

// ----------- Firebase base URL -----------
const String firebaseHost = "https://ivend-1ca68-default-rtdb.europe-west1.firebasedatabase.app/";  

// ----------- Web server setup -----------
WebServer server(80);

// ----------- Servo motor setup -----------
Servo wasteServo;
const int servoPin = 33;

// ----------- Button pin -----------
const int buttonPin = 25; // Adjust to your wiring

// ----------- LCD setup -----------
LiquidCrystal_I2C lcd(0x27, 20, 4); // Adjust I2C address if needed

// ----------- RFID Pins -----------
#define SS_PIN 5     // SDA pin on MFRC522 -> GPIO 5 on ESP32
#define RST_PIN 4    // RST pin on MFRC522 -> GPIO 4 on ESP32

// Create MFRC522 instance
MFRC522 mfrc522(SS_PIN, RST_PIN);

// ----------- Variables for classification & counts -----------
String classificationResult = "No data yet";
int bottleCount = 0;
int canCount = 0;

// ----------------------------------------------------
// Actual function to read an RFID tag using MFRC522
// ----------------------------------------------------
String readRFID() {
  // Check if a new card is present
  if (!mfrc522.PICC_IsNewCardPresent() || !mfrc522.PICC_ReadCardSerial()) {
    return ""; // No card found
  }
  
  // Build a string from the card's UID
  String uidStr = "";
  for (byte i = 0; i < mfrc522.uid.size; i++) {
    // Convert each byte of the UID to a 2-digit hex string
    uidStr += String(mfrc522.uid.uidByte[i], HEX);
  }
  uidStr.toUpperCase(); // Make it uppercase just for consistency

  // Halt the card to stop reading
  mfrc522.PICC_HaltA();

  return uidStr; // e.g. "33141839" or "36F57FF"
}

// ----------------------------------------------------
// Function to update user’s coins in Firebase
// ----------------------------------------------------
void updateFirebase(const String& userID, int sumToAdd) {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Not connected to WiFi, cannot update Firebase!");
    return;
  }

  String getPath = firebaseHost + "/utilisateur/" + userID + "/coins.json"; 
  HTTPClient http;
  
  http.begin(getPath);
  int httpCode = http.GET(); 
  if (httpCode == 200) {
    String payload = http.getString(); // e.g. "1100"
    int currentCoins = payload.toInt();
    Serial.print("Current coins in DB: ");
    Serial.println(currentCoins);
    http.end();
    
    // 2. Calculate new total
    int newCoins = currentCoins + sumToAdd;

    // 3. Update (PUT) new coins
    String putPath = firebaseHost + "/utilisateur/" + userID + "/coins.json";
    http.begin(putPath);
    http.addHeader("Content-Type", "application/json");
    
    String body = String(newCoins);
    int putCode = http.PUT(body);
    
    if (putCode == 200) {
      Serial.println("Firebase updated successfully");
    } else {
      Serial.print("Error updating firebase: ");
      Serial.println(putCode);
      Serial.println(http.getString());
    }
    http.end();
  } else {
    Serial.print("Error retrieving user coins: ");
    Serial.println(httpCode);
    Serial.println(http.getString());
    http.end();
  }
}

// ----------------------------------------------------
// Move servo based on classification from the camera
// ----------------------------------------------------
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

// ----------------------------------------------------
// Update the LCD with classification result
// ----------------------------------------------------
void updateLCD(String wasteType, float confidence) {
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Waste: ");
    lcd.print(wasteType);
    lcd.setCursor(0, 1);
    lcd.print("Confidence: ");
    lcd.print(String(confidence, 2));
}

// ----------------------------------------------------
// Handle POST /update (camera/ML code calls this)
// ----------------------------------------------------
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

// ----------------------------------------------------
// Called when the user presses the button
// ----------------------------------------------------
void handleButtonPress() {
    // 1) Calculate sum
    int sum = (bottleCount * 20) + (canCount * 40);
    Serial.print("Sum to add: ");
    Serial.println(sum);
    
    // 2) Prompt user to scan RFID
    lcd.clear();
    lcd.setCursor(0,0);
    lcd.print("Scan RFID now...");
    lcd.setCursor(0,1);
    lcd.print("You have 10s!");
    
    // 3) Wait up to 10 seconds for RFID
    unsigned long startTime = millis();
    String rfidTag = "";
    
    while (millis() - startTime < 10000) { 
      // Attempt to read RFID
      rfidTag = readRFID(); 
      if (rfidTag != "") {
        break; // We got an RFID tag
      }
      delay(100);
    }
    
    // 4) If we got an RFID, update Firebase
    if (rfidTag != "") {
      Serial.print("RFID scanned: ");
      Serial.println(rfidTag);
      
      // Update user’s balance in Firebase
      updateFirebase(rfidTag, sum);
      
      // Thank you message
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Thank you for");
      lcd.setCursor(0, 1);
      lcd.print("saving the world!");
      Serial.println("Balance updated, thanks displayed.");
    } else {
      // No RFID scanned in 10s
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("No RFID scanned");
      lcd.setCursor(0, 1);
      lcd.print("Try again later!");
      Serial.println("No RFID was scanned.");
    }
    
    // 5) Reset counters
    bottleCount = 0;
    canCount = 0;
}

// ----------------------------------------------------
// Setup
// ----------------------------------------------------
void setup() {
    Serial.begin(115200);
    
    // Setup button pin
    pinMode(buttonPin, INPUT_PULLUP); 
    
    // Connect to WiFi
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
    
    // Initialize servo at the center position
    wasteServo.attach(servoPin);
    wasteServo.write(90);
    
    // Initialize LCD
    lcd.init();
    lcd.backlight();
    lcd.setCursor(0, 0);
    lcd.print("Waiting for data...");
    
    // ----------- RFID SETUP -----------
    SPI.begin();              // Init SPI bus
    mfrc522.PCD_Init();       // Init MFRC522
    Serial.println("RFID reader initialized.");
    
    // Start the HTTP server
    server.on("/update", HTTP_POST, handleUpdate);
    server.begin();
    Serial.println("HTTP server started");
}

// ----------------------------------------------------
// Main loop
// ----------------------------------------------------
void loop() {
    server.handleClient();
    
    // Check if the button is pressed (assuming pressed = LOW)
    if (digitalRead(buttonPin) == LOW) {
      // Simple debounce
      delay(50);
      if (digitalRead(buttonPin) == LOW) {
        // Perform finalization steps
        handleButtonPress();
        
        // Wait until button is released to avoid re-trigger
        while (digitalRead(buttonPin) == LOW) {
          delay(10);
        }
      }
    }
}
