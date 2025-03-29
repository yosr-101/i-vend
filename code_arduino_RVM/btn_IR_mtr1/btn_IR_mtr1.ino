#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ESP32Servo.h>
#include "esp_sleep.h"

// ----- Pin Definitions -----
#define BUTTON_PIN    25    // Button used to wake up (active LOW)
#define IR_SENSOR_PIN 17    // IR sensor digital output (HIGH when an object is detected)
#define SERVO_PIN     33    // Servo control pin

// ----- Global Objects -----
// Initialize the LCD with I2C address 0x27 and dimensions 20x4.
LiquidCrystal_I2C lcd(0x27, 20, 4);
Servo myServo;

void setup() {
  Serial.begin(115200);
  delay(100);

  // --- Check Wakeup Cause ---
  // If not woken by a button press, configure the wakeup and enter deep sleep.
  esp_sleep_wakeup_cause_t wakeupReason = esp_sleep_get_wakeup_cause();
  if (wakeupReason != ESP_SLEEP_WAKEUP_EXT0) {
    Serial.println("Not woken by button press. Configuring wakeup and entering deep sleep...");
    pinMode(BUTTON_PIN, INPUT_PULLUP);
    // ESP32 wakes when BUTTON_PIN goes LOW.
    esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_PIN, 0);
    delay(100); // Allow pin to settle
    esp_deep_sleep_start();
  } 
  else {
    Serial.println("Woken up by button press. System is awake.");
  }
  
  // --- Initialize Peripherals ---
  pinMode(IR_SENSOR_PIN, INPUT);  // Set IR sensor pin as input.
  
  // Attach the servo and set its initial position to 90°.
  myServo.attach(SERVO_PIN);
  myServo.write(90);
  
  // Initialize the LCD.
  lcd.init();
  lcd.backlight();
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("System Awake");
  delay(1000);  // Display startup message briefly.
}

void loop() {
  bool objectDetected = false;
  unsigned long startTime = millis();
  
  // Wait up to 5 seconds for the IR sensor to detect an object.
  while (millis() - startTime < 5000) {
    if (digitalRead(IR_SENSOR_PIN) == LOW) {
      objectDetected = true;
      break;
    }
    delay(100);  // Poll every 100 ms.
  }
  
  lcd.clear();
  lcd.setCursor(0, 0);
  
  if (objectDetected) {
    Serial.println("Object detected! Rotating servo.");
    lcd.print("Please wait");
    
    // Gradually rotate the servo from 90° to 180°.
    for (int angle = 90; angle <= 180; angle++) {
      myServo.write(angle);
      delay(15);  // Adjust delay for smooth movement.
    }
    
    Serial.println("Servo reached 180°.");
    delay(2000);  // Hold the servo at 180° for 2 seconds.
  } 
  else {
    Serial.println("Nothing detected in 5 seconds.");
    lcd.print("Nothing detected");
  }
  
  delay(1000);  // Pause briefly before entering deep sleep.
  
  // --- Return to Deep Sleep ---
  Serial.println("Going back to deep sleep...");
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  esp_sleep_enable_ext0_wakeup((gpio_num_t)BUTTON_PIN, 0);
  esp_deep_sleep_start();
}
