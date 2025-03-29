#include <WiFi.h>
#include <WebServer.h>
#include <ArduinoJson.h>

// WiFi credentials
const char* ssid = "Phone";
const char* password = "chedichedi001";

// Initialize the web server on port 80
WebServer server(80);

// Variable to store the latest classification result
String classificationResult = "No data received yet";

// Handler for the POST request at /update
void handleUpdate() {
  if (!server.hasArg("plain")) {
    server.send(400, "text/plain", "No data received");
    return;
  }
  
  String body = server.arg("plain");
  Serial.println("Received data: " + body);

  // Parse JSON data (expecting "waste_type" and "confidence")
  StaticJsonDocument<200> doc;
  DeserializationError error = deserializeJson(doc, body);
  if (error) {
    Serial.println("Failed to parse JSON");
    server.send(400, "text/plain", "Invalid JSON");
    return;
  }
  
  String wasteType = doc["waste_type"].as<String>();
  float confidence = doc["confidence"].as<float>();

  classificationResult = "Waste: " + wasteType + ", Confidence: " + String(confidence, 2);
  Serial.println(classificationResult);
  
  server.send(200, "text/plain", "Data received");
}

void setup() {
  Serial.begin(115200);
  WiFi.begin(ssid, password);
  Serial.print("Connecting to WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();
  Serial.println("WiFi connected");
  Serial.print("IP address: ");
  Serial.println(WiFi.localIP());

  server.on("/update", HTTP_POST, handleUpdate);
  server.begin();
  Serial.println("HTTP server started");
}

void loop() {
  server.handleClient();
}