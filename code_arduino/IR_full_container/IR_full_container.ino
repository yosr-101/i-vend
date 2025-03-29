/*#include <Servo.h> 

Servo ServoBucket;
ServoBucket.attach(9);*/

const int irSensor = 20;
const int RledPin = 17;

int irReading;

void setup() {
  // put your setup code here, to run once:
  Serial.begin(115200);
  pinMode(irSensor, INPUT);
  pinMode(RledPin, OUTPUT);
}

void loop() {
  // put your main code here, to run repeatedly:
  irReading = digitalRead(irSensor);


  if (irReading == LOW){
    digitalWrite(RledPin, HIGH);
    Serial.println(" The bucket is full ! ")
  }else{
    digitalWrite(RledPin, LOW);
  }
  delay(1000);
}

