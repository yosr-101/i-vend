#include "HX711.h"
#include <LiquidCrystal_I2C.h>

#define DT 14
#define SCK 13

HX711 scale;
LiquidCrystal_I2C lcd(0x27, 20, 4); // Adjust address if needed

float known_weight = 5000.0; // Your known weight (grams) - HARDCODED!

void setup() {
  Serial.begin(115200);
  delay(1000);

  lcd.init();
  lcd.backlight();
  lcd.clear();

  lcd.print("HX711 Initializing...");

  scale.begin(DT, SCK);

  while (!scale.is_ready()) {
    lcd.setCursor(0, 1);
    lcd.print("HX711 Not Found!");
    delay(1000);
  }

  lcd.clear();
  lcd.print("Calibrating...");
  delay(4000); // Give time to place known weight

  long raw_value = scale.get_value();
  float calibration_factor = raw_value / known_weight;
  scale.set_scale(calibration_factor);
  scale.tare();

  lcd.clear();
  lcd.print("Calibration Done!");
  delay(2000);
  lcd.clear();
}

void loop() {
  if (scale.is_ready()) {
    float weight = scale.get_units();

    lcd.setCursor(0, 0);
    lcd.print("Weight: ");
    lcd.print(weight);
    lcd.print(" g");
    lcd.print("      "); // Clear the line

    Serial.print("Weight: ");
    Serial.print(weight);
    Serial.println(" g");
  } else {
    lcd.setCursor(0, 0);
    lcd.print("HX711 Not Ready");
    Serial.println("HX711 Not Ready");
  }
  delay(2500);
}