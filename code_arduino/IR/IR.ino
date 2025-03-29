const int irSensor1 = 21;
const int GledPin = 16;

const int irSensor2 = 20;
const int RledPin = 17;

int irReading1;
int count;

int irReading2;

void setup() {
  // put your setup code here, to run once:
  Serial.begin(115200);
  pinMode(irSensor1, INPUT);
  pinMode(GledPin, OUTPUT);

  pinMode(irSensor2, INPUT);
  pinMode(RledPin, OUTPUT);
}
void cnt(){
  if (irReading1 == LOW){
    digitalWrite(GledPin, HIGH);
    count++;
    //delay(2000);
  }else{
    digitalWrite(GledPin, LOW);
  }
  Serial.print("nb de nimporte quoi est : ");
  Serial.println(count);
}
void full(){  
  if (irReading2 == LOW){
    digitalWrite(RledPin, HIGH);
    Serial.println(" The bucket is full ! ");
  }else{
    digitalWrite(RledPin, LOW);
  }
}
void loop() {
  // put your main code here, to run repeatedly:
  irReading1 = digitalRead(irSensor1);
  irReading2 = digitalRead(irSensor2);
  cnt();
  full();

  delay(1000);
}