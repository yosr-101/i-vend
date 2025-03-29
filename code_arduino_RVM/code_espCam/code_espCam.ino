#include "esp_camera.h"
#include <WiFi.h>
#include <esp_http_server.h>

// Replace with your network credentials
const char* ssid = "YOSR";
const char* password = "123456789";

// Pin definition for CAMERA_MODEL_AI_THINKER
#define PWDN_GPIO_NUM     32
#define RESET_GPIO_NUM    -1
#define XCLK_GPIO_NUM      0
#define SIOD_GPIO_NUM     26
#define SIOC_GPIO_NUM     27
#define Y9_GPIO_NUM       35
#define Y8_GPIO_NUM       34
#define Y7_GPIO_NUM       39
#define Y6_GPIO_NUM       36
#define Y5_GPIO_NUM       21
#define Y4_GPIO_NUM       19
#define Y3_GPIO_NUM       18
#define Y2_GPIO_NUM        5
#define VSYNC_GPIO_NUM    25
#define HREF_GPIO_NUM     23
#define PCLK_GPIO_NUM     22

// MJPEG stream handler
static esp_err_t mjpeg_handler(httpd_req_t *req) {
    camera_fb_t *fb = NULL;
    esp_err_t res = ESP_OK;
    size_t fb_len = 0;
    uint8_t *fb_buf = NULL;

    // Set MJPEG header
    httpd_resp_set_type(req, "multipart/x-mixed-replace;boundary=frame");

    while (true) {
        fb = esp_camera_fb_get();
        if (!fb) {
            Serial.println("Camera capture failed");
            httpd_resp_send_500(req);
            return ESP_FAIL;
        }

        fb_len = fb->len;
        fb_buf = fb->buf;

        // Send multipart boundary
        char part_buf[64];
        size_t hlen = snprintf(part_buf, 64, "\r\n--frame\r\nContent-Type: image/jpeg\r\nContent-Length: %u\r\n\r\n", fb_len);
        res = httpd_resp_send_chunk(req, part_buf, hlen);
        if (res != ESP_OK) {
            esp_camera_fb_return(fb);
            return res;
        }

        // Send JPEG frame
        res = httpd_resp_send_chunk(req, (const char *)fb_buf, fb_len);
        esp_camera_fb_return(fb);
        if (res != ESP_OK) {
            return res;
        }

        // End chunk
        res = httpd_resp_send_chunk(req, "\r\n", 2);
        if (res != ESP_OK) {
            return res;
        }

        // Small delay to control frame rate (adjust as needed)
        delay(50); // ~20 fps; lower for faster, higher for slower
    }

    return res; // Never reaches here due to infinite loop
}

// Start the web server
void start_webserver() {
    httpd_config_t config = HTTPD_DEFAULT_CONFIG();
    httpd_handle_t server = NULL;

    Serial.println("Starting web server...");
    if (httpd_start(&server, &config) == ESP_OK) {
        httpd_uri_t mjpeg_uri = {
            .uri       = "/stream", // Changed to /stream
            .method    = HTTP_GET,
            .handler   = mjpeg_handler,
            .user_ctx  = NULL
        };
        if (httpd_register_uri_handler(server, &mjpeg_uri) == ESP_OK) {
            Serial.println("MJPEG stream available at /stream"); // Changed to /stream
        } else {
            Serial.println("Failed to register MJPEG handler");
        }
    } else {
        Serial.println("Failed to start web server");
    }
}

void setup() {
    Serial.begin(115200);
    Serial.setDebugOutput(true);
    Serial.println();
    pinMode(4, OUTPUT);
    analogWrite(4,0); // led
    Serial.println(); // analog bch net7akmou fih

    // Camera configuration
    camera_config_t config;
    config.ledc_channel = LEDC_CHANNEL_0;
    config.ledc_timer = LEDC_TIMER_0;
    config.pin_d0 = Y2_GPIO_NUM;
    config.pin_d1 = Y3_GPIO_NUM;
    config.pin_d2 = Y4_GPIO_NUM;
    config.pin_d3 = Y5_GPIO_NUM;
    config.pin_d4 = Y6_GPIO_NUM;
    config.pin_d5 = Y7_GPIO_NUM;
    config.pin_d6 = Y8_GPIO_NUM;
    config.pin_d7 = Y9_GPIO_NUM;
    config.pin_xclk = XCLK_GPIO_NUM;
    config.pin_pclk = PCLK_GPIO_NUM;
    config.pin_vsync = VSYNC_GPIO_NUM;
    config.pin_href = HREF_GPIO_NUM;
    config.pin_sscb_sda = SIOD_GPIO_NUM;
    config.pin_sscb_scl = SIOC_GPIO_NUM;
    config.pin_pwdn = PWDN_GPIO_NUM;
    config.pin_reset = RESET_GPIO_NUM;
    config.xclk_freq_hz = 20000000; // 20MHz
    config.pixel_format = PIXFORMAT_JPEG; // For streaming
    config.frame_size = FRAMESIZE_SVGA; // 800x600
    config.jpeg_quality = 20; // Lower number = higher quality (10-63)
    config.fb_count = 2; // Double buffer for smoother streaming

    // Init Camera
    esp_err_t err = esp_camera_init(&config);
    if (err != ESP_OK) {
        Serial.printf("Camera init failed with error 0x%x", err);
        return;
    }

    // Sensor adjustments
    sensor_t *s = esp_camera_sensor_get();
    if (s->id.PID == OV2640_PID) {
        s->set_vflip(s, 1); // Flip vertically
        s->set_brightness(s, 1); // Increase brightness
        s->set_saturation(s, -2); // Lower saturation
    }
    s->set_framesize(s, FRAMESIZE_SVGA);

    // Connect to Wi-Fi
    WiFi.begin(ssid, password);
    while (WiFi.status() != WL_CONNECTED) {
        delay(500);
        Serial.print(".");
    }
    Serial.println("");
    Serial.println("WiFi connected");
    Serial.println("IP address: ");
    Serial.println(WiFi.localIP());

    // Start the MJPEG streaming server
    start_webserver();
    Serial.println("Camera Ready! Open http://" + WiFi.localIP().toString() + "/stream in your browser for live stream"); // Changed to /stream
}

void loop() {
    delay(0); // Avoid spamming Serial
}