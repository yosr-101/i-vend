#include <WiFi.h>
#include <HTTPClient.h>
#include <SPI.h>
#include <MFRC522.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>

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

// WiFi Credentials
const char* ssid = "Phone";
const char* password = "chedichedi001";

// Strapi API Endpoints
// Endpoint to get user info (for verifying RFID and coin balance)
const char* api_url = "http://192.168.43.38:1337/api/utilisateurs?filters[rfid][$eq]=";
// Endpoint to update user balance (already working)
const char* update_balance_url = "http://192.168.43.38:1337/api/user/update-balance";
// Endpoint to update stock quantity (for decrementing product quantity)
const char* update_stock_url = "http://192.168.43.38:1337/api/stocks/update-quantity";

// Bearer Token for API Authorization (replace with your token)
String bearerToken = "02ed014f42e56a72c29d56104c75a973fc75283789ed3a0e60508881546e18987ab9947aba16c367d7069bcd93d30f8e84ac53c0ce5fa4ff0d607bb360452122ee9746dab0876bc674f4104744782db27ebd65f7afffe9fd8e1f35e101e59e0b870c37cb9652bb8f0d8214b3ae812a31adc150bddfcb430b8f7dc4e6b9b4c1c2";

// Cost Definitions
const int COST_BUTTON_1 = 100;
const int COST_BUTTON_2 = 200;

String lastRFID = "";
bool waitingForRFID = false;
unsigned long scanStartTime = 0;
int buttonPressed = 0; // Track which button was pressed
String selectedProduct = "";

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

  WiFi.begin(ssid, password);
  Serial.print("Connecting to WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(1000);
    Serial.print(".");
  }
  Serial.println("\nConnected to WiFi");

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
    selectedProduct = "P01";  // Product ID for Button 1
    checkStockBeforeScan(selectedProduct);
  } else if (digitalRead(BUTTON_2) == LOW) {
    buttonPressed = 2;
    selectedProduct = "F01";  // Product ID for Button 2
    checkStockBeforeScan(selectedProduct);
  }
}

void checkStockBeforeScan(String prodID) {
  HTTPClient http;
  // URL to check the current stock for the given product using pro_id
  String fullUrl = String("http://192.168.43.38:1337/api/stocks?filters[pro_id][$eq]=") + prodID;
  Serial.println("Checking stock: " + fullUrl);
  http.begin(fullUrl.c_str());
  int httpCode = http.GET();

  if (httpCode == 200) {
    String payload = http.getString();
    Serial.println("Stock response: " + payload);
    DynamicJsonDocument doc(1024);
    DeserializationError error = deserializeJson(doc, payload);

    if (error) {
      Serial.print("JSON parsing failed: ");
      Serial.println(error.f_str());
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Stock error!");
      delay(3000);
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Press a button...");
      http.end();
      return;
    }

    if (doc["data"].size() > 0) {
      int quantity = doc["data"][0]["Quantity"].as<int>(); // Ensure this matches your DB field name
      Serial.print("Stock quantity: ");
      Serial.println(quantity);
      if (quantity > 0) {
        // Stock available, now prompt for RFID scan.
        lcd.clear();
        lcd.setCursor(0, 0);
        lcd.print("Scan RFID...");
        waitingForRFID = true;
        scanStartTime = millis();
      } else {
        // No stock available
        lcd.clear();
        lcd.setCursor(0, 0);
        lcd.print("Product unavailable!");
        Serial.println("Product unavailable!");
        delay(3000);
        lcd.clear();
        lcd.setCursor(0, 0);
        lcd.print("Press a button...");
      }
    } else {
      Serial.println("Product not found in stock database.");
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Product not found!");
      delay(3000);
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Press a button...");
    }
  } else {
    Serial.print("Stock HTTP request failed: ");
    Serial.println(httpCode);
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Stock error!");
    delay(3000);
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Press a button...");
  }
  http.end();
}

void checkRFIDScan() {
  if (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial()) {
    return;
  }

  String rfidTag = "";
  for (byte i = 0; i < rfid.uid.size; i++) {
    rfidTag += String(rfid.uid.uidByte[i], HEX);
  }
  rfidTag.toUpperCase();

  // Prevent duplicate scans
  if (rfidTag == lastRFID) {
    Serial.println("Tag already scanned, skipping request.");
    return;
  }
  lastRFID = rfidTag;
  Serial.print("Scanned RFID: ");
  Serial.println(rfidTag);

  HTTPClient http;
  String fullUrl = String(api_url) + rfidTag;
  Serial.println(fullUrl);
  http.begin(fullUrl.c_str());
  int httpCode = http.GET();

  if (httpCode == 200) {
    String payload = http.getString();
    Serial.println("Response received!");
    DynamicJsonDocument doc(1024);
    DeserializationError error = deserializeJson(doc, payload);

    if (error) {
      Serial.print("JSON parsing failed: ");
      Serial.println(error.f_str());
      return;
    }

    if (doc["data"].size() > 0) {
      Serial.println("ID exists in database!");
      int coins = doc["data"][0]["coins"];
      Serial.print("Balance: ");
      Serial.println(coins);

      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Before: ");
      lcd.print(coins);

      int cost = (buttonPressed == 1) ? COST_BUTTON_1 : COST_BUTTON_2;

      if (coins >= cost) {
        int newBalance = coins - cost;
        lcd.setCursor(0, 1);
        lcd.print("After: ");
        lcd.print(newBalance);

        // Update the user's balance (this part is already working)
        updateUserBalance(rfidTag, newBalance);
        // Then update the stock: decrement the stock quantity by 1
        updateStock(selectedProduct);

        // Trigger servo based on button pressed
        if (buttonPressed == 1) {
          activateServo(servo1);
        } else if (buttonPressed == 2) {
          activateServo(servo2);
        }
      } else {
        lcd.setCursor(0, 1);
        lcd.print("Insufficient coins");
        Serial.println("Insufficient balance.");
      }
    } else {
      Serial.println("ID not found in database.");
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("ID not found!");
    }
  } else {
    Serial.print("HTTP request failed: ");
    Serial.println(httpCode);
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Server Error!");
  }

  http.end();
  delay(2000);

  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Press a button...");
  waitingForRFID = false;
  buttonPressed = 0; // Reset button state
}

// Updates the user's balance (already implemented)
void updateUserBalance(String rfidTag, int newBalance) {
  HTTPClient http;
  http.begin(update_balance_url);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("Authorization", "Bearer " + bearerToken);

  DynamicJsonDocument updateDoc(256);
  updateDoc["amount"] = newBalance;
  updateDoc["rfid"] = rfidTag;

  String jsonString;
  serializeJson(updateDoc, jsonString);
  Serial.println("Sending PUT request for balance: " + jsonString);

  int PUTCode = http.PUT(jsonString);
  String response = http.getString();
  Serial.print("Balance update response: ");
  Serial.println(response);

  if (PUTCode == 200) {
    Serial.println("Balance updated successfully.");
  } else {
    Serial.print("Failed to update balance, HTTP Code: ");
    Serial.println(PUTCode);
  }
  http.end();
}

// Updates the stock table by decrementing the quantity by 1.
// Note: The payload is now wrapped in "data" to meet Strapi's requirements.
void updateStock(String prodID) {
  HTTPClient http;
  http.begin(update_stock_url);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("Authorization", "Bearer " + bearerToken);

  // Wrap payload inside "data"
  DynamicJsonDocument doc(128);
  JsonObject root = doc.to<JsonObject>();
  JsonObject data = root.createNestedObject("data");
  data["pro_id"] = prodID;
  data["decrement"] = 1;

  String jsonString;
  serializeJson(doc, jsonString);
  Serial.println("Sending PUT request for stock: " + jsonString);

  int httpCode = http.PUT(jsonString);
  String response = http.getString();
  Serial.print("Stock update response: ");
  Serial.println(response);

  if (httpCode == 200) {
    Serial.println("Stock updated successfully.");
  } else {
    Serial.print("Failed to update stock, HTTP Code: ");
    Serial.println(httpCode);
  }
  http.end();
}

void activateServo(Servo &servo) {
  servo.write(0);       // Rotate to dispense
  delay(1500);          // Adjust dispensing time if needed
  servo.write(90);      // Return to neutral position
  Serial.println("Dispensing complete.");
}
