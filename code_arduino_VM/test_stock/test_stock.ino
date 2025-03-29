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
// This is for reading user coins: /api/utilisateurs?filters[rfid][$eq]=...
const char* api_utilisateurs_url = "http://192.168.100.60:1337/api/utilisateurs?filters[rfid][$eq]=";

// This is for reading/updating the stock: /api/stocks?filters[pro_id][$eq]=...
const char* api_stock_url = "http://192.168.100.60:1337/api/stocks?filters[pro_id][$eq]=";

// Endpoint for updating user coins
// (Your Strapi controller "updateBalance" is presumably at /api/user/update-balance)
const char* api_update_balance_url = "http://192.168.100.60:1337/api/user/update-balance";

// Bearer token for Strapi (make sure this token has permission to read & write)
String bearerToken = "02ed014f42e56a72c29d56104c75a973fc75283789ed3a0e60508881546e18987ab9947aba16c367d7069bcd93d30f8e84ac53c0ce5fa4ff0d607bb360452122ee9746dab0876bc674f4104744782db27ebd65f7afffe9fd8e1f35e101e59e0b870c37cb9652bb8f0d8214b3ae812a31adc150bddfcb430b8f7dc4e6b9b4c1c2";

// Cost Definitions
const int COST_BUTTON_1 = 100;
const int COST_BUTTON_2 = 200;

// Global State
String lastRFID = "";
bool waitingForRFID = false;
unsigned long scanStartTime = 0;
int buttonPressed = 0;

// Forward declarations
void resetDisplay();
void checkButtonPress();
void checkRFIDScan();
bool isProductAvailable(String pro_id);
void updateUserBalance(String rfidTag, int newBalance);
void updateStockQuantity();
void activateServo(Servo& servo);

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

    lcd.setCursor(0, 0);
    lcd.print("Press a button...");
}

void loop() {
    if (!waitingForRFID) {
        checkButtonPress();
    } else {
        checkRFIDScan();
        if (millis() - scanStartTime >= 8000) { // 8 seconds timeout
            Serial.println("Timeout: Returning to main menu.");
            resetDisplay();
        }
    }
}

/**
 * Resets the LCD to prompt for button press again
 */
void resetDisplay() {
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Press a button...");
    waitingForRFID = false;
    buttonPressed = 0;
}

/**
 * Checks if either button is pressed.
 */
void checkButtonPress() {
    if (digitalRead(BUTTON_1) == LOW) {
        buttonPressed = 1;
    } else if (digitalRead(BUTTON_2) == LOW) {
        buttonPressed = 2;
    } else {
        return;
    }

    Serial.println("Button Pressed!");
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Scan RFID...");
    waitingForRFID = true;
    scanStartTime = millis();
}

/**
 * Checks if product is available by reading from the stocks endpoint.
 * Fix: parse "attributes.quantity" for Strapi v5
 */
bool isProductAvailable(String pro_id) {
    HTTPClient http;
    String fullUrl = String(api_stock_url) + pro_id;
    Serial.println("Checking stock availability at: " + fullUrl);

    http.begin(fullUrl.c_str());
    // Must include the bearer token or we get 403
    http.addHeader("Authorization", "Bearer " + bearerToken);

    int httpCode = http.GET();
    if (httpCode == 200) {
        String payload = http.getString();
        http.end();

        DynamicJsonDocument doc(2048);
        DeserializationError error = deserializeJson(doc, payload);
        if (error) {
            Serial.print("JSON parsing failed: ");
            Serial.println(error.f_str());
            return false;
        }

        // Strapi v5 structure: data -> [0] -> attributes -> quantity
        if (!doc["data"].isNull() && doc["data"].size() > 0) {
            int currentQuantity = doc["data"][0]["attributes"]["quantity"];
            Serial.print("currentQuantity for ");
            Serial.print(pro_id);
            Serial.print(": ");
            Serial.println(currentQuantity);

            if (currentQuantity > 0) {
                return true;
            } else {
                Serial.println("Not enough stock!");
                lcd.clear();
                lcd.setCursor(0, 0);
                lcd.print("Out of Stock!");
                delay(2000);
                resetDisplay();
                return false;
            }
        } else {
            Serial.println("Product ID not found in stock.");
            lcd.clear();
            lcd.setCursor(0, 0);
            lcd.print("Prod not found");
            delay(2000);
            resetDisplay();
            return false;
        }
    } else {
        Serial.print("HTTP request failed: ");
        Serial.println(httpCode);
        lcd.clear();
        lcd.setCursor(0, 0);
        lcd.print("HTTP Error");
        delay(2000);
        resetDisplay();
        http.end();
        return false;
    }
}

/**
 * RFID scanning logic: checks user balance, product availability, etc.
 */
void checkRFIDScan() {
    if (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial()) {
        return;
    }

    String rfidTag;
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

    // Query user info
    HTTPClient http;
    String fullUrl = String(api_utilisateurs_url) + rfidTag;
    Serial.println(fullUrl);
    http.begin(fullUrl.c_str());
    http.addHeader("Authorization", "Bearer " + bearerToken);

    int httpCode = http.GET();
    if (httpCode == 200) {
        String payload = http.getString();
        Serial.println("Response received!");
        http.end();

        DynamicJsonDocument doc(2048);
        DeserializationError error = deserializeJson(doc, payload);
        if (error) {
            Serial.print("JSON parsing failed: ");
            Serial.println(error.f_str());
            return;
        }

        if (!doc["data"].isNull() && doc["data"].size() > 0) {
            Serial.println("ID exists in database!");
            // For Strapi v5: data[0].attributes.coins
            int coins = doc["data"][0]["attributes"]["coins"];
            Serial.print("Balance: ");
            Serial.println(coins);

            lcd.clear();
            lcd.setCursor(0, 0);
            lcd.print("Before: ");
            lcd.print(coins);

            int cost = (buttonPressed == 1) ? 100 : 200; // or COST_BUTTON_1, COST_BUTTON_2
            if (coins >= cost) {
                // Check product availability first
                String pro_id = (buttonPressed == 1) ? "P001" : "F001";
                if (!isProductAvailable(pro_id)) {
                    Serial.println("Product not available, purchase aborted.");
                    return;
                }

                int newBalance = coins - cost;
                lcd.setCursor(0, 1);
                lcd.print("After: ");
                lcd.print(newBalance);

                // Update user coins
                updateUserBalance(rfidTag, newBalance);

                // Dispense product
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
        http.end();
    }

    delay(2000);
    resetDisplay();
}

/**
 * Tells Strapi to update user coins.
 * Expects a route: POST or PUT /api/user/update-balance
 * { "amount": newBalance, "rfid": rfidTag }
 */
void updateUserBalance(String rfidTag, int newBalance) {
    HTTPClient http;
    Serial.println("Updating balance at: " + String(api_update_balance_url));
    
    http.begin(api_update_balance_url);
    http.addHeader("Content-Type", "application/json");
    http.addHeader("Authorization", "Bearer " + bearerToken);

    DynamicJsonDocument updateDoc(256);
    updateDoc["amount"] = newBalance;
    updateDoc["rfid"] = rfidTag;

    String jsonString;
    serializeJson(updateDoc, jsonString);
    Serial.println("Sending PUT request: " + jsonString);

    int httpCode = http.PUT(jsonString);
    String response = http.getString();
    http.end();

    Serial.print("Strapi response: ");
    Serial.println(response);

    if (httpCode == 200) {
        Serial.println("Database updated successfully.");
    } else {
        Serial.print("Failed to update database, HTTP Code: ");
        Serial.println(httpCode);
    }
}

/**
 * Decrements stock by 1 after dispensing. (Patch or put for /api/stocks/{id})
 * Fix: parse doc["data"][0]["attributes"]["quantity"] and doc["data"][0]["id"] for Strapi v5
 */
void updateStockQuantity() {
    HTTPClient http;
    String pro_id;
    if (buttonPressed == 1) {
        pro_id = "P001";
    } else if (buttonPressed == 2) {
        pro_id = "F001";
    } else {
        return;
    }

    String fullUrl = String(api_stock_url) + pro_id;
    Serial.println("Checking stock at: " + fullUrl);

    http.begin(fullUrl.c_str());
    http.addHeader("Authorization", "Bearer " + bearerToken);

    int httpCode = http.GET();
    if (httpCode == 200) {
        String payload = http.getString();
        http.end();

        DynamicJsonDocument doc(2048);
        DeserializationError error = deserializeJson(doc, payload);
        if (error) {
            Serial.print("JSON parsing failed: ");
            Serial.println(error.f_str());
            return;
        }

        if (!doc["data"].isNull() && doc["data"].size() > 0) {
            int stockId = doc["data"][0]["id"];
            int currentQuantity = doc["data"][0]["attributes"]["quantity"];
            Serial.print("Current stock for ");
            Serial.print(pro_id);
            Serial.print(": ");
            Serial.println(currentQuantity);

            if (currentQuantity > 0) {
                int newQuantity = currentQuantity - 1;

                // For v5: PATCH /api/stocks/{id} with JSON body { "data": { "quantity": newQuantity } }
                String updateStockUrl = "http://192.168.100.60:1337/api/stocks/" + String(stockId);
                HTTPClient patchClient;
                patchClient.begin(updateStockUrl);
                patchClient.addHeader("Content-Type", "application/json");
                patchClient.addHeader("Authorization", "Bearer " + bearerToken);

                DynamicJsonDocument updateDoc(256);
                updateDoc["data"]["quantity"] = newQuantity;

                String jsonString;
                serializeJson(updateDoc, jsonString);
                Serial.println("Updating stock with: " + jsonString);

                int patchCode = patchClient.PATCH(jsonString);
                String updateResponse = patchClient.getString();
                patchClient.end();

                Serial.print("Stock update response: ");
                Serial.println(updateResponse);
                Serial.print("Stock update code: ");
                Serial.println(patchCode);

                if (patchCode == 200) {
                    Serial.println("Stock updated successfully.");
                } else {
                    Serial.println("Stock update failed.");
                    lcd.clear();
                    lcd.setCursor(0, 0);
                    lcd.print("Stock update fail");
                    delay(2000);
                    resetDisplay();
                }
            } else {
                Serial.println("Stock is 0, can't decrement further!");
                lcd.clear();
                lcd.setCursor(0, 0);
                lcd.print("Out of Stock!");
                delay(2000);
                resetDisplay();
            }
        } else {
            Serial.println("Product ID not found in stock data.");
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
        http.end();
    }
}

/**
 * Dispense product: rotate servo, minus stock
 */
void activateServo(Servo& servo) {
    servo.write(0);    // Rotate to dispense
    delay(1500);       // Adjust as needed
    servo.write(90);   // Stop servo
    Serial.println("Dispensing complete.");
    updateStockQuantity(); // minus 1 from stock
}
