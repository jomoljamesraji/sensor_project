# Auto-Start Setup Guide

This guide explains how to set up the BME280 Sensor Monitoring System to **automatically start when your Raspberry Pi boots**.

## 🎯 What is Auto-Start?

Auto-start means:
- ✅ Services start automatically when Raspberry Pi boots
- ✅ Services restart automatically if they crash
- ✅ No need to manually run commands after reboot
- ✅ Dashboard is always available on the network

## 📋 System Services

The system uses **systemd** services to manage auto-start. Three services are involved:

1. **mosquitto.service** - MQTT broker (system service, installed by apt)
2. **bme280-sensor.service** - Backend Python server (custom service)
3. **sensor-dashboard.service** - Frontend React application (custom service)

### Service Dependencies

The services are configured with proper dependencies:

```
System Boot
    ↓
network.target
    ↓
mosquitto.service (MQTT Broker)
    ↓
bme280-sensor.service (Backend waits for MQTT)
    ↓
sensor-dashboard.service (Frontend starts last)
    ↓
System Ready
```

This ensures:
- MQTT broker starts first
- Backend waits for MQTT to be ready before starting
- Frontend waits for backend to be ready
- No startup race conditions

## 🚀 Quick Setup (Recommended)

### Step 1: Run the Installation Script

```bash
cd ~/jomol_sensor_project
chmod +x install_raspberry_pi.sh
./install_raspberry_pi.sh
```

When asked: **"Do you want to enable auto-start on boot? (y/n):"**
- Type `y` and press Enter

### Step 2: Reboot

```bash
sudo reboot
```

### Step 3: Services Start Automatically!

After reboot, the services will start automatically. You can verify:

```bash
sudo systemctl status bme280-sensor.service
sudo systemctl status sensor-dashboard.service
```

Both should show **"active (running)"** in green.

## 🔧 Manual Auto-Start Setup

If you didn't enable auto-start during installation, you can do it manually:

### Step 1: Copy Service Files

```bash
cd ~/jomol_sensor_project

# Copy service files to systemd directory
sudo cp bme280-sensor.service /etc/systemd/system/
sudo cp sensor-dashboard.service /etc/systemd/system/
```

### Step 2: Edit Service Files (if needed)

If your project is NOT in `/home/pi/jomol_sensor_project`, edit the service files:

```bash
# Edit backend service
sudo nano /etc/systemd/system/bme280-sensor.service

# Edit frontend service
sudo nano /etc/systemd/system/sensor-dashboard.service
```

Change the paths to match your installation directory.

### Step 3: Enable Services

```bash
# Reload systemd to recognize new services
sudo systemctl daemon-reload

# Enable MQTT broker (if not already enabled)
sudo systemctl enable mosquitto.service

# Enable auto-start for custom services
sudo systemctl enable bme280-sensor.service
sudo systemctl enable sensor-dashboard.service

# Start services now (in correct order)
sudo systemctl start mosquitto.service
sudo systemctl start bme280-sensor.service
sudo systemctl start sensor-dashboard.service
```

### Step 4: Verify

```bash
# Check if all services are running
sudo systemctl status mosquitto.service
sudo systemctl status bme280-sensor.service
sudo systemctl status sensor-dashboard.service

# Check if auto-start is enabled
sudo systemctl is-enabled mosquitto.service
sudo systemctl is-enabled bme280-sensor.service
sudo systemctl is-enabled sensor-dashboard.service
```

All should return: **"enabled"**

### Step 5: Verify Service Dependencies

```bash
# Check that backend waits for Mosquitto
systemctl show bme280-sensor.service | grep After
# Should include "mosquitto.service"

# Check that frontend waits for backend
systemctl show sensor-dashboard.service | grep After
# Should include "bme280-sensor.service"
```

## 📊 Understanding the Services

### MQTT Broker Service (mosquitto.service)

- **What it does**: Runs the Mosquitto MQTT broker
- **Ports**:
  - 1883 (MQTT protocol)
  - 9001 (WebSocket protocol)
- **Starts**: After network is available
- **Restarts**: Automatically if it crashes
- **Config**: `/etc/mosquitto/conf.d/`

### Backend Service (bme280-sensor.service)

- **What it does**: Runs the Python server that reads BME280 sensor data and publishes to MQTT
- **Port**: 5000 (HTTP API)
- **Starts**: After `mosquitto.service` is ready
- **Restarts**: Automatically if it crashes
- **Dependencies**: Requires MQTT broker to be running
- **Key Features**:
  - Reads BME280 sensor every ~2 seconds
  - Publishes to MQTT topic `sensors/jomol/room1`
  - Encrypts temperature when >25°C
  - Serves HTTP API at `/api/sensor`

### Frontend Service (sensor-dashboard.service)

- **What it does**: Runs the React dashboard web server
- **Port**: 3000 (Web dashboard)
- **Starts**: After `bme280-sensor.service` is ready
- **Restarts**: Automatically if it crashes
- **Key Features**:
  - MQTT WebSocket client
  - Real-time data visualization
  - Authentication system
  - Guest/Secure views

## 🎮 Managing Auto-Start Services

### Using the Service Manager (Easiest)

```bash
cd ~/jomol_sensor_project
./manage_services.sh
```

Select from menu:
- `1` - Start services
- `2` - Stop services
- `3` - Restart services
- `4` - Show status
- `5` - View logs
- `6` - Enable auto-start on boot
- `7` - Disable auto-start on boot

### Manual Commands

```bash
# Start services
sudo systemctl start bme280-sensor.service sensor-dashboard.service

# Stop services
sudo systemctl stop bme280-sensor.service sensor-dashboard.service

# Restart services
sudo systemctl restart bme280-sensor.service sensor-dashboard.service

# Enable auto-start
sudo systemctl enable bme280-sensor.service sensor-dashboard.service

# Disable auto-start
sudo systemctl disable bme280-sensor.service sensor-dashboard.service

# Check status
sudo systemctl status bme280-sensor.service sensor-dashboard.service
```

## 📝 Viewing Logs

```bash
# View backend logs (real-time)
sudo journalctl -u bme280-sensor.service -f

# View frontend logs (real-time)
sudo journalctl -u sensor-dashboard.service -f

# View last 50 lines
sudo journalctl -u bme280-sensor.service -n 50
sudo journalctl -u sensor-dashboard.service -n 50
```

## ✅ Testing Auto-Start

1. **Enable auto-start** (if not already enabled):
   ```bash
   sudo systemctl enable bme280-sensor.service sensor-dashboard.service
   ```

2. **Reboot**:
   ```bash
   sudo reboot
   ```

3. **Wait 1-2 minutes** for Raspberry Pi to boot

4. **Access dashboard** from another device:
   ```
   http://<RASPBERRY_PI_IP>:3000
   ```

5. **Verify services are running**:
   ```bash
   sudo systemctl status bme280-sensor.service sensor-dashboard.service
   ```

## 🔄 Boot Sequence

When Raspberry Pi boots with auto-start enabled:

1. **System boots** → Network initializes
2. **Backend service starts** → Python server reads sensor
3. **Frontend service starts** → React dashboard becomes available
4. **Dashboard accessible** → You can access from any device

Total time: ~30-60 seconds after boot

## ❌ Disabling Auto-Start

If you want to disable auto-start:

```bash
sudo systemctl disable bme280-sensor.service sensor-dashboard.service
sudo systemctl stop bme280-sensor.service sensor-dashboard.service
```

You can still start manually with:
```bash
./start.sh
```

## 🆘 Troubleshooting

### Services not starting after reboot

```bash
# Check service status
sudo systemctl status bme280-sensor.service
sudo systemctl status sensor-dashboard.service

# View logs for errors
sudo journalctl -u bme280-sensor.service -n 50
sudo journalctl -u sensor-dashboard.service -n 50
```

### Services fail to start

```bash
# Reset failed services
sudo systemctl reset-failed

# Reload systemd
sudo systemctl daemon-reload

# Try starting again
sudo systemctl start bme280-sensor.service sensor-dashboard.service
```

### Check if auto-start is enabled

```bash
sudo systemctl is-enabled bme280-sensor.service
sudo systemctl is-enabled sensor-dashboard.service
```

Should return: **"enabled"**

## 📱 After Setup

Once auto-start is configured:
- ✅ Raspberry Pi boots → Services start automatically
- ✅ Dashboard available at: `http://<RASPBERRY_PI_IP>:3000`
- ✅ No manual commands needed
- ✅ Services restart if they crash
- ✅ Perfect for permanent installations!

