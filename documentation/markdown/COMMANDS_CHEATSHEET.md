# Commands Cheat Sheet

## 🚀 Initial Setup (One-Time)

```bash
# 1. Copy project to Raspberry Pi (from your computer)
scp -r jomol_sensor_project pi@<RASPBERRY_PI_IP>:~/

# 2. SSH into Raspberry Pi
ssh pi@<RASPBERRY_PI_IP>

# 3. Navigate to project
cd ~/jomol_sensor_project

# 4. Run installation (installs ALL dependencies + auto-start setup)
chmod +x install_raspberry_pi.sh
./install_raspberry_pi.sh

# 5. Reboot
sudo reboot
```

## ▶️ Starting the Application

### Option 1: Using Systemd Services (Auto-Start Enabled)
```bash
sudo systemctl start bme280-sensor.service
sudo systemctl start sensor-dashboard.service
```

### Option 2: Using Service Manager (Interactive Menu)
```bash
./manage_services.sh
```

### Option 3: Manual Start
```bash
./start.sh
```

## 🛑 Stopping the Application

### Using Systemd
```bash
sudo systemctl stop bme280-sensor.service
sudo systemctl stop sensor-dashboard.service
```

### Manual Stop
```bash
# Press Ctrl+C in the terminal where ./start.sh is running
```

## 🔄 Restarting Services

```bash
sudo systemctl restart bme280-sensor.service
sudo systemctl restart sensor-dashboard.service
```

## 📊 Checking Status

```bash
# Check if services are running
sudo systemctl status bme280-sensor.service
sudo systemctl status sensor-dashboard.service
sudo systemctl status mosquitto.service

# Check I2C devices
sudo i2cdetect -y 1

# Get Raspberry Pi IP address
hostname -I
```

## 📡 MQTT Commands

```bash
# Subscribe to sensor topic (with authentication)
mosquitto_sub -h localhost -p 1883 -u jomol -P 123456 -t sensors/jomol/room1 -v

# Publish test message
mosquitto_pub -h localhost -p 1883 -u jomol -P 123456 -t sensors/jomol/room1 -m '{"test": 123}'

# Check Mosquitto status
sudo systemctl status mosquitto

# Restart Mosquitto
sudo systemctl restart mosquitto

# View Mosquitto logs
sudo journalctl -u mosquitto -n 50

# Test MQTT connection (no auth)
mosquitto_sub -h localhost -t sensors/jomol/room1 -v
# Should fail with "not authorised" if auth is configured correctly
```

## 📝 Viewing Logs

```bash
# Backend logs (real-time)
sudo journalctl -u bme280-sensor.service -f

# Frontend logs (real-time)
sudo journalctl -u sensor-dashboard.service -f

# Mosquitto logs (real-time)
sudo journalctl -u mosquitto -f

# Last 50 lines of backend logs
sudo journalctl -u bme280-sensor.service -n 50

# Last 50 lines of frontend logs
sudo journalctl -u sensor-dashboard.service -n 50

# Check for MQTT connection errors
sudo journalctl -u bme280-sensor.service | grep -i mqtt

# Check for MQTT publishing
sudo journalctl -u bme280-sensor.service | grep -i "publishing"
```

## 🔧 Auto-Start Configuration

### Enable Auto-Start on Boot
```bash
sudo systemctl enable bme280-sensor.service
sudo systemctl enable sensor-dashboard.service
```

### Disable Auto-Start
```bash
sudo systemctl disable bme280-sensor.service
sudo systemctl disable sensor-dashboard.service
```

### Check if Auto-Start is Enabled
```bash
sudo systemctl is-enabled bme280-sensor.service
sudo systemctl is-enabled sensor-dashboard.service
```

## 🌐 Accessing the Dashboard

```bash
# Get your Raspberry Pi's IP
hostname -I

# Access from browser:
# http://<RASPBERRY_PI_IP>:3000
```

## 🔍 Troubleshooting Commands

### I2C Issues
```bash
# Check if I2C is enabled
lsmod | grep i2c

# Scan I2C bus
sudo i2cdetect -y 1

# Add user to i2c group
sudo usermod -a -G i2c $USER
# Then logout and login again
```

### MQTT Issues
```bash
# Check if Mosquitto is running
sudo systemctl status mosquitto

# Test MQTT subscription (should see messages every ~2s)
mosquitto_sub -h localhost -p 1883 -u jomol -P 123456 -t sensors/jomol/room1 -v

# Check if backend can connect to MQTT
sudo journalctl -u bme280-sensor.service | grep -i "mqtt"

# Look for connection errors
sudo journalctl -u bme280-sensor.service | grep -i "failed to connect"

# Verify Mosquitto config
cat /etc/mosquitto/conf.d/websockets.conf
cat /etc/mosquitto/conf.d/auth.conf

# Check Mosquitto password file
sudo cat /etc/mosquitto/passwd

# Restart Mosquitto
sudo systemctl restart mosquitto

# Check WebSocket listener
netstat -tuln | grep 9001
```

### Port Issues
```bash
# Check what's using port 5000 (Backend)
sudo lsof -i :5000

# Check what's using port 3000 (Frontend)
sudo lsof -i :3000

# Check what's using port 1883 (MQTT)
sudo lsof -i :1883

# Check what's using port 9001 (MQTT WebSocket)
sudo lsof -i :9001

# Kill process on port 5000
sudo lsof -ti:5000 | xargs kill -9

# Kill process on port 3000
sudo lsof -ti:3000 | xargs kill -9
```

### Service Issues
```bash
# Reload systemd after editing service files
sudo systemctl daemon-reload

# Reset failed services
sudo systemctl reset-failed

# Check service dependencies
systemctl list-dependencies bme280-sensor.service

# Verify service starts after Mosquitto
systemctl show bme280-sensor.service | grep After
```

### Dashboard Issues
```bash
# Check browser console for MQTT messages
# Open DevTools → Console
# Look for: "📩 MQTT message received:"

# Check WebSocket connection
# Open DevTools → Network → WS tab
# Should see connection to ws://<IP>:9001

# Test HTTP API directly
curl http://localhost:5000/api/sensor

# Check if data is encrypted
curl http://localhost:5000/api/sensor | grep encrypted
```

## 🔄 Updating the Application

```bash
cd ~/jomol_sensor_project

# Pull latest changes (if using git)
git pull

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

## 🗑️ Uninstalling

```bash
# Stop and disable services
sudo systemctl stop bme280-sensor.service sensor-dashboard.service
sudo systemctl disable bme280-sensor.service sensor-dashboard.service

# Remove service files
sudo rm /etc/systemd/system/bme280-sensor.service
sudo rm /etc/systemd/system/sensor-dashboard.service

# Reload systemd
sudo systemctl daemon-reload

# Remove project directory
rm -rf ~/jomol_sensor_project
```

## 📱 Quick Access URLs

Replace `<IP>` with your Raspberry Pi's IP address (e.g., 192.168.2.225):

- **Dashboard**: `http://<IP>:3000`
- **Backend API**: `http://<IP>:5000/api/sensor`
- **Health Check**: `http://<IP>:5000/api/health`
- **MQTT (TCP)**: `mqtt://<IP>:1883` (for MQTT clients)
- **MQTT (WebSocket)**: `ws://<IP>:9001` (for browsers)

### Example URLs
- Dashboard: `http://192.168.2.225:3000`
- API: `http://192.168.2.225:5000/api/sensor`
- MQTT WS: `ws://192.168.2.225:9001`

## 🎯 Most Common Commands

```bash
# Start everything
sudo systemctl start bme280-sensor.service sensor-dashboard.service

# Stop everything
sudo systemctl stop bme280-sensor.service sensor-dashboard.service

# Check status
sudo systemctl status bme280-sensor.service sensor-dashboard.service

# View logs
./manage_services.sh  # Then select option 5

# Get IP address
hostname -I
```

