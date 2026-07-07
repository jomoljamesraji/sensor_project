# Project Structure

```
jomol_sensor_project/
│
├── 📄 sensor_server.py              # Python backend server (Flask + MQTT)
│                                     # - Reads BME280 sensor via I2C
│                                     # - Serves HTTP API endpoints
│                                     # - Publishes to MQTT broker
│                                     # - Encrypts temperature when >25°C
│                                     # - Simulation mode for testing
│
├── 📄 requirements.txt              # Python dependencies
│                                     # - Flask, flask-cors
│                                     # - paho-mqtt (MQTT client)
│                                     # - smbus2, bme280 (sensor)
│
├── 📄 bme280-sensor.service         # Systemd service for backend
│                                     # - Auto-start on boot
│                                     # - Waits for mosquitto.service
│                                     # - Auto-restart on failure
│
├── 📄 sensor-dashboard.service      # Systemd service for frontend
│                                     # - Auto-start on boot
│                                     # - Depends on backend service
│
├── 📄 install_raspberry_pi.sh       # Automated installation script
│                                     # - Installs all dependencies
│                                     # - Configures I2C, MQTT
│                                     # - Sets up systemd services
│
├── 📄 manage_services.sh            # Service management utility
│                                     # - Interactive menu
│                                     # - Start/stop/restart
│                                     # - View logs and status
│
├── 📄 start.sh                      # Manual start script
├── 📄 fix_install.sh                # Fix for PEP 668 errors
├── 📄 restart_services.sh           # Quick restart script
│
├── 📄 README.md                     # Complete documentation
├── 📄 QUICK_START.md                # Quick reference guide
├── 📄 INSTALLATION_GUIDE.md         # Detailed installation steps
├── 📄 AUTO_START_SETUP.md           # Auto-start configuration guide
├── 📄 COMMANDS_CHEATSHEET.md        # Common commands reference
├── 📄 PROJECT_STRUCTURE.md          # This file
├── 📄 CONTINUE_INSTALLATION.md      # Fix guide for install errors
│
└── 📁 sensor-dashboard/             # React frontend application
    ├── 📄 package.json              # Node.js dependencies
    │                                 # - react, react-dom
    │                                 # - mqtt (MQTT client)
    │                                 # - recharts (charts)
    │                                 # - vite (build tool)
    │
    ├── 📄 vite.config.js            # Vite configuration
    │                                 # - host: 0.0.0.0 (network access)
    │                                 # - port: 3000
    │
    ├── 📄 index.html                # HTML entry point
    ├── 📄 .env.example              # Environment variables template
    │
    └── 📁 src/
        ├── 📄 main.jsx              # React entry point
        │
        ├── 📄 App.jsx               # Main application component
        │                             # - MQTT WebSocket connection
        │                             # - HTTP polling (optional)
        │                             # - Authentication logic
        │                             # - Guest/Secure view switching
        │                             # - Data decryption
        │                             # - State management
        │
        ├── 📄 App.css               # Main styles
        │                             # - Glassmorphism design
        │                             # - Dark theme
        │                             # - Responsive layout
        │
        ├── 📄 index.css             # Global styles
        │
        └── 📁 components/
            ├── 📄 SensorCard.jsx    # Sensor data card component
            │                         # - Displays current readings
            │                         # - Handles encrypted values
            │                         # - Animated icons
            │
            ├── 📄 SensorCard.css    # Card styles
            │
            ├── 📄 Chart.jsx         # Chart component (Recharts)
            │                         # - Line charts
            │                         # - Last 20 readings
            │                         # - Smooth animations
            │
            └── 📄 Chart.css         # Chart styles
```

## 🔧 Technology Stack

### Backend
- **Python 3.7+** - Main programming language
- **Flask 2.x** - Web framework for HTTP API
- **Flask-CORS** - Cross-origin resource sharing
- **paho-mqtt 1.6+** - MQTT client library
- **smbus2** - I2C communication library
- **bme280** - BME280 sensor driver
- **Base64** - Data encoding for encryption
- **JSON** - Data serialization

### Frontend
- **React 18** - UI framework with hooks
- **Vite 4.x** - Build tool and dev server
- **mqtt.js** - MQTT client for WebSocket
- **Recharts 2.x** - Charting library
- **CSS3** - Modern styling with:
  - Glassmorphism effects
  - CSS Grid & Flexbox
  - Gradients and animations
  - Responsive design

### Infrastructure
- **Mosquitto MQTT Broker** - Message broker
  - Port 1883 (MQTT protocol)
  - Port 9001 (WebSocket protocol)
  - Authentication enabled
- **Systemd** - Service management
- **I2C Protocol** - Sensor communication

## 🌐 Network Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                         Raspberry Pi                              │
│                                                                   │
│  ┌─────────────────────┐                                         │
│  │  Mosquitto Broker   │                                         │
│  │  ┌───────────────┐  │                                         │
│  │  │ Port 1883     │  │  ◄─── MQTT (TCP)                       │
│  │  │ (MQTT)        │  │                                         │
│  │  └───────────────┘  │                                         │
│  │  ┌───────────────┐  │                                         │
│  │  │ Port 9001     │  │  ◄─── MQTT over WebSocket              │
│  │  │ (WebSocket)   │  │                                         │
│  │  └───────────────┘  │                                         │
│  └──────────▲──────────┘                                         │
│             │ Publish                                             │
│             │                                                     │
│  ┌──────────┴──────────┐         ┌──────────────────┐           │
│  │  Python Backend     │         │  React Frontend  │           │
│  │  (Port 5000)        │         │  (Port 3000)     │           │
│  │                     │         │                  │           │
│  │  - HTTP API         │◄────────│  - Dashboard UI  │           │
│  │  - MQTT Publisher   │         │  - MQTT Client   │           │
│  │  - Data Encryption  │         │  - HTTP Client   │           │
│  └──────────┬──────────┘         │  - Auth Logic    │           │
│             │                     └──────────────────┘           │
│             │ I2C (0x76)                                          │
│             ▼                                                     │
│  ┌──────────────────┐                                            │
│  │   BME280 Sensor  │                                            │
│  │   Temperature    │                                            │
│  │   Humidity       │                                            │
│  │   Pressure       │                                            │
│  └──────────────────┘                                            │
│                                                                   │
└───────────────────────────────────────────────────────────────────┘
                        │
                        │ Local Network (WiFi/Ethernet)
                        │
        ┌───────────────┼───────────────┐
        │               │               │
        ▼               ▼               ▼
   ┌────────┐     ┌────────┐     ┌────────┐
   │ Phone  │     │ Tablet │     │ Laptop │
   │        │     │        │     │        │
   │ Browser│     │ Browser│     │ Browser│
   │ :3000  │     │ :3000  │     │ :3000  │
   └────────┘     └────────┘     └────────┘
```

## 📊 Data Flow

### 1. Sensor Reading (Every ~2 seconds)
```
BME280 Sensor (I2C)
    │
    │ Read via smbus2
    ▼
Python Backend
    │
    ├─► Temperature: 21.5°C
    ├─► Humidity: 50.2%
    └─► Pressure: 988.1 hPa
```

### 2. Data Processing
```
Python Backend
    │
    ├─► Check temperature
    │   │
    │   ├─► If temp > 25°C
    │   │   └─► Encrypt with XOR + Base64
    │   │       └─► "encrypted": true
    │   │
    │   └─► If temp ≤ 25°C
    │       └─► Keep as number
    │           └─► "encrypted": false
    │
    └─► Create JSON payload
        {
          "temperature": 21.5 or "<encrypted>",
          "humidity": 50.2,
          "pressure": 988.1,
          "timestamp": 1768693935.318,
          "encrypted": false or true
        }
```

### 3. Data Publishing (Dual Transport)
```
JSON Payload
    │
    ├─► MQTT Publish
    │   │
    │   ├─► Connect to localhost:1883
    │   ├─► Authenticate (jomol/123456)
    │   ├─► Publish to "sensors/jomol/room1"
    │   └─► QoS 1, No retain
    │
    └─► HTTP API
        │
        └─► Store in memory
            └─► Available at /api/sensor
```

### 4. Message Delivery
```
Mosquitto Broker
    │
    ├─► MQTT (Port 1883)
    │   └─► Python backend publishes here
    │
    └─► WebSocket (Port 9001)
        └─► Browser clients subscribe here
```

### 5. Frontend Reception
```
React Dashboard
    │
    ├─► MQTT Client (Primary)
    │   │
    │   ├─► Connect to ws://<PI_IP>:9001
    │   ├─► Authenticate (jomol/123456)
    │   ├─► Subscribe to "sensors/jomol/room1"
    │   └─► Receive messages every ~2s
    │
    └─► HTTP Client (Optional Fallback)
        │
        ├─► Poll http://<PI_IP>:5000/api/sensor
        └─► Every 2s (if enabled)
```

### 6. Data Display
```
React State Update
    │
    ├─► Guest View
    │   │
    │   ├─► If encrypted = true
    │   │   └─► Show "25+"
    │   │
    │   └─► If encrypted = false
    │       └─► Show actual value
    │
    └─► Secure View (After Login)
        │
        ├─► If encrypted = true
        │   └─► Decrypt with XOR
        │       └─► Show actual value
        │
        └─► If encrypted = false
            └─► Show actual value
```

### 7. Chart Updates
```
History Array (Last 20 readings)
    │
    ├─► Add new reading
    ├─► Remove oldest if > 20
    └─► Re-render charts
        │
        ├─► Temperature Chart
        ├─► Humidity Chart
        └─► Pressure Chart
```

## 🎨 UI Components

### Header Section
- **Title**: "Environment Sensor"
- **Subtitle**: "BME280 telemetry · live atmospheric feed"
- **Connection Status**:
  - 🟢 Connected · MQTT
  - 🟢 Connected · HTTP API
  - 🔴 Disconnected

### Authentication Bar
- **Guest Mode**: "Secure access: guest" + Login button
- **Logged In**: "Secure access: jomol" + Logout button
- **Login Modal**: Username/password form with validation

### Data Source Switcher
- **MQTT only**: Primary mode (default)
- **MQTT + HTTP**: Fallback mode with HTTP polling

### View Switcher
- **Guest Page**: Public view with encrypted data
- **Secure Page**: Requires login, shows decrypted data

### Sensor Cards (3 cards)
1. **Temperature Card**
   - Icon: Thermometer
   - Color: Red (#ff6b6b)
   - Unit: °C
   - Guest: Shows "25+" if encrypted
   - Secure: Shows actual value

2. **Humidity Card**
   - Icon: Droplet
   - Color: Teal (#4ecdc4)
   - Unit: %
   - Always shows actual value

3. **Pressure Card**
   - Icon: Gauge
   - Color: Mint (#95e1d3)
   - Unit: hPa
   - Always shows actual value

### Charts Section (3 charts)
1. **Temperature History**
   - Line chart with gradient
   - Last 20 readings
   - Guest: Capped at 25°C
   - Secure: Full range

2. **Humidity History**
   - Line chart with gradient
   - Last 20 readings
   - Full range always

3. **Pressure History**
   - Line chart with gradient
   - Last 20 readings
   - Full range always

### Footer Section
- **Last Update**: Timestamp of latest reading
- **Server Link**: HTTP API URL
- **MQTT Link**: WebSocket URL
- **Credits**: "Made with ❤️ by Jomol"

## 🔐 Security Features

### Authentication
- **Login System**: Username/password authentication
- **Session Management**: Login state persisted in React state
- **View Protection**: Secure page requires authentication
- **Modal Dialog**: Clean login interface

### Data Encryption
- **Algorithm**: XOR cipher with custom key
- **Encoding**: Base64 (URL-safe)
- **Trigger**: Temperature > 25°C
- **Key**: `jomol_sensor_key`
- **Client-Side Decryption**: JavaScript implementation

### Network Security
- **MQTT Authentication**: Username/password required
- **CORS Enabled**: For cross-origin requests
- **Local Network**: Designed for trusted LAN
- **No HTTPS**: Suitable for local use only

### Security Notes
- ⚠️ Default credentials should be changed for production
- ⚠️ Encryption is for demonstration, not cryptographic security
- ⚠️ Use HTTPS and proper auth for internet-facing deployments
- ⚠️ MQTT credentials transmitted in plaintext over WebSocket

## 🔄 State Management

### Backend State (Python)
```python
latest_sensor_data = {
    "temperature": float or str,
    "humidity": float,
    "pressure": float,
    "timestamp": float,
    "encrypted": bool
}
```

### Frontend State (React)
```javascript
sensorData = {
    temperature: number or string,
    humidity: number,
    pressure: number,
    timestamp: number,
    encrypted: boolean
}

history = [
    { timestamp, temperature, humidity, pressure },
    // ... last 20 readings
]

connected = boolean          // MQTT/HTTP connection status
dataSource = 'mqtt' | 'http' | 'none'
httpPollingEnabled = boolean // HTTP fallback toggle
loggedIn = boolean          // Authentication state
activeView = 'guest' | 'secure'
```

