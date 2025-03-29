#include "HX711.h"

// HX711 circuit wiring
#define DT 4  // Data pin
#define SCK 5 // Clock pin

HX711 scale;

void setup() {
  Serial.begin(115200);
  scale.begin(DT, SCK);

  Serial.println("Initializing scale...");
  scale.set_scale();  // Adjust this value based on calibration
  scale.tare();       // Reset the scale to 0

  Serial.println("Place an object to measure weight:");
}

void loop() {
  Serial.print("Weight: ");
  Serial.print(scale.get_units(), 2); // 2 decimal places
  Serial.println(" kg");              // Adjust unit as needed
  delay(1000);
}
