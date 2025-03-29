#include "HX711.h"

#define DT  14  // Change if needed
#define SCK 13  // Change if needed

HX711 scale;

void setup() {
    Serial.begin(115200);
    delay(1000);  
    Serial.println("Starting HX711 Test...");

    scale.begin(DT, SCK);
    Serial.println("HX711 Initialized...");

    while (1) {
        Serial.println("Checking HX711...");
        if (scale.is_ready()) {
            Serial.println("HX711 is READY!");
        } else {
            Serial.println("HX711 NOT found!");
        }
        delay(1000);
    }
    
}

void loop() {
    // Empty loop
}
