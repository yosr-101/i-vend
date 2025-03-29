#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>

#define SERVO_PIN 26 
Servo servoMotor;
/*
#define SERVO_PIN_DOOR 27 
Servo servoDoor;
*/
const char* ssid = "YOSR";
const char* password = "123456789";

WebServer server(80);  // Create a web server on port 80

// IR Sensor and LED configuration
const int irBB = 25;
const int irLed = 26;
const int irMis = 27;

const int GledPin = 16;
const int RledPin = 17;

// Counters for each detected object
int batteryCount = 0;
int IRCount = 0;

String previousPayload = "";  // To store the previous payload


void checkBucketFull() {
  if (digitalRead(irBB) == LOW || 
      digitalRead(irLed) == LOW || 
      digitalRead(irMis) == LOW) {
    digitalWrite(RledPin, HIGH);
    Serial.println("One or more containers are full!");
  } else {
    digitalWrite(RledPin, LOW);
  }
}

void printTotals(){
  Serial.printf("Total IRs: %d\nTotal batterys: %d", IRCount, batteryCount);
}

void handleUpdate() {
  if (server.hasArg("plain")) {  // Check if data is sent as plain text
    String payload = server.arg("plain");
    //Serial.println("Received data: " + payload);

    if (payload != previousPayload) {
      previousPayload = payload; 

      if (payload.indexOf("0 none") >= 0) {
        Serial.println("nothing is detected");
        digitalWrite(GledPin, LOW);
      } 
      else if (payload.indexOf("1 bread board") >= 0) {
        servoMotor.write(0);   
        //servoDoor.write(180);
        digitalWrite(GledPin, HIGH);
        Serial.println("bread board is detected bucket's motor going 0 degrees");
        IRCount++;
        Serial.printf("IR count: %d\n", IRCount);
      } 
      else if (payload.indexOf("2 battery") >= 0) {
        servoMotor.write(180); 
        //servoDoor.write(180);
        digitalWrite(GledPin, HIGH);
        Serial.println("battery is detected bucket's motor going 180 degrees");
        batteryCount++;
        Serial.printf("battery count: %d\n", batteryCount);
      }
      else{
        servoMotor.write(90);  // Set servo to 90 degrees for "paquet"
        //servoDoor.write(180);
        digitalWrite(GbatteryPin, HIGH);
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

  // Connect to Wi-Fi
  WiFi.begin(ssid, password);
  while (WiFi.status() != WL_CONNECTED) {
    delay(1000);
    Serial.println("Connecting to WiFi...");
  }
  Serial.println("Connected to WiFi!");
  Serial.println("IP Address: " + WiFi.localIP().toString());

  // Initialize the servos
  servoMotor.attach(SERVO_PIN);
  //servoDoor.attach(SERVO_PIN_DOOR);

  // Initialize IR sensors and LED
  pinMode(irBB, INPUT);
  pinMode(irLed, INPUT);
  pinMode(irMis, INPUT);
  pinMode(RledPin, OUTPUT);
  pinMode(GledPin, OUTPUT);
  // Define the endpoint and associate it with a handler
  server.on("/update", HTTP_POST, handleUpdate);

  // Start the server
  server.begin();
}

void loop() {
  server.handleClient();  // Handle incoming client requests
  printTotals();
  //checkBucketFull();

  delay(1000);
}
