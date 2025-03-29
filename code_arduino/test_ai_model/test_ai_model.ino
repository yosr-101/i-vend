#include <PubSubClient.h>
#include <WebServer.h>
#include <WiFi.h>
#include <esp32cam.h>

const char* WIFI_SSID = "YOSR";
const char* WIFI_PASS = "123456789";

const char* ssid = "MQTTCONNECT";
const char* password = "Connect123";
const char* mqtt_server = "192.168.137.181";
const int mqtt_port = 1883;

WebServer server(80);

WiFiClient espClient;
PubSubClient client(espClient);

void setup() {
  using namespace esp32cam;
    Config cfg;
    cfg.setPins(pins::AiThinker);
    cfg.setResolution(hiRes);
    cfg.setBufferCount(2);
    cfg.setJpeg(80);

    bool ok = Camera.begin(cfg);
    Serial.println(ok ? "CAMERA OK" : "CAMERA FAIL");
  }
  WiFi.persistent(false);
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  while (WiFi.status() != WL_CONNECTED) {
    Serial.print(".");
    delay(500);
  }
  Serial.print("http://");
  Serial.println(WiFi.localIP());
  Serial.println("  /cam-lo.jpg");
  Serial.println("  /cam-hi.jpg");
  Serial.println("  /cam-mid.jpg");

  server.on("/cam-lo.jpg", handleJpgLo);
  server.on("/cam-hi.jpg", handleJpgHi);
  server.on("/cam-mid.jpg", handleJpgMid);

  server.begin();
  // ... other setup code ...
  WiFi.begin(ssid, password);
  while (WiFi.status() != WL_CONNECTED) {
    delay(1000);
    Serial.println("Connecting to WiFi...");
  }
  Serial.println("Connected to WiFi");   


  client.setServer(mqtt_server, mqtt_port);
  client.setCallback(mqttCallback);   

}
void loop() {
  server.handleClient();
  // put your main code here, to run repeatedly:
  client.publish("image_topic", imageData);
}
