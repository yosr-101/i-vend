#include <WiFi.h>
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

// Strapi API Endpoint (Base URL)
const char* api_url = "http://192.168.100.214:1337/api/utilisateurs";

String lastRFID = "";
bool waitingForRFID = false;
unsigned long scanStartTime = 0;
int buttonPressed = 0;

// Cost Definitions
const int COST_BUTTON_1 = 100;
const int COST_BUTTON_2 = 200;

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
    String getUrl = String(api_url) + "?filters[rfid][$eq]=" + rfidTag;
    Serial.println("GET Request URL: " + getUrl);
    http.begin(getUrl.c_str());
    int httpCode = http.GET();

    if (httpCode == 200) {
        String payload = http.getString();
        Serial.println("GET Response: " + payload);

        DynamicJsonDocument doc(1024);
        DeserializationError error = deserializeJson(doc, payload);

        if (error) {
            Serial.print("JSON parsing failed: ");
            Serial.println(error.f_str());
            return;
        }

        if (doc["data"].size() > 0) {
            int coins = doc["data"][0]["attributes"]["coins"]; // Accessing "attributes"
            int userId = doc["data"][0]["id"]; // Get the user ID

            Serial.print("Balance: ");
            Serial.println(coins);

            lcd.clear();
            lcd.setCursor(0, 0);
            lcd.print("Before: ");
            lcd.print(coins);

            int cost = (buttonPressed == 1) ? COST_BUTTON_1 : COST_BUTTON_2;

            if (coins >= cost) {
                coins -= cost;

                lcd.setCursor(0, 1);
                lcd.print("After: ");
                lcd.print(coins);

                String patchUrl = String(api_url) + "/" + String(userId);
                Serial.println("PATCH Request URL: " + patchUrl);
                http.begin(patchUrl.c_str());
                http.addHeader("Content-Type", "application/json");

                DynamicJsonDocument updateDoc(256);
                updateDoc["data"]["coins"] = coins; // Update within "data"

                String jsonString;
                serializeJson(updateDoc, jsonString);

                Serial.println("PATCH Request Body: " + jsonString); // Print JSON payload

                int patchCode = http.PATCH(jsonString);
                if (patchCode == 200) {
                    Serial.println("Database updated successfully.");
                } else {
                    Serial.print("Failed to update database: ");
                    Serial.println(patchCode);
                    Serial.println("PATCH Response: " + http.getString()); // Print Strapi error
                }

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
        Serial.print("HTTP GET request failed: ");
        Serial.println(httpCode);
        Serial.println("GET Response: " + http.getString()); // Print Strapi error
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
    buttonPressed = 0;
}

void activateServo(Servo& servo) {
    servo.write(0);
    delay(1500);
    servo.write(90);
    Serial.println("Dispensing complete.");
}