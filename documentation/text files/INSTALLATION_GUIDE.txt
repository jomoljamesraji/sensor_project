# Complete Installation Guide for Raspberry Pi

## 📦 What Gets Installed

This guide covers the complete installation of the BME280 Sensor Monitoring System on your Raspberry Pi, including:

- ✅ **System Dependencies**: Python 3, pip, i2c-tools, git, curl
- ✅ **Node.js 18.x**: JavaScript runtime for React frontend
- ✅ **npm**: Node package manager
- ✅ **Mosquitto MQTT Broker**: Message broker with WebSocket support
- ✅ **MQTT Authentication**: Username/password configuration
- ✅ **Python Libraries**: Flask, paho-mqtt, BME280 sensor library
- ✅ **React Application**: Frontend dashboard with MQTT client
- ✅ **I2C Configuration**: Enable and configure I2C interface
- ✅ **Auto-Start Services**: Systemd services for automatic startup

## 🚀 One-Command Installation (Recommended)

### Step 1: Copy Project to Raspberry Pi

From your computer, copy the entire folder to your Raspberry Pi:

```bash
# Using SCP (replace with your Pi's IP address)
scp -r jomol_sensor_project pi@192.168.1.100:~/

# Or copy via USB drive, then on the Pi:
cp -r /media/usb/jomol_sensor_project ~/
```

### Step 2: SSH into Raspberry Pi

```bash
ssh pi@192.168.1.100
```

### Step 3: Navigate to Project Directory

```bash
cd ~/jomol_sensor_project
```

### Step 4: Run Installation Script

```bash
chmod +x install_raspberry_pi.sh
./install_raspberry_pi.sh
```

The script will:
1. Update system packages
2. Install Python 3 and development tools
3. Install Node.js 18.x and npm
4. Install Mosquitto MQTT broker
5. Configure Mosquitto with WebSocket support (port 9001)
6. Set up MQTT authentication (username: jomol, password: 123456)
7. Install all Python dependencies (Flask, paho-mqtt, BME280, etc.)
8. Install all React dependencies (React, mqtt.js, Recharts, etc.)
9. Enable I2C interface
10. Configure I2C permissions
11. Ask if you want to enable auto-start on boot
12. Set up systemd services with proper dependencies (if you choose auto-start)

### Step 5: Reboot

After installation completes, reboot your Raspberry Pi:

```bash
sudo reboot
```

### Step 6: Start Services

After reboot, SSH back in and start the services:

**If you enabled auto-start:**
```bash
cd ~/jomol_sensor_project
sudo systemctl start bme280-sensor.service
sudo systemctl start sensor-dashboard.service
```

**Or use the service manager:**
```bash
cd ~/jomol_sensor_project
chmod +x manage_services.sh
./manage_services.sh
```

**Or start manually:**
```bash
cd ~/jomol_sensor_project
./start.sh
```

## 🔧 What Each Dependency Does

### System Dependencies

| Package | Purpose |
|---------|---------|
| `python3` | Python runtime for backend server |
| `python3-pip` | Python package installer |
| `python3-dev` | Python development headers |
| `i2c-tools` | I2C bus utilities (i2cdetect, etc.) |
| `git` | Version control (optional) |
| `curl` | Download Node.js installer |

### Node.js Dependencies (Installed via npm)

| Package | Purpose |
|---------|---------|
| `react` | UI framework |
| `react-dom` | React DOM renderer |
| `vite` | Build tool and dev server |
| `mqtt` | MQTT client for WebSocket connections |
| `recharts` | Charting library for graphs |
| `@vitejs/plugin-react` | Vite React plugin |

### Python Dependencies (Installed via pip)

| Package | Purpose |
|---------|---------|
| `Flask` | Web framework for API server |
| `flask-cors` | Enable CORS for network access |
| `paho-mqtt` | MQTT client library |
| `smbus2` | I2C communication library |
| `bme280` | BME280 sensor driver |

### System Services

| Service | Purpose |
|---------|---------|
| `mosquitto` | MQTT broker (ports 1883, 9001) |
| `bme280-sensor` | Backend sensor server |
| `sensor-dashboard` | Frontend web server |

## 🔍 Verifying Installation

### Check Node.js Installation

```bash
node --version   # Should show v18.x.x
npm --version    # Should show 9.x.x or higher
```

### Check Python Installation

```bash
python3 --version   # Should show Python 3.x.x
pip3 --version      # Should show pip version
```

### Check I2C

```bash
# List I2C devices
sudo i2cdetect -y 1

# Should show BME280 at address 0x76 or 0x77
```

### Check Services (if auto-start enabled)

```bash
sudo systemctl status mosquitto.service
sudo systemctl status bme280-sensor.service
sudo systemctl status sensor-dashboard.service
# All should show "active (running)"
```

### Verify MQTT Broker

```bash
# Test MQTT subscription (should see messages every ~2 seconds)
mosquitto_sub -h localhost -p 1883 -u jomol -P 123456 -t sensors/jomol/room1 -v

# Expected output:
# sensors/jomol/room1 {"temperature": 21.24, "humidity": 50.18, "pressure": 988.11, ...}
```

### Check Service Dependencies

```bash
# Verify backend waits for Mosquitto
systemctl show bme280-sensor.service | grep After
# Should include "mosquitto.service"
```

### Check Logs

```bash
# Mosquitto logs
sudo journalctl -u mosquitto -n 20

# Backend logs (should show MQTT publishing)
sudo journalctl -u bme280-sensor.service -n 30
# Look for: "✓ MQTT publishing enabled" and "Publishing to MQTT: {...}"

# Frontend logs
sudo journalctl -u sensor-dashboard.service -n 20
```

## 🌐 Accessing the Dashboard

Find your Raspberry Pi's IP address:

```bash
hostname -I
```

Then access from any device on the same network:

- **Dashboard**: `http://<RASPBERRY_PI_IP>:3000`
- **Backend API**: `http://<RASPBERRY_PI_IP>:5000`
- **MQTT WebSocket**: `ws://<RASPBERRY_PI_IP>:9001`

Example: `http://192.168.2.225:3000`

### What You Should See

- ✅ Temperature, Humidity, and Pressure cards with current readings
- ✅ Real-time charts updating every ~2 seconds
- ✅ Green "Connected · MQTT" status indicator
- ✅ Data source switcher (MQTT only / MQTT + HTTP)
- ✅ Login button for secure view
- ✅ Footer with connection info and "Made with ❤️ by Jomol"

### Test Browser Console

Open DevTools → Console (F12) and look for:
```
✓ MQTT WebSocket connected to: ws://192.168.2.225:9001
  Subscribing to topic: sensors/jomol/room1
✓ Successfully subscribed to: sensors/jomol/room1
📩 MQTT message received: sensors/jomol/room1 {"temperature": ...}
```

These logs confirm MQTT is working correctly.

### Test Authentication

1. Click the **"Login"** button
2. Enter credentials:
   - Username: `jomol`
   - Password: `123456`
3. Click **"Secure Page"** tab
4. Verify you can see decrypted temperature data (if temp > 25°C)

## 🛠️ Managing Services

### Using the Service Manager (Easiest)

```bash
./manage_services.sh
```

This provides an interactive menu to:
- Start/Stop/Restart services
- View status
- View logs
- Enable/Disable auto-start

### Manual Commands

```bash
# Start
sudo systemctl start bme280-sensor.service
sudo systemctl start sensor-dashboard.service

# Stop
sudo systemctl stop bme280-sensor.service
sudo systemctl stop sensor-dashboard.service

# Restart
sudo systemctl restart bme280-sensor.service
sudo systemctl restart sensor-dashboard.service

# Status
sudo systemctl status bme280-sensor.service
sudo systemctl status sensor-dashboard.service

# Logs
sudo journalctl -u bme280-sensor.service -f
sudo journalctl -u sensor-dashboard.service -f
```

## 📝 Installation Locations

- **Project**: `~/jomol_sensor_project/`
- **Python packages**: `~/.local/lib/python3.x/site-packages/`
- **Node modules**: `~/jomol_sensor_project/sensor-dashboard/node_modules/`
- **Service files**: `/etc/systemd/system/`

## 🔄 Updating the Application

To update after making changes:

```bash
cd ~/jomol_sensor_project

# Update Python dependencies
pip3 install -r requirements.txt --user --upgrade

# Update Node dependencies
cd sensor-dashboard
npm install
cd ..

# Restart services
sudo systemctl restart bme280-sensor.service
sudo systemctl restart sensor-dashboard.service
```

## ❓ Troubleshooting

See the main README.md for troubleshooting tips.

