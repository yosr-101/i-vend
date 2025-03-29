#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>
//mte3 l oled
#include <Wire.h>
#include <Adafruit_SSD1306.h>
#include <Adafruit_GFX.h>
// ESP32 Pin assignment 
#define SDA_PIN 21
#define SCL_PIN 22

// OLED Display size
#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64

#define SERVO_PIN 26 
Servo servoMotor;

#define SERVO_PIN_DOOR 27 
Servo servoDoor;

const char* ssid = "YOSR";
const char* password = "123456789";

WebServer server(80);  // Create a web server on port 80

// IR Sensor and LED configuration
const int irBB = 25;
const int irLed = 26;
const int irMis = 27;

const int GledPin = 16;
const int RledPin = 17;

unsigned long gLedOnTime = 0;  //to store the time the led is on
const unsigned long gLedTimeout = 5000;  //to compare

int ledCount = 0;
int breadboardCount = 0;

bool bucketFull = false;  // To track if the bucket is full

String previousPayload = "";  // To store the previous payload

Adafruit_SSD1306 oled(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, -1); // -1 for reset pin (not needed)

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
  servoMotor.write(angle);
}

void checkBucketFull() {
  if (digitalRead(irBB) == LOW || 
      digitalRead(irLed) == LOW || 
      digitalRead(irMis) == LOW) {
    digitalWrite(RledPin, HIGH);
    bucketFull = true;
    Serial.println("One or more containers are full!");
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
        servoDoor.write(0);
        digitalWrite(GledPin, LOW);
      } 
      else if (payload.indexOf("1 bread board") >= 0) {
        moveServo(0);
        servoDoor.write(180);
        turnOnGreenLED();
        Serial.println("bread board is detected bucket's motor going 0 degrees");
        breadboardCount++;
        Serial.printf("Breadboard count: %d\n", breadboardCount);
      } 
      else if (payload.indexOf("2 led") >= 0) {
        moveServo(180); 
        servoDoor.write(180);
        turnOnGreenLED();
        Serial.println("led is detected bucket's motor going 180 degrees");
        ledCount++;
        Serial.printf("LED count: %d\n", ledCount);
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

  servoMotor.attach(SERVO_PIN);
  servoDoor.attach(SERVO_PIN_DOOR);

  // Initialize IR sensors and LED
  pinMode(irBB, INPUT);
  pinMode(irLed, INPUT);
  pinMode(irMis, INPUT);
  pinMode(RledPin, OUTPUT);
  pinMode(GledPin, OUTPUT);


  // Initialize the OLED display
  Wire.begin(SDA_PIN, SCL_PIN);
  if (!oled.begin(SSD1306_PAGEADDR, -1)) {
    Serial.println(F("SSD1306 allocation failed"));
    for(;;);
  }
  
  oled.clearDisplay();
  oled.setTextSize(1);      
  oled.setTextColor(SSD1306_WHITE);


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
  Serial.printf("Total Breadboards: %d\nTotal LEDs: %d\n", breadboardCount, ledCount);
  checkBucketFull();
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Wi-Fi connection lost, reconnecting...");
    connectWiFi();
  }
  // Update OLED display with the total counts
  oled.clearDisplay();
  
  // Display the breadboard and LED counts on the OLED
  oled.setCursor(0, 0);
  oled.print("Total Breadboards: ");
  oled.print(breadboardCount);
  
  oled.setCursor(0, 10);
  oled.print("Total LEDs: ");
  oled.print(ledCount);

  oled.setCursor(0, 20);
  if (bucketFull) {
    oled.print("Bucket is Full");
  }
  
  oled.display();  // Display the updated information

  delay(10);
}
