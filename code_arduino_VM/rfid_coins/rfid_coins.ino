#include <WiFi.h>
#include <HTTPClient.h>
#include <SPI.h>
#include <MFRC522.h>
#include <ArduinoJson.h>

#define SS_PIN 5      // SDA pin of RFID module
#define RST_PIN 22    // Reset pin

MFRC522 rfid(SS_PIN, RST_PIN);
WiFiClient client;

// WiFi Credentials
const char* ssid = "BLUENOTE_CAFE";
const char* password = "bluenote2025";

// Strapi API Endpoint
const char* api_url = "http://192.168.100.214:1337/api/utilisateurs?filters[rfid][$eq]=";

// Store last scanned RFID tag
String lastRFID = "";

void setup() {
    Serial.begin(115200);
    SPI.begin();
    rfid.PCD_Init();

    // Connect to WiFi
    WiFi.begin(ssid, password);
    Serial.print("Connecting to WiFi");
    while (WiFi.status() != WL_CONNECTED) {
        delay(1000);
        Serial.print(".");
    }
    Serial.println("\nConnected to WiFi");
}

void loop() {
    if (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial()) {
        return;
    }

    // Read RFID tag UID
    String rfidTag = "";
    for (byte i = 0; i < rfid.uid.size; i++) {
        rfidTag += String(rfid.uid.uidByte[i], HEX);
    }
    rfidTag.toUpperCase();

    // Check if the tag is already stored to avoid multiple requests
    if (rfidTag == lastRFID) {
        Serial.println("Tag already scanned, skipping request.");
        return;
    }

    lastRFID = rfidTag; // Store the scanned tag

    Serial.print("Scanned RFID: ");
    Serial.println(rfidTag);

    // Make HTTP request to Strapi
    HTTPClient http;
    String fullUrl = String(api_url) + rfidTag;
    Serial.println(fullUrl);
    http.begin(fullUrl.c_str());
    int httpCode = http.GET();

    if (httpCode == 200) {
        String payload = http.getString();
        Serial.println("Response received!");  // More informative message

        // Parse JSON response
        DynamicJsonDocument doc(1024);
        DeserializationError error = deserializeJson(doc, payload);

        if (error) {
            Serial.print("JSON parsing failed: ");
            Serial.println(error.f_str());
            return; // Exit if JSON parsing fails
        }

        if (doc["data"].size() > 0) { //  <--- Crucial check: Is the data array empty?
            Serial.println("ID exists in database!");
            int coins = doc["data"][0]["coins"]; // Accessing "coins" inside "attributes"
            Serial.print("Balance: ");
            Serial.println(coins);
        } else {
            Serial.println("ID does NOT exist in database."); // Correct message
        }

    } else {
        Serial.print("HTTP request failed: ");
        Serial.println(httpCode);
    }

    http.end();
    delay(2000); // Small delay before next scan
}