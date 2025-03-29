#include <SPI.h>
#include <MFRC522.h>

#define SS_PIN 5    // GPIO5 pour SS/SDA
#define RST_PIN 4   // GPIO4 pour RST

MFRC522 mfrc522(SS_PIN, RST_PIN); // Créer une instance MFRC522

void setup() {
  Serial.begin(115200);
  SPI.begin();              // Initialiser le bus SPI
  mfrc522.PCD_Init();       // Initialiser le lecteur RFID
  Serial.println("Lecteur RFID prêt !");
}

void loop() {
  // Vérifie si une carte est présente
  if ( ! mfrc522.PICC_IsNewCardPresent()) {
    return;
  }

  // Lecture de la carte
  if ( ! mfrc522.PICC_ReadCardSerial()) {
    return;
  }

  // Affiche l'UID de la carte
  Serial.print("UID de la carte : ");
  for (byte i = 0; i < mfrc522.uid.size; i++) {
    Serial.print(mfrc522.uid.uidByte[i], HEX);
    Serial.print(" ");
  }
  Serial.println();
}
