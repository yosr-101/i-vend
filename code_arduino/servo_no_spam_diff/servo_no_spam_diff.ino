#include <WiFi.h>
#include <WebServer.h>
#include <ESP32Servo.h>

#define SERVO_PIN 25 // ESP32 pin GPIO26 connected to servo motor
Servo servoMotor;
/*
#define SERVO_PIN_DOOR 27 // ESP32 pin GPIO27 connected to the door servo motor
Servo servoDoor;
*/
const char* ssid = "YOSR";
const char* password = "123456789";

WebServer server(80);  // Create a web server on port 80

String previousPayload = "";  // To store the previous payload

void handleUpdate() {
  if (server.hasArg("plain")) {  // Check if data is sent as plain text
    String payload = server.arg("plain");
    Serial.println("Received data: " + payload);

    // Check if the payload is different from the previous one
    if (payload != previousPayload) {
      previousPayload = payload; // Update the previous payload
      
      // Act based on the received payload
      if (payload.indexOf("0 none") >= 0) {
 // Open the door
        Serial.println("nothing is detected");
      } else if (payload.indexOf("1 IR") >= 0) {
        servoMotor.write(0);   // Set servo to 0 degrees for "file"
        //servoDoor.write(180); // Open the door
        Serial.println("bread board is detected bucket's motor going 0 degrees");
      } else if (payload.indexOf("2 battery") >= 0) {
        servoMotor.write(180); // Set servo to 180 degrees for "RFID"
        //servoDoor.write(180);  // Open the door
        Serial.println("led is detected bucket's motor going 180 degrees");
      }else{
        servoMotor.write(90);  // Set servo to 90 degrees for "paquet"
        //servoDoor.write(180);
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

  // Define the endpoint and associate it with a handler
  server.on("/update", HTTP_POST, handleUpdate);

  // Start the server
  server.begin();
}

void loop() {
  server.handleClient();  // Handle incoming client requests
}
