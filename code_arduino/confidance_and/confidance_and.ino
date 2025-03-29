#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

// ESP32 Pin assignment for I2C
#define SDA_PIN 21
#define SCL_PIN 22

#define SERVO_PIN 32
Servo servoBucket;

#define SERVO_PIN_DOOR 35
Servo servoDoor;

const char* ssid = "YOSR";
const char* password = "123456789";

WebServer server(80);  // Create a web server on port 80

// IR Sensor and LED configuration
const int irBB = 26;

const int RledPin = 27;



int batteryCount = 0;
int IRCount = 0;

bool bucketFull = false;  // To track if the bucket is full

String previousPayload = "";  // To store the previous payload

// Initialize the LCD with the I2C address and size (16x2 or 20x4)
LiquidCrystal_I2C lcd(0x27, 16, 2);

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
  if (digitalRead(irBB) == LOW) {
    digitalWrite(RledPin, HIGH);
    bucketFull = true;
  } else {
    digitalWrite(RledPin, LOW);
    bucketFull = false;
  }
}

void handleUpdate() {
  if (server.hasArg("plain")) {  // Check if data is sent as plain text
    String payload = server.arg("plain");

    if (payload != previousPayload) {
      previousPayload = payload;

      int confidenceIndex = payload.indexOf("confidence:");
      float confidence = 0.0;
      if (confidenceIndex >= 0) {
        confidence = payload.substring(confidenceIndex + 11).toFloat();
        Serial.printf("Confidence: %.2f\n", confidence);
      }

      if (payload.indexOf("0 none") >= 0) {
        Serial.println("Nothing is detected");
        servoDoor.write(90);
        
      } 
      else if (payload.indexOf("1 IR") >= 0 && confidence >= 0.7) {
        servoBucket.write(0);
        servoDoor.write(35);
        Serial.println("IR is detected with high confidence. Bucket motor going to 0 degrees");
        IRCount++;
        Serial.printf("IR count: %d\n", IRCount);
      } 
      else if (payload.indexOf("2 battery") >= 0 && confidence >= 0.7) {
        servoBucket.write(180); 
        servoDoor.write(35);
        Serial.println("Battery is detected with high confidence. Bucket motor going to 180 degrees");
        batteryCount++;
        Serial.printf("Battery count: %d\n", batteryCount);
      } 
      else {
        Serial.println("Item detected with low confidence or miscellaneous item. Bucket motor going to 90 degrees");
        servoBucket.write(90);
        servoDoor.write(35);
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

  // Initialize IR sensors and LED
  pinMode(irBB, INPUT);
  pinMode(RledPin, OUTPUT);
  

  // Initialize the LCD display
  Wire.begin(SDA_PIN, SCL_PIN);
  lcd.init();
  lcd.backlight();
  lcd.clear();

  // Define the endpoint and associate it with a handler
  server.on("/update", HTTP_POST, handleUpdate);

  // Start the server
  server.begin();
}

void loop() {
  server.handleClient();  // Handle incoming client requests
 
  checkBucketFull();
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Wi-Fi connection lost, reconnecting...");
    connectWiFi();
  }

  // Update LCD display with the total counts
 // lcd.clear();
  if (bucketFull) {
    lcd.setCursor(0, 0);
    lcd.print("                     ");
    lcd.setCursor(0, 1);
    lcd.print("Bucket Full!");
  } else {
    lcd.setCursor(0, 0);
    lcd.print("IR : ");
    lcd.print(IRCount);

    lcd.setCursor(0, 1);
    lcd.print("Battery: ");
    lcd.print(batteryCount);
    lcd.print("                 ");
  }
}
