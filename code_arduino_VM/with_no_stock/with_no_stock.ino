/*#include <WiFi.h>
#include <HTTPClient.h>
#include <SPI.h>
#include <MFRC522.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>

// Pin Definitions
#define SS_PIN 5
#define RST_PIN 27
#define BUTTON_1 25
#define BUTTON_2 26
#define SERVO1_PIN 32
#define SERVO2_PIN 33
#define LCD_ADDR 0x27

MFRC522 rfid(SS_PIN, RST_PIN);
WiFiClient client;
LiquidCrystal_I2C lcd(LCD_ADDR, 20, 4);
Servo servo1;
Servo servo2;

// WiFi Credentials
const char* ssid = "BLUENOTE_CAFE";
const char* password = "bluenote2025";

// Strapi API Endpoints
const char* api_utilisateurs_url = "http://192.168.100.60:1337/api/utilisateurs?filters[rfid][$eq]=";
const char* api_stock_url = "http://192.168.100.60:1337/api/stocks?filters[pro_id][$eq]=";

String bearerToken = "02ed014f42e56a72c29d56104c75a973fc75283789ed3a0e60508881546e18987ab9947aba16c367d7069bcd93d30f8e84ac53c0ce5fa4ff0d607bb360452122ee9746dab0876bc674f4104744782db27ebd65f7afffe9fd8e1f35e101e59e0b870c37cb9652bb8f0d8214b3ae812a31adc150bddfcb430b8f7dc4e6b9b4c1c2"; // **REPLACE WITH YOUR ACTUAL TOKEN**

// Cost Definitions
const int COST_BUTTON_1 = 100;
const int COST_BUTTON_2 = 200;

String lastRFID = "";
bool waitingForRFID = false;
unsigned long scanStartTime = 0;
int buttonPressed = 0;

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
    servo1.write(90);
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
        if (millis() - scanStartTime >= 8000) {
            Serial.println("Timeout: Returning to sleep mode.");
            resetDisplay();
            waitingForRFID = false;
        }
    }
}

void checkButtonPress() {
    if (digitalRead(BUTTON_1) == LOW) {
        buttonPressed = 1;
    } else if (digitalRead(BUTTON_2) == LOW) {
        buttonPressed = 2;
    } else {
        return;
    }

    Serial.println("Button Pressed!");
    if (buttonPressed != 0) { // Only proceed with RFID scan if a button was actually pressed
        lcd.clear();
        lcd.setCursor(0, 0);
        lcd.print("Scan RFID...");
        waitingForRFID = true;
        scanStartTime = millis();
    }

}

void updateStockQuantity() {
    HTTPClient http;
    String pro_id;
    int quantityChange = -1;

    if (buttonPressed == 1) {
        pro_id = "P01";
    } else if (buttonPressed == 2) {
        pro_id = "F01";
    } else {
        return;
    }

    String fullUrl = String(api_stock_url) + pro_id;
    Serial.println("Checking stock at: " + fullUrl);

    http.begin(fullUrl.c_str());
    int httpCode = http.GET();

    if (httpCode == 200) {
        String payload = http.getString();
        DynamicJsonDocument doc(1024);
        DeserializationError error = deserializeJson(doc, payload);

        if (error) {
            Serial.print("JSON parsing failed: ");
            Serial.println(error.f_str());
            return;
        }

        if (doc["data"].size() > 0) {
            int stockId = doc["data"][0]["id"];
            int currentQuantity = doc["data"][0]["quantity"];

            if (currentQuantity > 0) {
                int newQuantity = currentQuantity + quantityChange;

                String updateStockUrl = "http://192.168.100.60:1337/api/stocks/" + String(stockId);
                http.begin(updateStockUrl);
                http.addHeader("Content-Type", "application/json");
                http.addHeader("Authorization", "Bearer " + bearerToken);

                DynamicJsonDocument updateDoc(256);
                updateDoc["data"]["quantity"] = newQuantity;

                String jsonString;
                serializeJson(updateDoc, jsonString);
                Serial.println("Updating stock with: " + jsonString);

                int patchCode = http.PATCH(jsonString);
                String updateResponse = http.getString();

                Serial.print("Stock update response: ");
                Serial.println(updateResponse);
                Serial.print("Stock update code: ");
                Serial.println(patchCode);

                if (patchCode == 200) {
                    Serial.println("Stock updated successfully.");
                } else {
                    Serial.println("Stock update failed.");
                    // Display error on LCD
                    lcd.clear();
                    lcd.setCursor(0, 0);
                    lcd.print("Stock update failed");
                    delay(2000);
                    resetDisplay();
                }

            } else {
                Serial.println("Not enough stock!");
                lcd.clear();
                lcd.setCursor(0, 0);
                lcd.print("Out of Stock!");
                delay(2000);
                resetDisplay();
            }

        } else {
            Serial.println("Product ID not found in stock.");
            lcd.clear();
            lcd.setCursor(0, 0);
            lcd.print("Product not found");
            delay(2000);
            resetDisplay();
        }

    } else {
        Serial.print("HTTP request failed: ");
        Serial.println(httpCode);
        lcd.clear();
        lcd.setCursor(0, 0);
        lcd.print("HTTP Error");
        delay(2000);
        resetDisplay();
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

    if (rfidTag == lastRFID) {
        Serial.println("Tag already scanned, skipping request.");
        return;
    }

    lastRFID = rfidTag;
    Serial.print("Scanned RFID: ");
    Serial.println(rfidTag);

    HTTPClient http;
    String fullUrl = String(api_utilisateurs_url) + rfidTag;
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

                updateUserBalance(rfidTag, newBalance);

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
            Serial.println("ID does NOT exist in database.");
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

void updateUserBalance(String rfidTag, int newBalance) {
    HTTPClient http;
    
    // Strapi update URL (endpoint for updating balance)
    String updateUrl = "http://192.168.100.60:1337/api/user/update-balance";
    Serial.println("Updating balance at: " + updateUrl);
    
    http.begin(updateUrl);
    http.addHeader("Content-Type", "application/json");
    http.addHeader("Authorization", "Bearer " + bearerToken);

    // Create JSON payload in the desired format:
    // {"amount": newBalance, "rfid": rfidTag}
    DynamicJsonDocument updateDoc(256);
    updateDoc["amount"] = newBalance;
    updateDoc["rfid"] = rfidTag;

    String jsonString;
    serializeJson(updateDoc, jsonString);
    Serial.println("Sending PUT request: " + jsonString);

    // Send PUT request
    int PUTCode = http.PUT(jsonString);
    String response = http.getString();
    Serial.print("Strapi response: ");
    Serial.println(response);

    if (PUTCode == 200) {
        Serial.println("Database updated successfully.");
    } else {
        Serial.print("Failed to update database, HTTP Code: ");
        Serial.println(PUTCode);
    }
    
    http.end();
}

void activateServo(Servo& servo) {
    servo.write(0);       // Rotate to dispense
    delay(1500);          // Adjust as needed
    servo.write(90);      // Stop servo
    Serial.println("Dispensing complete.");
    updateStockQuantity(); // Update stock immediately after button press
}
*/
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
const char* ssid = "BLUENOTE_CAFE";
const char* password = "bluenote2025";

// Strapi API Endpoints
const char* api_url = "http://192.168.100.60:1337/api/utilisateurs?filters[rfid][$eq]=";
const char* stock_api_url = "http://192.168.100.60:1337/api/stocks?filters[pro_id][$eq]=";

String bearerToken = "02ed014f42e56a72c29d56104c75a973fc75283789ed3a0e60508881546e18987ab9947aba16c367d7069bcd93d30f8e84ac53c0ce5fa4ff0d607bb360452122ee9746dab0876bc674f4104744782db27ebd65f7afffe9fd8e1f35e101e59e0b870c37cb9652bb8f0d8214b3ae812a31adc150bddfcb430b8f7dc4e6b9b4c1c2";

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
        if (millis() - scanStartTime >= 8000) { // 8 seconds timeout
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
        checkStockBeforeScan("P01");  // Check stock for Product ID "P01"
    } else if (digitalRead(BUTTON_2) == LOW) {
        buttonPressed = 2;
        checkStockBeforeScan("F01");  // Check stock for Product ID "F01"
    } else {
        return;
    }
}

void checkStockBeforeScan(String prodID) {
    HTTPClient http;
    String stockUrl = String(stock_api_url) + prodID;
    Serial.println("Checking stock at: " + stockUrl);
    
    http.begin(stockUrl);
    int httpCode = http.GET();

    if (httpCode == 200) {
        String payload = http.getString();
        Serial.println("Stock Response: " + payload);

        DynamicJsonDocument doc(512);
        DeserializationError error = deserializeJson(doc, payload);

        if (error) {
            Serial.print("JSON parsing failed: ");
            Serial.println(error.f_str());
            return;
        }

        if (doc["data"].size() > 0) {
            int quantity = doc["data"][0]["Quantity"];
            Serial.print("Stock Quantity: ");
            Serial.println(quantity);

            if (quantity > 0) {
                Serial.println("Stock is available. Proceeding...");
                lcd.clear();
                lcd.setCursor(0, 0);
                lcd.print("Scan RFID...");
                waitingForRFID = true;
                scanStartTime = millis();
            } else {
                Serial.println("Product is out of stock!");
                lcd.clear();
                lcd.setCursor(0, 0);
                lcd.print("Product unavailable!");
                delay(2000);
                lcd.clear();
                lcd.setCursor(0, 0);
                lcd.print("Press a button...");
            }
        } else {
            Serial.println("Product ID not found in database!");
        }
    } else {
        Serial.print("HTTP request failed: ");
        Serial.println(httpCode);
        lcd.clear();
        lcd.setCursor(0, 0);
        lcd.print("Stock Check Error!");
        delay(2000);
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

    if (rfidTag == lastRFID) {
        Serial.println("Tag already scanned, skipping request.");
        return;
    }

    lastRFID = rfidTag;
    Serial.print("Scanned RFID: ");
    Serial.println(rfidTag);

    // Check user balance and update stock here (same as previous implementation)
}

void updateUserBalance(String rfidTag, int newBalance) {
    HTTPClient http;
    String updateUrl = "http://192.168.100.60:1337/api/user/update-balance";
    Serial.println("Updating balance at: " + updateUrl);
    
    http.begin(updateUrl);
    http.addHeader("Content-Type", "application/json");
    http.addHeader("Authorization", "Bearer " + bearerToken);

    DynamicJsonDocument updateDoc(256);
    updateDoc["amount"] = newBalance;
    updateDoc["rfid"] = rfidTag;

    String jsonString;
    serializeJson(updateDoc, jsonString);
    Serial.println("Sending PUT request: " + jsonString);

    int PUTCode = http.PUT(jsonString);
    String response = http.getString();
    Serial.print("Strapi response: ");
    Serial.println(response);

    if (PUTCode == 200) {
        Serial.println("Database updated successfully.");
    } else {
        Serial.print("Failed to update database, HTTP Code: ");
        Serial.println(PUTCode);
    }
    
    http.end();
}

void activateServo(Servo& servo) {
    servo.write(0);       // Rotate to dispense
    delay(1500);          // Adjust as needed
    servo.write(90);      // Stop servo
    Serial.println("Dispensing complete.");
}
