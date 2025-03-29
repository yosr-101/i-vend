#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ESP32Servo.h>

// Pin Definitions
#define BUTTON1_PIN 26       // Button 1 for Servo 1 (9g)
#define BUTTON2_PIN 27       // Button 2 for Servo 2 (12kg)
#define SERVO1_PIN 32        // Servo 1 connected to GPIO 32
#define SERVO2_PIN 33        // Servo 2 connected to GPIO 33

// LCD Initialization (I2C address 0x27, 20 columns, 4 rows)
LiquidCrystal_I2C lcd(0x27, 20, 4);

// Servo Objects
Servo servo1;  // 9g Servo
Servo servo2;  // 12kg Servo

void setup() {
  // Initialize LCD
  lcd.init();
  lcd.backlight();
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Smart Vending Ready");

  // Initialize Buttons
  pinMode(BUTTON1_PIN, INPUT_PULLUP);
  pinMode(BUTTON2_PIN, INPUT_PULLUP);

  // Attach Servos
  servo1.attach(SERVO1_PIN);
  servo2.attach(SERVO2_PIN);

  // Stop Servos Initially
  servo1.write(90);  // Neutral position (stop)
  servo2.write(90);  // Neutral position (stop)

  Serial.begin(115200);
  Serial.println("Smart Vending Machine Ready!");
}

void loop() {
  // Check for Button 1 Press
  if (digitalRead(BUTTON1_PIN) == LOW) {
    dispenseItem(servo1, "Product A");
  }

  // Check for Button 2 Press
  if (digitalRead(BUTTON2_PIN) == LOW) {
    dispenseItem(servo2, "Product B");
  }

  // Display Idle Message
  lcd.setCursor(0, 2);
  lcd.print("Press Button 1 or 2");
}

// Function to Control Servo for One Full Rotation
void dispenseItem(Servo& servo, const char* productName) {
  Serial.printf("Dispensing %s...\n", productName);

  // LCD: Dispensing Start
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Dispensing:");
  lcd.setCursor(0, 1);
  lcd.print(productName);
  lcd.setCursor(0, 2);
  lcd.print("Please Wait...");

  // Rotate Servo (Adjust delay for one full turn)
  servo.write(0);        // Full speed rotation
  delay(1500);           // Adjust this value for ONE FULL TURN
  servo.write(90);       // Stop the servo

  Serial.println("Dispensing Complete!");

  // LCD: Item Delivered
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Enjoy Your Item!");
  lcd.setCursor(0, 1);
  lcd.print("Thank You :)");

  // Debounce: Wait until button is released
  while (digitalRead(BUTTON1_PIN) == LOW || digitalRead(BUTTON2_PIN) == LOW) {
    delay(50);
  }
  delay(500);  // Extra debounce delay
}
