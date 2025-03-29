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
#define SERVO1_PIN 33 // Servo 1 (9g)
#define SERVO2_PIN 32 // Servo 2 (12kg)
#define LCD_ADDR 0x27 // I2C address of the LCD

MFRC522 rfid(SS_PIN, RST_PIN);
WiFiClient client;
LiquidCrystal_I2C lcd(LCD_ADDR, 20, 4);
Servo servo1;
Servo servo2;

// WiFi Credentials
const char* ssid = "BLUENOTE_CAFE";
const char* password = "bluenote2025";

// Strapi API Endpoint
const char* api_url = "http://192.168.100.214:1337/api/utilisateurs?filters[rfid][$eq]=";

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
            lcd.print("Balance: ");
            lcd.setCursor(9, 0);
            lcd.print(coins);

            // Trigger servo based on button pressed
            if (buttonPressed == 1) {
                activateServo(servo1);
            } else if (buttonPressed == 2) {
                activateServo(servo2);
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

void activateServo(Servo& servo) {
    servo.write(0);       // Rotate to dispense
    delay(1500);          // Adjust as needed
    servo.write(90);      // Stop servo
    Serial.println("Dispensing complete.");
}
