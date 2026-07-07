# Quick Start Guide

## 🚀 On Raspberry Pi

### 1. Copy the entire folder to your Raspberry Pi

```bash
# From your computer, use SCP (replace with your Pi's IP and username)
scp -r jomol_sensor_project jomol@192.168.2.225:~/Downloads/
```

### 2. SSH into your Raspberry Pi

```bash
ssh jomol@192.168.2.225
```

### 3. Navigate to the project folder

```bash
cd ~/Downloads/jomol_sensor_project
```

### 4. Run the installation script (installs everything!)

```bash
chmod +x install_raspberry_pi.sh
./install_raspberry_pi.sh
```

This will install:
- ✅ All system dependencies (Python, Node.js, i2c-tools)
- ✅ Mosquitto MQTT broker with WebSocket support
- ✅ MQTT authentication (username: jomol, password: 123456)
- ✅ Python dependencies (Flask, paho-mqtt, BME280 driver)
- ✅ Frontend dependencies (React, mqtt.js, Recharts)
- ✅ I2C configuration and permissions
- ✅ Systemd services for auto-start on boot

### 5. Reboot the Raspberry Pi

```bash
sudo reboot
```

### 6. Start the application

**If you enabled auto-start during installation:**
```bash
sudo systemctl start bme280-sensor.service
sudo systemctl start sensor-dashboard.service
```

**Or use the service manager:**
```bash
chmod +x manage_services.sh
./manage_services.sh
```

**Or start manually:**
```bash
./start.sh
```

### 7. Access the dashboard

**From Raspberry Pi:**
- Open browser: `http://localhost:3000`

**From other devices on the same network:**
- Find your Pi's IP: `hostname -I`
- Open browser: `http://<RASPBERRY_PI_IP>:3000`
- Example: `http://192.168.1.100:3000`

## 📱 What You'll See

The dashboard displays:
- 🌡️ **Temperature** in °C (encrypted as "25+" when >25°C in guest view)
- 💧 **Humidity** in %
- 🌪️ **Pressure** in hPa
- 📊 **Real-time charts** showing the last 20 readings
- 🔴/🟢 **Connection status** indicator (MQTT or HTTP)
- 🔐 **Login button** to access secure view with decrypted data
- 🔄 **Data source switcher** (MQTT only / MQTT + HTTP)
- 📡 **Live MQTT updates** every ~2 seconds

### Guest View (Default)
- Temperature capped at "25+" when encrypted
- Charts show flat line at 25°C for encrypted readings
- No login required

### Secure View (After Login)
- Username: `jomol`
- Password: `123456`
- Full decrypted temperature readings
- Complete historical charts

## 🔧 Troubleshooting

### If I2C is not enabled:
```bash
sudo raspi-config
# Interface Options → I2C → Enable
sudo reboot
```

### If sensor is not detected:
```bash
sudo i2cdetect -y 1
# Should show 76 or 77
```

### If you get permission errors:
```bash
sudo usermod -a -G i2c $USER
# Logout and login again
```

### To stop the services:
Press `Ctrl+C` in the terminal where you ran `./start.sh`

## 🎯 Manual Start (Alternative)

If the start script doesn't work:

**Terminal 1:**
```bash
python3 sensor_server.py
```

**Terminal 2:**
```bash
cd sensor-dashboard
npm run dev
```

## 📝 Notes

- The system works even without the sensor (simulation mode)
- Data updates every ~2 seconds via MQTT
- Dashboard is mobile-responsive
- Works on any device with a web browser on the same network
- MQTT provides real-time updates with minimal latency
- HTTP polling can be enabled as a fallback
- Temperature encryption activates automatically when >25°C
- Default credentials: jomol / 123456 (change for production!)

## 🔍 Verifying MQTT

To verify MQTT is working, on the Raspberry Pi run:

```bash
# Subscribe to the MQTT topic
mosquitto_sub -h localhost -p 1883 -u jomol -P 123456 -t sensors/jomol/room1 -v
```

You should see JSON messages every ~2 seconds:
```json
sensors/jomol/room1 {"temperature": 21.24, "humidity": 50.18, "pressure": 988.11, "timestamp": 1768693935.318157, "encrypted": false}
```

## 🎯 Testing the Dashboard

1. **Open browser** to `http://<RASPBERRY_PI_IP>:3000`
2. **Check connection status** - Should show "Connected · MQTT" in green
3. **Watch the data** - Cards should update every ~2 seconds
4. **Try the switcher** - Toggle between "MQTT only" and "MQTT + HTTP"
5. **Test login** - Click "Login", enter jomol/123456
6. **View secure page** - Switch to "Secure Page" to see decrypted data

## 🔧 Quick Troubleshooting

### No MQTT messages in browser console?
```bash
# Check if Mosquitto is running
sudo systemctl status mosquitto

# Check backend logs
sudo journalctl -u bme280-sensor.service -n 30
```

### Dashboard shows all zeros?
- Check if backend service is running
- Verify MQTT broker started before backend
- Look for "Failed to connect to MQTT broker" in logs

### Connection shows "Disconnected"?
- Verify both services are running
- Check firewall settings
- Ensure ports 3000, 5000, 9001 are accessible

