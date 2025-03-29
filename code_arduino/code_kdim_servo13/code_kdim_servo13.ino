#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

// ESP32 Pin assignments
#define SDA_PIN 21
#define SCL_PIN 22
#define SERVO_PIN 19
#define SERVO_PIN_DOOR 18
#define IR_SENSOR_PIN 17
#define LED_PIN 27

// WiFi credentials
const char* ssid = "YOSR";
const char* password = "123456789";

// Web server
WebServer server(80);

// Servo objects
Servo servoBucket;
Servo servoDoor;

// 4x20 LCD display
LiquidCrystal_I2C lcd(0x27, 20, 4);

// Variables to track state and counts
String previousPayload = "";
int consecutiveSameReadings = 0;
int batteryCount = 0;
int IRCount = 0;
bool bucketFull = false;

void connectWiFi() {
  WiFi.begin(ssid, password);
  while (WiFi.status() != WL_CONNECTED) {
    delay(1000);
    Serial.println("Connecting to WiFi...");
  }
  Serial.println("Connected to WiFi!");
  Serial.println("IP Address: " + WiFi.localIP().toString());
}

void checkBucketFull() {
  if (digitalRead(IR_SENSOR_PIN) == LOW) {
    digitalWrite(LED_PIN, HIGH);
    bucketFull = true;
  } else {
    digitalWrite(LED_PIN, LOW);
    bucketFull = false;
  }
}

void handleUpdate() {
  if (server.hasArg("plain")) {
    String payload = server.arg("plain");

    if (payload != previousPayload) {
      consecutiveSameReadings = 0;
      previousPayload = payload;

      if (payload.indexOf("0 none") >= 0) {
        Serial.println("Nothing detected");
        servoDoor.write(90);
      } 
      else if (payload.indexOf("1 IR") >= 0) {
        servoBucket.write(0);       // Adjust angle if needed for 13kg servo
        servoDoor.write(35);
        Serial.println("IR detected - Servo to 0°");
        IRCount++;
        Serial.printf("IR count: %d\n", IRCount);
      } 
      else if (payload.indexOf("2 battery") >= 0) {
        servoBucket.write(180);     // Adjust angle if needed for 13kg servo
        servoDoor.write(35);
        Serial.println("Battery detected - Servo to 180°");
        batteryCount++;
        Serial.printf("Battery count: %d\n", batteryCount);
      } 
      else {
        servoBucket.write(90);
        servoDoor.write(35);
        Serial.println("Misc item detected - Servo to 90°");
      }
    } 
    else {
      consecutiveSameReadings++;
      if (consecutiveSameReadings >= 5) {
        // Handle repeated payloads if needed
        consecutiveSameReadings = 0;
      }
    }

    server.send(200, "text/plain", "Data received");
  } else {
    server.send(400, "text/plain", "No data received");
  }
}

void setup() {
  Serial.begin(115200);
  connectWiFi();

  servoBucket.attach(SERVO_PIN);
  servoDoor.attach(SERVO_PIN_DOOR);

  pinMode(IR_SENSOR_PIN, INPUT);
  pinMode(LED_PIN, OUTPUT);

  Wire.begin(SDA_PIN, SCL_PIN);
  lcd.init();
  lcd.backlight();
  lcd.clear();

  server.on("/update", HTTP_POST, handleUpdate);
  server.begin();
}

void loop() {
  server.handleClient();
  checkBucketFull();

  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Wi-Fi connection lost, reconnecting...");
    connectWiFi();
  }

  lcd.clear();
  if (bucketFull) {
    lcd.setCursor(0, 0);
    lcd.print("!!! BUCKET FULL !!!");
    lcd.setCursor(0, 1);
    lcd.print("Empty to continue.");
  } 
  else {
    lcd.setCursor(0, 0);
    lcd.print("IR Count    : ");
    lcd.print(IRCount);
    
    lcd.setCursor(0, 1);
    lcd.print("Battery Cnt : ");
    lcd.print(batteryCount);
    
    lcd.setCursor(0, 2);
    lcd.print("Wi-Fi: ");
    lcd.print(WiFi.isConnected() ? "Connected" : "Reconnecting");
    
    lcd.setCursor(0, 3);
    lcd.print("IP: ");
    lcd.print(WiFi.localIP());
  }

  delay(500);  // Slow down LCD refresh
}
