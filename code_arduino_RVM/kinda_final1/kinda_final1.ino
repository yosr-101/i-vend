#include <WiFi.h>
#include <ESP32Servo.h>

const char* ssid = "YOSR";
const char* password = "123456789";

Servo myServo;
const int servoPin = 32;

void setup() {
  Serial.begin(115200);
  delay(1000); // Small delay for Serial monitor to initialize
  
  Serial.println("Connecting to WiFi...");
  WiFi.begin(ssid, password);

  // Wait for connection
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  
  // Once connected, print the IP address
  Serial.println();
  Serial.println("WiFi connected");
  Serial.print("IP address: ");
  Serial.println(WiFi.localIP());
  
  // Initialize servo at 90 degrees
  myServo.attach(servoPin);
  myServo.write(90);
  Serial.println("Servo set to 90°");
}

void loop() {
  // Nothing here for now.
}
