#include <WiFi.h>
#include <HTTPClient.h>
#include <SPI.h>
#include <MFRC522.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>
#include <FirebaseESP32.h>

// Pin Definitions
#define SS_PIN 5      // SDA pin of RFID module
#define RST_PIN 27    // Reset pin
#define BUTTON_1 25   // Item button 1
#define BUTTON_2 26   // Item button 2
#define SERVO1_PIN 32 // Servo 1 (9g)
#define SERVO2_PIN 33 // Servo 2 (12kg)
#define LCD_ADDR 0x27 // I2C address of the LCD

MFRC522 rfid(SS_PIN, RST_PIN);
WiFiClient client;
LiquidCrystal_I2C lcd(LCD_ADDR, 20, 4);
Servo servo1;
Servo servo2;

// Firebase Configuration – update these with your own values!
#define FIREBASE_HOST "ivend-1ca68-default-rtdb.europe-west1.firebasedatabase.app"
#define FIREBASE_AUTH "YOUR_FIREBASE_DATABASE_SECRET"

// Create Firebase objects
FirebaseData firebaseData;
FirebaseConfig config;
FirebaseAuth auth;

// WiFi Credentials
const char* ssid = "BLUENOTE_CAFE";
const char* password = "bluenote2025";

// Cost Definitions
const int COST_BUTTON_1 = 100;
const int COST_BUTTON_2 = 200;

String lastRFID = "";
bool waitingForRFID = false;
unsigned long scanStartTime = 0;
int buttonPressed = 0; // Track which button was pressed

void setup() {
  Serial.begin(115200);
  
  SPI.begin();
  rfid.PCD_Init();
  Wire.begin();
  lcd.init();
  lcd.backlight();
  
  pinMode(BUTTON_1, INPUT_PULLUP);
  pinMode(BUTTON_2, INPUT_PULLUP);
  
  servo1.attach(SERVO1_PIN);
  servo2.attach(SERVO2_PIN);
  servo1.write(90); // Neutral position
  servo2.write(90);
  
  // Connect to WiFi
  WiFi.begin(ssid, password);
  Serial.print("Connecting to WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(1000);
    Serial.print(".");
  }
  Serial.println("\nConnected to WiFi");
  
  // Initialize Firebase with new API
  config.host = FIREBASE_HOST;  
  config.signer.tokens.legacy_token = FIREBASE_AUTH;
  
  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);
  
  lcd.setCursor(0, 0);
  lcd.print("Press a button...");
}

void loop() {
  if (!waitingForRFID) {
    checkButtonPress();
  } else {
    checkRFIDScan();
    if (millis() - scanStartTime >= 8000) { // 8-second timeout
      Serial.println("Timeout: Returning to sleep mode.");
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Press a button...");
      waitingForRFID = false;
    }
  }
}

void checkButtonPress() {
  if (digitalRead(BUTTON_1) == LOW) {
    buttonPressed = 1;
    checkStock("PR01");  // For Button 1, product ID "PR01"
  } else if (digitalRead(BUTTON_2) == LOW) {
    buttonPressed = 2;
    checkStock("PR02");  // For Button 2, product ID "PR02"
  }
}

void checkStock(String prodID) {
  String path = "/stock/" + prodID + "/product_stock";
  if (Firebase.getInt(firebaseData, path)) {
    int quantity = firebaseData.intData();
    Serial.print("Stock for ");
    Serial.print(prodID);
    Serial.print(": ");
    Serial.println(quantity);
    if (quantity > 0) {
      // Show a "Please wait..." message before prompting for RFID scan.
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Scan RFID...");
      waitingForRFID = true;
      scanStartTime = millis();
    } else {
      lcd.clear();
      lcd.print("Out of stock!");
      delay(3000);
      lcd.clear();
      lcd.print("Press a button...");
    }
  } else {
    Serial.println("Failed to read stock");
  }
}

void checkRFIDScan() {
  if (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial())
    return;
    
  String rfidTag = "";
  for (byte i = 0; i < rfid.uid.size; i++) {
    rfidTag += String(rfid.uid.uidByte[i], HEX);
  }
  rfidTag.toUpperCase();
  lastRFID = rfidTag;
  Serial.print("Scanned RFID: ");
  Serial.println(rfidTag);
  
  String path = "/utilisateur/" + rfidTag + "/coins";
  if (Firebase.getInt(firebaseData, path)) {
    int coins = firebaseData.intData();
    Serial.print("User coins: ");
    Serial.println(coins);
    int cost = (buttonPressed == 1) ? COST_BUTTON_1 : COST_BUTTON_2;
    if (coins >= cost) {
      int newBalance = coins - cost;
      String product = (buttonPressed == 1) ? "PR01" : "PR02";
      
      // Display purchase details on the 4x20 LCD
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Please wait...");
      lcd.setCursor(0, 1);
      lcd.print("Product: " + product);
      lcd.setCursor(0, 2);
      lcd.print("Old Bal: " + String(coins));
      lcd.setCursor(0, 3);
      lcd.print("New Bal: " + String(newBalance));
      delay(2000);
      lcd.clear();
      lcd.setCursor(0, 1);
      lcd.print("Thx for saving");
       lcd.setCursor(0, 2);
      lcd.print("The world");
      
      // Update the user's balance and stock
      Firebase.setInt(firebaseData, path, newBalance);
      updateStock(buttonPressed);
      activateServo(buttonPressed);
    } else {
      lcd.clear();
      lcd.print("Not enough coins");
      delay(3000);
    }
  } else {
    lcd.clear();
    lcd.print("User not found");
    delay(3000);
  }
  lcd.clear();
  lcd.print("Press a button...");
  waitingForRFID = false;
}

void updateStock(int button) {
  String prodID = (button == 1) ? "PR01" : "PR02";
  String path = "/stock/" + prodID + "/product_stock";
  if (Firebase.getInt(firebaseData, path)) {
    int quantity = firebaseData.intData();
    Firebase.setInt(firebaseData, path, quantity - 1);
    Serial.print("Updated stock for ");
    Serial.print(prodID);
    Serial.print(": ");
    Serial.println(quantity - 1);
  } else {
    Serial.println("Failed to read stock for update");
  }
}

void activateServo(int button) {
  if (button == 1) {
    servo1.write(0);
    delay(1500);
    servo1.write(90);
  } else if (button == 2) {
    servo2.write(0);
    delay(1500);
    servo2.write(90);
  }
  Serial.println("Dispensing complete.");
}
