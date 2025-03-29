#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>
// Include the LiquidCrystal_I2C library
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

// ESP32 Pin assignment for I2C
#define SDA_PIN 21
#define SCL_PIN 22

#define SERVO_PIN 32 
Servo servoBucket;

#define SERVO_PIN_DOOR 33
Servo servoDoor;

const char* ssid = "YOSR";
const char* password = "123456789";

WebServer server(80);  // Create a web server on port 80

// IR Sensor and LED configuration
const int irBB = 26;
//const int irLed = 26;
//const int irMis = 27;

const int GledPin = 25;
const int RledPin = 27;

unsigned long gLedOnTime = 0;  //to store the time the LED is on
const unsigned long gLedTimeout = 5000;  //to compare

int filCount = 0;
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

void turnOnGreenLED() {
  digitalWrite(GledPin, HIGH);
  gLedOnTime = millis(); 
}

void moveServo(int angle) {
  servoBucket.write(angle);
}

void checkBucketFull() {
  if (digitalRead(irBB) == LOW) {
    digitalWrite(RledPin, HIGH);
    bucketFull = true;
    //Serial.println("One or more containers are full!");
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

      if (payload.indexOf("0 none") >= 0) {
        Serial.println("nothing is detected");
        servoDoor.write(90);
        digitalWrite(GledPin, LOW);
      } 
      else if (payload.indexOf("1 IR") >= 0) {
        moveServo(0);
        servoDoor.write(180);
        turnOnGreenLED();
        Serial.println("IR is detected bucket's motor going 0 degrees");
        IRCount++;
        Serial.printf("IR count: %d\n", IRCount);
      } 
      else if (payload.indexOf("2 fil") >= 0) {
        moveServo(180); 
        servoDoor.write(180);
        turnOnGreenLED();
        Serial.println("fil is detected bucket's motor going 180 degrees");
        filCount++;
        Serial.printf("fil count: %d\n", filCount);
      }
      else{
        moveServo(90);  
        servoDoor.write(180);
        turnOnGreenLED();
        Serial.println("miscellaneous item is detected bucket's motor going 90 degrees");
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
  //pinMode(irLed, INPUT);
  //pinMode(irMis, INPUT);
  pinMode(RledPin, OUTPUT);
  pinMode(GledPin, OUTPUT);

  // Initialize the LCD display
  Wire.begin(SDA_PIN, SCL_PIN);
  lcd.init();
  lcd.backlight();
  lcd.clear();
  //lcd.print("System Ready");

  // Define the endpoint and associate it with a handler
  server.on("/update", HTTP_POST, handleUpdate);

  // Start the server
  server.begin();
}

void loop() {
  server.handleClient();  // Handle incoming client requests
  if (millis() - gLedOnTime >= gLedTimeout) {
    digitalWrite(GledPin, LOW);
  }
  //Serial.printf("Total Breadboards: %d\nTotal LEDs: %d\n", breadboardCount, ledCount);
  checkBucketFull();
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Wi-Fi connection lost, reconnecting...");
    connectWiFi();
  }
  // Update LCD display with the total counts
 // lcd.clear();
  
  // Display the breadboard and LED counts on the LCD


   // lcd.clear();
  if (bucketFull) {
    lcd.setCursor(0, 0);
    lcd.print("                     ");
    lcd.setCursor(0, 1);
    lcd.print("Bucket Full!");
  }
  else {
    // lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("IR : ");
  lcd.print(IRCount);

  lcd.setCursor(0, 1);
  lcd.print("fil: ");
  lcd.print(filCount);
  lcd.print("                  ");
  }

 // delay(10);
}
