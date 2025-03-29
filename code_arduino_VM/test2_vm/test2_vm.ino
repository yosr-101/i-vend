//************************************************************yekhdem***************************************************
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ESP32Servo.h>

// Pin Definitions
#define BUTTON_PIN 26        // Button connected to GPIO 26
#define SERVO_PIN 32         // Continuous rotation servo connected to GPIO 32

// LCD Initialization (I2C address 0x27, 20 columns, 4 rows)
LiquidCrystal_I2C lcd(0x27, 20, 4);
Servo vendingServo;

void setup() {
  // Initialize LCD
  lcd.init();
  lcd.backlight();
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Smart Vending Ready");

  // Initialize Button and Servo
  pinMode(BUTTON_PIN, INPUT_PULLUP);  
  vendingServo.attach(SERVO_PIN);     
  vendingServo.write(90);             // Stop the servo initially

  Serial.begin(115200);
  Serial.println("Smart Vending Machine Ready!");
}

void loop() {
  if (digitalRead(BUTTON_PIN) == LOW) {  // Button pressed (active LOW)
    Serial.println("Button Pressed! Dispensing Item...");

    // LCD: Dispensing Start
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Dispensing Item...");
    lcd.setCursor(0, 1);
    lcd.print("Please Wait...");

    // Continuous Servo Control (Time-Based)
    vendingServo.write(0);        // Rotate at full speed (clockwise)
    delay(1500);                  // Adjust this delay for EXACTLY ONE TURN
    vendingServo.write(90);       // STOP the servo

    Serial.println("Dispensing Complete!");

    // LCD: Item Delivered
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Enjoy Your Item!");
    lcd.setCursor(0, 1);
    lcd.print("Thank You :)");

    // Wait for Button Release (Debounce)
    while (digitalRead(BUTTON_PIN) == LOW) {
      delay(50);
    }
    delay(500);  // Extra debounce delay
  } else {
    // LCD: Idle State
    lcd.setCursor(0, 2);
    lcd.print("Press Button to Buy");
  }
}
