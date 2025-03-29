#include <ESP32Servo.h>
#include <WiFi.h>
#include <esp32cam.h>

#define SERVO_PIN 26

Servo servoBucket;

void setup() {
  // put your setup code here, to run once:
  Serial.begin(115200);
  servoBucket.attach(SERVO_PIN); 
  servoBucket.write(90);
}

void loop() {
  /*// put your main code here, to run repeatedly:
  //if(item1){
    servoBucket.write(180);
    Serial.println('the bucket is going to pos of item 1');
  //}else{*/
    delay(500);
    servoBucket.write(0);
    Serial.println('the bucket is going to pos of item 2');
  //}
}
/*
void loop() {

	for (pos = 0; pos <= 180; pos += 1) { // goes from 0 degrees to 180 degrees
		// in steps of 1 degree
		servoBucket.write(pos);    // tell servo to go to position in variable 'pos'
		delay(500);             // waits 15ms for the servo to reach the position
	}
	for (pos = 180; pos >= 0; pos -= 1) { // goes from 180 degrees to 0 degrees
		servoBucket.write(pos);    // tell servo to go to position in variable 'pos'
		delay(500);             // waits 15ms for the servo to reach the position
	}
}
*/