const int irSensor = 21;
const int GledPin = 16;

int irReading;
int count;

void setup() {
  // put your setup code here, to run once:
  Serial.begin(115200);
  pinMode(irSensor, INPUT);
  pinMode(GledPin, OUTPUT);
}

void loop() {
  // put your main code here, to run repeatedly:
  irReading = digitalRead(irSensor);


  if (irReading == LOW){
    digitalWrite(GledPin, HIGH);
    count++;
    //delay(2000);
  }else{
    digitalWrite(GledPin, LOW);
  }
  Serial.print("nb de nimporte quoi est : ");
  Serial.println(count);
  delay(1000);
}