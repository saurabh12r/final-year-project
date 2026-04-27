#include <BLE2902.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>

#define BUTTON_PIN 19 // Change to your GPIO pin
#define Buzz 18

BLEServer *pServer = NULL;
BLECharacteristic *pCharacteristic = NULL;
bool deviceConnected = false;

// UUIDs for the service and characteristic
#define SERVICE_UUID "12345678-1234-1234-1234-123456789abc"
#define CHARACTERISTIC_UUID "87654321-4321-4321-4321-cba987654321"

class MyServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *pServer) {
    deviceConnected = true;
    Serial.println("Device connected");
  }

  void onDisconnect(BLEServer *pServer) {
    deviceConnected = false;
    Serial.println("Device disconnected");
    BLEDevice::startAdvertising(); // Restart advertising
  }
};

void setup() {
  Serial.begin(115200);
  Serial.println("Starting ESP32-C3 BLE server...");

  pinMode(BUTTON_PIN, INPUT_PULLUP); // Use internal pullup for button
  pinMode(Buzz, OUTPUT);

  BLEDevice::init("ESP32C3_BLE");

  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new MyServerCallbacks());

  BLEService *pService = pServer->createService(SERVICE_UUID);

  pCharacteristic = pService->createCharacteristic(
      CHARACTERISTIC_UUID, BLECharacteristic::PROPERTY_READ |
                               BLECharacteristic::PROPERTY_WRITE |
                               BLECharacteristic::PROPERTY_NOTIFY |
                               BLECharacteristic::PROPERTY_INDICATE);

  pCharacteristic->addDescriptor(new BLE2902());
  pService->start();

  BLEAdvertising *pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(false);
  pAdvertising->setMinPreferred(0x0);
  BLEDevice::startAdvertising();

  Serial.println("BLE server ready! Device name: ESP32C3_BLE");
}

int lastButtonState = HIGH;

void loop() {
  if (deviceConnected) {
    int buttonState = digitalRead(BUTTON_PIN); // LOW = PRESSED if INPUT_PULLUP
    Serial.println(buttonState);

    // Send state IF CHANGED (to avoid flooding)
    if (buttonState != lastButtonState) {
      lastButtonState = buttonState;

      if (buttonState == LOW) { // Button pressed
        pCharacteristic->setValue("1");
        pCharacteristic->notify();
        Serial.println("Button pressed - Sent: 1");
        digitalWrite(Buzz, 1);
      } else { // Button released
        pCharacteristic->setValue("0");
        pCharacteristic->notify();
        Serial.println("Button released - Sent: 0");
      }
    }
  }

  delay(30); // Small debounce delay
}