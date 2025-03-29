
#include <ESP32Servo.h>

Servo myservo;  // crée un objet servo

void setup() {
  myservo.attach(32);  // attache le servo à la broche 32
}

void loop() {
  myservo.write(90);  // tourne le servo à 90 degrés
  delay(2000);
  myservo.write(32);   // tourne le servo à 0 degrés
  delay(2000);
}