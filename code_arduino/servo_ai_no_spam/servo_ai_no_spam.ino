#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>

#define SERVO_PIN 26 // ESP32 pin GPIO26 connected to servo motor
Servo servoMotor;
/*
#define SERVO_PIN_DOOR 27 // ESP32 pin GPIO27 connected to the door servo motor
Servo servoDoor;
*/
const char* ssid = "YOSR";
const char* password = "123456789";

WebServer server(80);  // Create a web server on port 80

String previousPayload = "";  // To store the previous payload
int payloadCount = 0;         // Counter for consecutive matching payloads
const int confirmationCount = 5;  // Number of times the payload must match

void handleUpdate() {
  if (server.hasArg("plain")) {  // Check if data is sent as plain text
    String payload = server.arg("plain");
    Serial.println("Received data: " + payload);

    // Check if the payload matches the previous payload
    if (payload == previousPayload) {
      payloadCount++;
    } else {
      // Reset counter if the payload changes
      previousPayload = payload;
      payloadCount = 1;
    }

    Serial.printf("Payload match count: %d\n", payloadCount);

    // If the payload is consistent 5 times, act on it
    if (payloadCount >= confirmationCount) {
      if (payload.indexOf("0 none") >= 0) {
        servoMotor.write(90);  // Set servo to 90 degrees for "paquet"
        //servoDoor.write(180); // Open the door
        Serial.println("Servo set to 90 degrees (paquet)");
      } else if (payload.indexOf("1 stabilo") >= 0) {
        servoMotor.write(0);   // Set servo to 0 degrees for "file"
        //servoDoor.write(180); // Open the door
        Serial.println("Servo set to 0 degrees (file)");
      } else if (payload.indexOf("2 stylo") >= 0) {
        servoMotor.write(180); // Set servo to 180 degrees for "RFID"
        //servoDoor.write(180);  // Open the door
        Serial.println("Servo set to 180 degrees (RFID)");
      }

      // Reset counter after acting on the payload
      payloadCount = 0;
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

  // Define the endpoint and associate it with a handler
  server.on("/update", HTTP_POST, handleUpdate);

  // Start the server
  server.begin();
}

void loop() {
  server.handleClient();  // Handle incoming client requests
}
