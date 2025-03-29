#include <WiFi.h>
#include <WebServer.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ESP32Servo.h>

// WiFi credentials (replace with your network details)
const char* ssid = "BLUENOTE_CAFE";
const char* password = "bluenote2025";

// Create a web server on port 80
WebServer server(80);

// Pin definitions and servo angles
#define SERVO_PIN 32      // GPIO for the servo motor
#define SERVO_MID 90      // Starting/reset position
#define SERVO_PLASTIC 0   // Position for plastic
#define SERVO_CAN 180     // Position for cans

Servo myServo;
LiquidCrystal_I2C lcd(0x27, 20, 4);  // LCD 4x20 with I2C address 0x27

// Connect to WiFi network
void connectWiFi() {
  WiFi.begin(ssid, password);
  Serial.print("Connecting to WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\nConnected to WiFi!");
  Serial.print("IP Address: ");
  Serial.println(WiFi.localIP());
}

// HTTP POST handler for /update
void handleUpdate() {
  // Check if we have a payload (plain text)
  if (server.hasArg("plain")) {
    String material = server.arg("plain");
    material.trim();

    // Display detected material on the LCD
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Detected: " + material);

    // Decide servo position based on payload
    if (material.equalsIgnoreCase("plastic")) {
      myServo.write(SERVO_PLASTIC);
      lcd.setCursor(0, 1);
      lcd.print("Sorting: Plastic");
    } else if (material.equalsIgnoreCase("can")) {
      myServo.write(SERVO_CAN);
      lcd.setCursor(0, 1);
      lcd.print("Sorting: Can");
    } else {
      lcd.setCursor(0, 1);
      lcd.print("Unknown Material");
    }

    // Respond to the HTTP client
    server.send(200, "text/plain", "Received: " + material);
    delay(2000);               // Allow time for the servo to move and display to update
    myServo.write(SERVO_MID);  // Reset servo to mid position
  } else {
    server.send(400, "text/plain", "No data received");
  }
}

void setup() {
  Serial.begin(115200);
  connectWiFi();

  // Initialize the servo and set to mid (90°)
  myServo.attach(SERVO_PIN);
  myServo.write(SERVO_MID);

  // Initialize the LCD
  lcd.init();
  lcd.backlight();
  lcd.setCursor(0, 0);
  lcd.print("Waiting for input...");

  // Set up the HTTP POST endpoint at "/update"
  server.on("/update", HTTP_POST, handleUpdate);
  server.begin();
}

void loop() {
  // Process incoming HTTP requests
  server.handleClient();
}
