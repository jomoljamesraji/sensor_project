# BME280 Sensor Monitoring System

Real-time temperature, humidity, and pressure monitoring system using BME280 sensor connected to Raspberry Pi via I2C, with a React dashboard accessible from any device on the local network.

## ✨ Key Features

- 🌡️ **Real-time Monitoring**: Live sensor data updates via MQTT (every ~2 seconds)
- 📊 **Interactive Dashboard**: Beautiful React-based UI with real-time charts
- 🔐 **Secure Access**: Guest and secure views with authentication
- 🔒 **Data Encryption**: Temperature encryption for sensitive readings (>25°C)
- 📡 **MQTT + HTTP**: Dual data transport with switchable modes
- 🎨 **Responsive Design**: Works on desktop, tablet, and mobile
- 🚀 **Auto-Start**: Systemd services for automatic startup on boot
- 🔄 **Fallback Mode**: HTTP polling backup when MQTT is unavailable
- 📱 **Network Accessible**: Access from any device on your local network

## 📋 Requirements

### Hardware
- Raspberry Pi (any model with I2C support)
- BME280 Sensor
- Jumper wires
- MicroSD card (8GB+ recommended)
- Power supply for Raspberry Pi

### Software (Auto-installed by setup script)
- Raspberry Pi OS (Bullseye or newer)
- Python 3.7+
- Node.js 18.x
- Mosquitto MQTT Broker
- All dependencies listed in `requirements.txt` and `package.json`

## 🔌 Hardware Connections (I2C)

Connect the BME280 sensor to your Raspberry Pi as follows:

| BME280 Pin | Raspberry Pi Pin | Description |
|------------|------------------|-------------|
| VIN        | 3.3V (Pin 1 or 17) | Power |
| GND        | GND (Pin 6)      | Ground |
| SDA        | GPIO 2 (Pin 3)   | I2C Data |
| SCL        | GPIO 3 (Pin 5)   | I2C Clock |

## 🏗️ System Architecture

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
│  └────────────▲─────────────────────────────▲──────────────────┘    │
│               │                              │                       │
│               │ Publish                      │ Subscribe             │
│  ┌────────────┴──────────────┐  ┌───────────┴──────────────┐       │
│  │   PYTHON BACKEND          │  │   REACT FRONTEND         │       │
│  │   (sensor_server.py)      │  │   (sensor-dashboard)     │       │
│  │   Port: 5000              │  │   Port: 3000             │       │
│  │  ┌─────────────────────┐  │  │  ┌────────────────────┐ │       │
│  │  │ Data Encryption     │  │  │  │ Data Decryption    │ │       │
│  │  └─────────────────────┘  │  │  └────────────────────┘ │       │
│  └───────────┬───────────────┘  └──────────────────────────┘       │
│              │ I2C                                                   │
│              ▼                                                       │
│  ┌──────────────────────────┐                                       │
│  │     BME280 SENSOR        │                                       │
│  └──────────────────────────┘                                       │
└───────────────────────────────────────────────────────────────────────┘
```

## 🚀 Setup Instructions

### Quick Installation (Recommended)

1. **Copy the project folder to your Raspberry Pi `Downloads` directory**

   On your computer (replace `<USERNAME>` and `<RASPBERRY_PI_IP>`):

   ```bash
   scp -r jomol_sensor_project <USERNAME>@<RASPBERRY_PI_IP>:~/Downloads/
   ```

   Here `<USERNAME>` is the Linux user account you use to log in to your Raspberry Pi.
   For example, if your Pi user is `jomol`, you would run:

   ```bash
   scp -r jomol_sensor_project jomol@<RASPBERRY_PI_IP>:~/Downloads/
   ```

2. **SSH into your Raspberry Pi**

   ```bash
   ssh <USERNAME>@<RASPBERRY_PI_IP>
   ```

3. **Change into the project directory**

   ```bash
   cd ~/Downloads/jomol_sensor_project
   ```

4. **Run the automated installation script** (installs ALL dependencies and sets up auto-start **by default**):

   ```bash
   # Make the script executable
   chmod +x install_raspberry_pi.sh

   # Run the installation
   ./install_raspberry_pi.sh
   ```

This script will:
- ✅ Update system packages
- ✅ Install Python 3 and pip
- ✅ Install Node.js 18.x and npm
- ✅ Install all Python dependencies from `requirements.txt`
- ✅ Install the Python MQTT client (`paho-mqtt`) for the backend
- ✅ Install all Node.js dependencies for the React dashboard
- ✅ Install the MQTT client library (`mqtt`) for the React dashboard
- ✅ Enable the I2C interface
- ✅ Set up I2C permissions
- ✅ Help you configure auto-start on boot (systemd services)

After installation, **reboot your Raspberry Pi**:
```bash
sudo reboot
```

> **Example for your setup:** if your Raspberry Pi user is `jomol` and you copied the project to `~/Downloads`, your working directory will be:
>
> ```bash
> cd ~/Downloads/jomol_sensor_project
> ```

### Manual Installation (Alternative)

If you prefer to install everything step by step instead of using `install_raspberry_pi.sh`:

#### 1. Enable I2C on Raspberry Pi

```bash
sudo raspi-config
```

- Navigate to: `Interface Options` → `I2C` → `Enable`
- Reboot: `sudo reboot`

#### 2. Verify I2C Connection

```bash
sudo i2cdetect -y 1
```

You should see the BME280 address (usually `0x76` or `0x77`)

#### 3. Install System Dependencies

```bash
# Update system packages
sudo apt-get update
sudo apt-get install -y python3 python3-pip python3-dev i2c-tools git curl
```

#### 4. Install Node.js 18.x

```bash
# Install Node.js 18.x
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs

# Verify installation
node --version
npm --version
```

#### 5. Install Python Dependencies

```bash
pip3 install -r requirements.txt --user
```

#### 6. Install Frontend Dependencies

```bash
cd sensor-dashboard
npm install
cd ..
```

> **Note:** The React dashboard now gets live data over **MQTT**. The backend still exposes the HTTP API (`/api/sensor`, `/api/health`) for debugging and other tools, but the dashboard itself subscribes to an MQTT topic.

---

## 📡 MQTT Broker Setup (Required for Live Dashboard)

To deliver live sensor data to the React dashboard, you need an **MQTT broker with WebSocket support** running on the Raspberry Pi. The code assumes:

- MQTT (binary protocol) on port **1883** (for Python backend)
- MQTT over WebSockets on port **9001** (for the browser/React app)
- A topic like `sensors/jomol/room1`
- Authentication with username `jomol` and password `123456`

### 1. Install Mosquitto and tools

```bash
sudo apt-get update
sudo apt-get install -y mosquitto mosquitto-clients
```

Enable and start the Mosquitto service so it runs on every boot:

```bash
sudo systemctl enable mosquitto
sudo systemctl start mosquitto
```

### 2. Configure Authentication

Create a password file for MQTT authentication:

```bash
sudo mosquitto_passwd -c /etc/mosquitto/passwd jomol
# Enter password: 123456 (or your preferred password)
```

Create authentication config:

```bash
sudo nano /etc/mosquitto/conf.d/auth.conf
```

Paste the following:

```text
password_file /etc/mosquitto/passwd
allow_anonymous false
```

### 3. Enable WebSockets on port 9001

Create a WebSocket config file for Mosquitto:

```bash
sudo nano /etc/mosquitto/conf.d/websockets.conf
```

Paste the following lines:

```text
listener 1883
protocol mqtt

listener 9001
protocol websockets
```

Save and exit (`Ctrl+O`, `Enter`, `Ctrl+X`), then restart Mosquitto:

```bash
sudo systemctl restart mosquitto
```

### 4. Verify MQTT is working

In one terminal, subscribe to the topic with authentication:

```bash
mosquitto_sub -h localhost -p 1883 -u jomol -P 123456 -t sensors/jomol/room1 -v
```

Then, when the backend is running, you should start seeing JSON messages printed every ~2 seconds (temperature, humidity, pressure, encrypted flag, timestamp).

**Important**: The systemd service file has been configured to ensure the sensor service waits for Mosquitto to start. This prevents connection errors on boot.

---

## 🎯 Running the Application

### Option 1: Run Everything Manually (for testing)

This is useful the first time, to see everything working before relying on auto-start.

1. **Start the MQTT broker (Mosquitto)**

   Normally Mosquitto is already running as a service after installation, but you can make sure with:

   ```bash
   sudo systemctl start mosquitto
   sudo systemctl status mosquitto
   ```

2. **Terminal 1 – Start the Python backend (sensor server):**

   From the project root (for example `~/Downloads/jomol_sensor_project`):

   ```bash
   cd ~/Downloads/jomol_sensor_project   # adjust if your path is different
   python3 sensor_server.py
   ```

   This will:

   - Read data from the BME280 (or simulate data if no sensor is found)
   - Expose HTTP endpoints on port **5000**
   - Publish each reading as JSON to the MQTT topic `sensors/jomol/room1` on `localhost:1883`

3. **Terminal 2 – Start the React frontend (dashboard):**

   Open another terminal on the Pi, then:

   ```bash
   cd ~/Downloads/jomol_sensor_project/sensor-dashboard
   npm run dev
   ```

   This starts the Vite dev server (by default on port **3000**). The dashboard will:

   - Connect to MQTT over WebSockets at `ws://<RASPBERRY_PI_IP>:9001` (or `ws://localhost:9001` on the Pi itself)
   - Subscribe to the topic `sensors/jomol/room1`
   - Update the cards and charts whenever a new MQTT message arrives

> **Note:** The backend still serves `/api/sensor` and `/api/health` over HTTP, but the dashboard itself uses **MQTT**, not HTTP polling, for live updates.

## 🌐 Accessing the Dashboard

### On the Raspberry Pi itself:

- Backend API (for debugging): `http://localhost:5000`
- Frontend Dashboard: `http://localhost:3000`

### From Other Devices on the Network:

1. Find your Raspberry Pi's IP address:
```bash
hostname -I
```

2. Access from any device on the same network (laptop, phone, tablet):

- Backend API (optional, for debugging): `http://<RASPBERRY_PI_IP>:5000`
- Frontend Dashboard (what normal users see): `http://<RASPBERRY_PI_IP>:3000`

### Do I need to configure anything for the frontend?

For a normal setup on your home network **you usually do not need to change any config files**:

- The dashboard automatically connects to:
  - `ws://<current-hostname>:9001` for MQTT
  - `http://<current-hostname>:5000` for the optional HTTP API

So if you open `http://<RASPBERRY_PI_IP>:3000` in your browser, it will talk to the same Pi for MQTT and HTTP.

Advanced:

- If you ever run the backend or MQTT broker on a *different* machine or port, you can override the defaults using environment variables in `sensor-dashboard/.env`:

  ```bash
  VITE_SERVER_URL=http://<BACKEND_HOST>:5000
  VITE_MQTT_URL=ws://<BROKER_HOST>:9001
  VITE_MQTT_TOPIC=sensors/jomol/room1
  ```

## 📊 API Endpoints and MQTT Topics

Even though the dashboard uses MQTT for live updates, the backend still exposes HTTP API endpoints that are useful for debugging or for other tools.

### HTTP API

- `GET /api/sensor` – Get the latest sensor reading as JSON
- `GET /api/health` – Health check endpoint (includes latest reading and status info)

Example `GET /api/sensor` response (when temperature is high and encrypted):

```json
{
  "temperature": "<encrypted-string>",
  "humidity": 55.2,
  "pressure": 1013.4,
  "timestamp": 1700000000.123,
  "encrypted": true
}
```

### MQTT Topic

- Topic: `sensors/jomol/room1` (configurable in `sensor_server.py` and the React app)

The backend publishes a JSON message to this topic approximately every 2 seconds with the same structure as `/api/sensor`. The React dashboard subscribes to this topic over WebSockets.

## 🛠️ Troubleshooting

### I2C Not Detected
```bash
# Check if I2C is enabled
lsmod | grep i2c

# Install I2C tools
sudo apt-get install -y i2c-tools

# Check I2C devices
sudo i2cdetect -y 1
```

### Permission Denied for I2C
```bash
sudo usermod -a -G i2c $USER
# Logout and login again
```

### Port Already in Use
```bash
# Kill process on port 5000
sudo lsof -ti:5000 | xargs kill -9

# Kill process on port 3000
sudo lsof -ti:3000 | xargs kill -9
```

### Firewall Issues
```bash
# Allow ports through firewall
sudo ufw allow 5000
sudo ufw allow 3000
```

## 📱 Dashboard Features

### Data Display
- ✅ **Real-time Updates**: MQTT-based live data (every ~2 seconds)
- ✅ **Three Metrics**: Temperature (°C), Humidity (%), Pressure (hPa)
- ✅ **Historical Charts**: Last 20 readings with smooth animations
- ✅ **Connection Status**: Live indicator showing MQTT/HTTP connection state
- ✅ **Responsive Design**: Works on desktop, tablet, and mobile devices

### Authentication & Security
- ✅ **Guest View**: Public access with encrypted temperature display (shows "25+" when >25°C)
- ✅ **Secure View**: Login required (username: `jomol`, password: `123456`)
- ✅ **Decrypted Data**: Full temperature readings visible after authentication
- ✅ **XOR Encryption**: Temperature data encrypted with custom key when >25°C
- ✅ **Session Management**: Login/logout functionality with modal dialog

### Data Transport
- ✅ **MQTT Primary**: WebSocket-based MQTT for real-time updates
- ✅ **HTTP Fallback**: Optional HTTP polling for reliability
- ✅ **Switchable Modes**: Toggle between "MQTT only" and "MQTT + HTTP"
- ✅ **Auto-Reconnect**: Automatic reconnection on network issues
- ✅ **Dual Protocol**: Backend publishes to both MQTT and HTTP API

### Developer Features
- ✅ **Simulation Mode**: Works without physical sensor (generates random data)
- ✅ **Debug Logging**: Console logs for MQTT connection and message flow
- ✅ **Environment Variables**: Configurable via `.env` file
- ✅ **Service Management**: Systemd integration for production deployment

## 🔧 Development

### Testing Without Hardware

The backend runs in simulation mode if the BME280 sensor is not detected, generating random data for testing.

### Project Structure

```
jomol_sensor_project/
├── 📄 sensor_server.py              # Python backend (Flask + MQTT publisher)
├── 📄 requirements.txt              # Python dependencies
├── 📄 bme280-sensor.service         # Systemd service for backend
├── 📄 sensor-dashboard.service      # Systemd service for frontend
├── 📄 install_raspberry_pi.sh       # Automated installation script
├── 📄 manage_services.sh            # Service management utility
├── 📄 start.sh                      # Manual start script
├── 📄 README.md                     # Main documentation (this file)
├── 📄 QUICK_START.md                # Quick reference guide
├── 📄 INSTALLATION_GUIDE.md         # Detailed installation steps
├── 📄 AUTO_START_SETUP.md           # Auto-start configuration guide
├── 📄 COMMANDS_CHEATSHEET.md        # Common commands reference
├── 📄 PROJECT_STRUCTURE.md          # Architecture documentation
└── 📁 sensor-dashboard/             # React frontend application
    ├── 📄 package.json              # Node.js dependencies
    ├── 📄 vite.config.js            # Vite build configuration
    ├── 📄 index.html                # HTML entry point
    ├── 📄 .env.example              # Environment variables template
    └── 📁 src/
        ├── 📄 main.jsx              # React entry point
        ├── 📄 App.jsx               # Main app (MQTT, auth, views)
        ├── 📄 App.css               # Main styles
        ├── 📄 index.css             # Global styles
        └── 📁 components/
            ├── 📄 SensorCard.jsx    # Sensor data card component
            ├── 📄 SensorCard.css    # Card styles
            ├── 📄 Chart.jsx         # Chart component (Recharts)
            └── 📄 Chart.css         # Chart styles
```

## 🔄 Auto-Start on Boot

When you run `install_raspberry_pi.sh`, systemd services for the backend and frontend are **automatically** configured and enabled. After installation and a reboot, the system will start both services on every boot.

### Service Management

Use the service management script for easy control:

```bash
chmod +x manage_services.sh
./manage_services.sh
```

This provides a menu to:
    - Start/Stop/Restart services
    - View service status
    - View logs

### Manual Service Commands

```bash
# Start services
sudo systemctl start bme280-sensor.service
sudo systemctl start sensor-dashboard.service

# Stop services
sudo systemctl stop bme280-sensor.service
sudo systemctl stop sensor-dashboard.service

# Restart services
sudo systemctl restart bme280-sensor.service
sudo systemctl restart sensor-dashboard.service

# Check status
sudo systemctl status bme280-sensor.service
sudo systemctl status sensor-dashboard.service

# View logs
sudo journalctl -u bme280-sensor.service -f
sudo journalctl -u sensor-dashboard.service -f

# (Auto-start is enabled by the installer; disabling it is not the recommended path.)
```

## 🔐 Default Credentials

**MQTT Broker:**
- Username: `jomol`
- Password: `123456`

**Dashboard Login (Secure View):**
- Username: `jomol`
- Password: `123456`

**⚠️ Security Note**: These are default credentials for local network use. For production deployment, change these credentials in:
- MQTT: `/etc/mosquitto/passwd`
- Dashboard: `sensor-dashboard/src/App.jsx` (handleLogin function)
- Backend: `sensor_server.py` (MQTT_USERNAME, MQTT_PASSWORD)

## 🎨 UI Customization

The dashboard includes:
- **Modern glassmorphism design** with gradient backgrounds
- **Dark theme** optimized for readability
- **Animated charts** with smooth transitions
- **Responsive layout** that adapts to screen size
- **Status indicators** for connection state
- **Modal dialogs** for authentication
- **Footer** with connection info and credits

## 🔧 Configuration

### Backend Configuration (`sensor_server.py`)

```python
# MQTT Settings
MQTT_BROKER_HOST = 'localhost'
MQTT_BROKER_PORT = 1883
MQTT_TOPIC = 'sensors/jomol/room1'
MQTT_USERNAME = 'jomol'
MQTT_PASSWORD = '123456'

# Encryption Settings
ENCRYPTION_KEY = 'jomol_sensor_key'
TEMPERATURE_THRESHOLD = 25.0  # Encrypt if temp > 25°C
```

### Frontend Configuration (`sensor-dashboard/.env`)

```bash
VITE_SERVER_URL=http://192.168.2.225:5000
VITE_MQTT_URL=ws://192.168.2.225:9001
VITE_MQTT_TOPIC=sensors/jomol/room1
VITE_MQTT_USERNAME=jomol
VITE_MQTT_PASSWORD=123456
```

## 📝 License

MIT License - Feel free to use and modify as needed.

## 👨‍💻 Credits

Made with ❤️ by Jomol

