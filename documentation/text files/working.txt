# Complete Working Documentation - BME280 Sensor Monitoring System

## 📋 Table of Contents

1. [System Overview](#1-system-overview)
2. [Architecture Diagrams](#2-architecture-diagrams)
3. [Hardware Setup](#3-hardware-setup)
4. [Complete Data Flow](#4-complete-data-flow)
5. [Backend Code Walkthrough](#5-backend-code-walkthrough)
6. [Frontend Code Walkthrough](#6-frontend-code-walkthrough)
7. [MQTT Communication](#7-mqtt-communication)
8. [Authentication & Security](#8-authentication--security)
9. [Encryption Mechanism](#9-encryption-mechanism)
10. [Service Management](#10-service-management)
11. [Troubleshooting](#11-troubleshooting)

---

## 1. System Overview

### 1.1 What This Project Does

This is a **real-time environmental monitoring system** that:

1. **Reads sensor data** from a BME280 sensor (temperature, humidity, pressure) via I2C.
2. **Publishes data** to an MQTT broker every ~2 seconds.
3. **Displays data** in a web dashboard with real-time MQTT updates.
4. **Encrypts sensitive data** (temperature >25°C) for privacy using a custom XOR cipher.
5. **Provides dual access modes**: Guest view (limited) and Secure view (full access).
6. **Supports dual transport**: MQTT (primary, real-time) and HTTP (fallback).

### 1.2 Technology Stack

```
┌─────────────────────────────────────────────────────────────┐
│                    Technology Stack                          │
├─────────────────────────────────────────────────────────────┤
│ Hardware:  Raspberry Pi + BME280 Sensor (I2C)              │
│ Backend:   Python 3 + Flask + paho-mqtt                     │
│ Broker:    Mosquitto MQTT (ports 1883, 9001)               │
│ Frontend:  React 18 + Vite + mqtt.js                        │
│ Protocol:  MQTT (pub/sub) + HTTP (REST API)                │
│ Security:  XOR encryption + Base64 encoding                 │
│ Services:  systemd (auto-start on boot)                     │
└─────────────────────────────────────────────────────────────┘
```

---

## 2. Architecture Diagrams

### 2.1 Complete System Architecture

```
┌──────────────────────────────────────────────────────────────────────┐
│                         RASPBERRY PI                                  │
│                                                                       │
│  ┌─────────────────────────────────────────────────────────────┐    │
│  │                    MOSQUITTO MQTT BROKER                     │    │
│  │  ┌──────────────────────┐    ┌──────────────────────┐      │    │
│  │  │   TCP Port 1883      │    │  WebSocket Port 9001 │      │    │
│  │  │   (MQTT Protocol)    │    │   (Browser Clients)  │      │    │
│  │  └──────────────────────┘    └──────────────────────┘      │    │
│  │                                                              │    │
│  │  Authentication: username=jomol, password=123456            │    │
│  │  Topic: sensors/jomol/room1                                 │    │
│  └────────────▲─────────────────────────────▲──────────────────┘    │
│               │                              │                       │
│               │ Publish                      │ Subscribe             │
│               │ (QoS 1)                      │ (WebSocket)           │
│               │                              │                       │
│  ┌────────────┴──────────────┐  ┌───────────┴──────────────┐       │
│  │   PYTHON BACKEND          │  │   REACT FRONTEND         │       │
│  │   (sensor_server.py)      │  │   (sensor-dashboard)     │       │
│  │                           │  │                          │       │
│  │  Port: 5000               │  │  Port: 3000              │       │
│  │  ┌─────────────────────┐  │  │  ┌────────────────────┐ │       │
│  │  │ Flask HTTP API      │  │  │  │ MQTT Client        │ │       │
│  │  │ /api/sensor         │◄─┼──┼──│ (mqtt.js)          │ │       │
│  │  └─────────────────────┘  │  │  └────────────────────┘ │       │
│  │  ┌─────────────────────┐  │  │  ┌────────────────────┐ │       │
│  │  │ MQTT Publisher      │  │  │  │ HTTP Client        │ │       │
│  │  │ (paho-mqtt)         │  │  │  │ (fetch API)        │ │       │
│  │  └─────────────────────┘  │  │  └────────────────────┘ │       │
│  │  ┌─────────────────────┐  │  │  ┌────────────────────┐ │       │
│  │  │ Data Encryption     │  │  │  │ Data Decryption    │ │       │
│  │  │ (XOR + Base64)      │  │  │  │ (Base64 + XOR)     │ │       │
│  │  └─────────────────────┘  │  │  └────────────────────┘ │       │
│  └───────────┬───────────────┘  └──────────────────────────┘       │
│              │                                                       │
│              │ I2C (Address 0x76)                                   │
│              ▼                                                       │
│  ┌──────────────────────────┐                                       │
│  │     BME280 SENSOR        │                                       │
│  │  ┌────────────────────┐  │                                       │
│  │  │ Temperature (°C)   │  │                                       │
│  │  │ Humidity (%)       │  │                                       │
│  │  │ Pressure (hPa)     │  │                                       │
│  │  └────────────────────┘  │                                       │
│  └──────────────────────────┘                                       │
│                                                                       │
└───────────────────────────────────────────────────────────────────────┘
                              │
                              │ Local Network (WiFi/Ethernet)
                              │
              ┌───────────────┼───────────────┐
              │               │               │
              ▼               ▼               ▼
         ┌────────┐      ┌────────┐      ┌────────┐
         │ Phone  │      │ Tablet │      │ Laptop │
         │ Browser│      │ Browser│      │ Browser│
         │ :3000  │      │ :3000  │      │ :3000  │
         └────────┘      └────────┘      └────────┘
```

### 2.2 Data Flow Logic

```
┌─────────┐         ┌─────────┐         ┌──────────┐         ┌──────────┐
│ BME280  │         │ Backend │         │ Mosquitto│         │ Frontend │
│ Sensor  │         │ Python  │         │  Broker  │         │  React   │
└────┬────┘         └────┬────┘         └────┬─────┘         └────┬─────┘
     │                   │                    │                    │
     │ 1. Read I2C       │                    │                    │
     │<──────────────────│                    │                    │
     │                   │                    │                    │
     │ 2. Return data    │                    │                    │
     │──────────────────>│                    │                    │
     │                   │                    │                    │
     │                   │ 3. Encrypt temp    │                    │
     │                   │    if > 25°C       │                    │
     │                   │                    │                    │
     │                   │ 4. Publish MQTT    │                    │
     │                   │    (QoS 1)         │                    │
     │                   │───────────────────>│                    │
     │                   │                    │                    │
     │                   │                    │ 5. Forward to      │
     │                   │                    │    subscribers     │
     │                   │                    │───────────────────>│
     │                   │                    │                    │
     │                   │                    │                    │ 6. Decrypt
     │                   │                    │                    │    if logged in
     │                   │                    │                    │
     │                   │                    │                    │ 7. Update UI
```

---

## 3. Hardware Setup

### 3.1 BME280 Sensor Connection

The BME280 sensor connects to the Raspberry Pi via **I2C** (Inter-Integrated Circuit):

**Pin Connections:**
```
BME280 Sensor          Raspberry Pi
─────────────          ────────────
VCC (3.3V)      ──────> Pin 1 (3.3V Power)
GND             ──────> Pin 6 (Ground)
SCL             ──────> Pin 5 (GPIO 3 / SCL)
SDA             ──────> Pin 3 (GPIO 2 / SDA)
```

**I2C Address:**
- Default: `0x76` (some modules use `0x77`)
- The backend code tries both addresses automatically using `smbus2`.

---

## 4. Complete Data Flow

### 4.1 Sensor Reading
The backend continuously polls the sensor every 2 seconds. If no sensor is detected, it enters **Simulation Mode**, generating random but realistic values (e.g., Temp between 15°C and 30°C).

### 4.2 Data Transformation
Before any data leaves the Pi, it is processed:
1. **Packaging**: Temp, Humidity, Pressure, and a Timestamp are wrapped in a JSON object.
2. **Encryption Check**: If `temperature > 25.0`, the value is passed through an XOR cipher and encoded as a Base64 string. An `encrypted: true` flag is added.

---

## 5. Backend Code Walkthrough

The backend is a Python application located in `sensor_server.py`. It uses a multi-threaded approach to handle sensor readings and API requests simultaneously.

### 5.1 Main Entry Point (`main`)
The `main()` function is the orchestrator:
- Starts the `sensor_update_loop` in a background **daemon thread**.
- Discovers the local IP for display.
- Starts the **Flask application** on port 5000.

```python
def main() -> None:
    # Start background reader thread
    thread = threading.Thread(target=sensor_update_loop, daemon=True)
    thread.start()
    
    # ... IP discovery ...
    app.run(host="0.0.0.0", port=5000, debug=False)
```

### 5.2 Sensor Update Loop (`sensor_update_loop`)
This loop runs forever in the background:
1. Calls `read_sensor_once()` every 2 seconds.
2. Uses a **threading lock** (`_data_lock`) to safely update the `latest_data` global variable.
3. Calls `build_public_data()` to prepare an encrypted version of the data.
4. Publishes that data to the **MQTT Broker**.

```python
def sensor_update_loop() -> None:
    """Background loop that continually refreshes latest_data."""
    init_mqtt_client()
    while True:
        data = read_sensor_once()
        if data is not None:
            with _data_lock:
                latest_data = data
                public_view = build_public_data(latest_data)
            publish_mqtt(public_view)
        time.sleep(2)
```

### 5.3 Public Data Builder (`build_public_data`)
This is where the business logic for "privacy" lives. If the temperature is > 25°C, it's considered "sensitive" and gets encrypted.

```python
def build_public_data(raw: Dict[str, Any]) -> Dict[str, Any]:
    data = dict(raw)
    temp = data.get("temperature")
    if isinstance(temp, (int, float)) and temp > 25.0:
        data["temperature"] = encrypt_temperature(float(temp))
        data["encrypted"] = True
    else:
        data["encrypted"] = False
    return data
```

### 5.4 Simple Flask Endpoints
- `/api/sensor`: Returns the latest (potentially encrypted) reading.
- `/api/health`: Returns system status, including whether it's in hardware or simulation mode.

---

## 6. Frontend Code Walkthrough

The frontend is a React application built with Vite, located in the `sensor-dashboard` directory.

### 6.1 State Management (`App.jsx`)
The application uses several `useState` and `useEffect` hooks:
- `sensorData`: The primary state holding temp, humidity, pressure.
- `history`: An array used to populate the line charts.
- `isLoggedIn`: Tracks if the user has entered the correct passphrase.
- `connected`: Tracks MQTT connection status.

### 6.2 Data Decryption Logic
The frontend contains a reciprocal XOR decryption function. It takes the encrypted Base64 string from the backend and converts it back to a readable float.

```javascript
const decryptTemperature = (encryptedStr) => {
  try {
    // 1. Base64 Decode
    const xoredBytes = atob(encryptedStr).split('').map(c => c.charCodeAt(0));
    const key = "jomol_sensor_key";
    
    // 2. XOR Decrypt
    const plainBytes = xoredBytes.map((byte, i) => 
      byte ^ key.charCodeAt(i % key.length)
    );
    
    // 3. Convert back to string/float
    return parseFloat(String.fromCharCode(...plainBytes));
  } catch (e) {
    return null;
  }
};
```

### 6.3 Real-time Updates (MQTT)
The frontend uses `mqtt.js` to connect to the Mosquitto broker over **WebSockets (port 9001)**. 
- When a message arrives, it's parsed as JSON.
- If the data is `encrypted` and `isLoggedIn` is true, the UI decrypts it on-the-fly.
- If not logged in, it shows a "Locked" or "Encrypted" badge.

```javascript
  // Subscribe to sensor topic
  client.subscribe(MQTT_TOPIC, (err) => {
    if (!err) console.log('✓ Successfully subscribed')
  })

  // Handle incoming messages
  client.on('message', (topic, message) => {
    const data = JSON.parse(message.toString())
    setSensorData(data)
  })
```

### 6.4 Visual Components
- **`SensorCard`**: Displays a single metric with an icon and unit.
- **`HistoryChart`**: Uses `recharts` to show the last 20 readings.
- **`LoginOverlay`**: A glassmorphism modal that prompts for the passphrase (`jomol123`).

---

## 7. MQTT Communication

### 7.1 Topic Structure
The system uses a hierarchical topic structure:
`sensors/jomol/room1`

### 7.2 Broker Configuration
Mosquitto is the "postman" of the system. It is configured to:
1. Listen for **TCP** on 1883 (Backend).
2. Listen for **WebSockets** on 9001 (Frontend).
3. Use a password file for security.

### 7.3 QoS (Quality of Service)
- **Backend**: Uses **QoS 0** or **1**. Currently set to `retain=True` so that new dashboard clients get the last reading immediately without waiting for the next 2-second interval.

---

## 8. Authentication & Security

The project implements security at multiple layers:

### 8.1 MQTT Password Protection
The Mosquitto broker does not allow anonymous connections.
- **Username**: `jomol`
- **Password**: `123456`
These credentials are used by both the Python backend to publish and the React frontend to subscribe.

### 8.2 Frontend Dashboard "Lock"
Even if someone accesses the dashboard URL, they cannot see sensitive data (Temp > 25°C) unless they enter the passphrase.
- **Passphrase**: `jomol123`
- **Mechanism**: The backend sends the data *already encrypted*. The frontend only performs the decryption locally *if* the user provides the correct key that matches the XOR key used in the backend.

---

## 9. Encryption Mechanism

The XOR cipher is a symmetric encryption algorithm.

### Diagram: XOR Process

```
[Plaintext: "26.50"] 
      ↓
[Get ASCII Codes: 50, 54, 46, 53, 48]
      ↓
[XOR with Key "jomol..."]
      ↓
[Encrypted Bytes] ─────────┐
                           │ (Base64 Encode)
                           ▼
                 ["XElDXEM=" (Sent over Network)]
                           │ (Base64 Decode)
[XOR with SAME Key] <──────┘
      ↓
[ASCII Codes: 50, 54, 46, 53, 48]
      ↓
[String: "26.50"]
```

**Why XOR?**
It is extremely fast, uses very little memory, and the code is identical for both encryption and decryption.

---

## 10. Service Management

The system is designed to run 24/7 using `systemd`.

### 10.1 Service Files
- `bme280-sensor.service`: Manages the Python script.
- `sensor-dashboard.service`: Manages the React development server (or production build).

### 10.2 Useful Commands

**Check status:**
```bash
sudo systemctl status bme280-sensor
sudo systemctl status sensor-dashboard
```

**View logs (real-time):**
```bash
journalctl -u bme280-sensor -f
```

**Restart everything:**
```bash
sudo ./restart_services.sh
```

---

## 11. Troubleshooting

### 11.1 "Sensor Not Found"
- **Cause**: I2C cables are loose or I2C is not enabled in `raspi-config`.
- **Fix**: Run `ls /dev/i2c*` to check if the bus exists.

### 11.2 "MQTT Connection Refused"
- **Cause**: Mosquitto broker is not running or port 9001 is blocked by a firewall.
- **Fix**: Run `sudo systemctl restart mosquitto`.

### 11.3 Dashboard is White/Empty
- **Cause**: `npm install` was not run or failed.
- **Fix**: Go to `sensor-dashboard` and run `npm install && npm run dev`.
