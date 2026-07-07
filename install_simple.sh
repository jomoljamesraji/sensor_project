#!/bin/bash

# Simple installation script - installs packages one by one
# This avoids version conflicts

echo "=========================================="
echo "BME280 Sensor - Simple Installation"
echo "=========================================="
echo ""

INSTALL_DIR=$(pwd)

# Install Python packages one by one
echo "Installing Python packages..."
echo "=========================================="

echo "Installing Flask..."
pip3 install Flask --user --break-system-packages

echo "Installing flask-cors..."
pip3 install flask-cors --user --break-system-packages

echo "Installing flask-socketio..."
pip3 install flask-socketio --user --break-system-packages

echo "Installing python-socketio..."
pip3 install python-socketio --user --break-system-packages

echo "Installing smbus2..."
pip3 install smbus2 --user --break-system-packages

echo "Installing RPi.bme280..."
pip3 install RPi.bme280 --user --break-system-packages

echo "Installing eventlet..."
pip3 install eventlet --user --break-system-packages

echo "✓ All Python packages installed"
echo ""

# Install Node.js dependencies
echo "Installing Node.js dependencies..."
echo "=========================================="
cd sensor-dashboard
npm install
if [ $? -eq 0 ]; then
    echo "✓ Node.js dependencies installed"
else
    echo "✗ Failed to install Node.js dependencies"
    exit 1
fi
cd ..
echo ""

# Enable I2C
echo "Configuring I2C..."
echo "=========================================="
if ! grep -q "^dtparam=i2c_arm=on" /boot/firmware/config.txt 2>/dev/null; then
    if ! grep -q "^dtparam=i2c_arm=on" /boot/config.txt 2>/dev/null; then
        echo "Enabling I2C..."
        if [ -f /boot/firmware/config.txt ]; then
            echo "dtparam=i2c_arm=on" | sudo tee -a /boot/firmware/config.txt
        elif [ -f /boot/config.txt ]; then
            echo "dtparam=i2c_arm=on" | sudo tee -a /boot/config.txt
        fi
        echo "I2C enabled (reboot required)"
    else
        echo "I2C already enabled"
    fi
else
    echo "I2C already enabled"
fi

sudo modprobe i2c-dev 2>/dev/null
if ! grep -q "^i2c-dev" /etc/modules; then
    echo "i2c-dev" | sudo tee -a /etc/modules
fi
echo "✓ I2C configured"
echo ""

# Add user to i2c group
echo "Setting up permissions..."
echo "=========================================="
sudo usermod -a -G i2c $USER
echo "✓ User added to i2c group"
echo ""

# Make scripts executable
echo "Setting up scripts..."
echo "=========================================="
chmod +x start.sh manage_services.sh
echo "✓ Scripts ready"
echo ""

# Setup auto-start
echo "Auto-start setup..."
echo "=========================================="
read -p "Enable auto-start on boot? (y/n): " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    sed "s|/home/pi/jomol_sensor_project|$INSTALL_DIR|g" bme280-sensor.service > /tmp/bme280-sensor.service
    sed "s|/home/pi/jomol_sensor_project|$INSTALL_DIR|g" sensor-dashboard.service > /tmp/sensor-dashboard.service
    sed -i "s|User=pi|User=$USER|g" /tmp/bme280-sensor.service
    sed -i "s|User=pi|User=$USER|g" /tmp/sensor-dashboard.service
    
    sudo cp /tmp/bme280-sensor.service /etc/systemd/system/
    sudo cp /tmp/sensor-dashboard.service /etc/systemd/system/
    sudo systemctl daemon-reload
    sudo systemctl enable bme280-sensor.service sensor-dashboard.service
    
    echo "✓ Auto-start enabled"
else
    echo "Auto-start not enabled"
fi
echo ""

# Get IP
LOCAL_IP=$(hostname -I | awk '{print $1}')

echo ""
echo "=========================================="
echo "Installation Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Reboot: sudo reboot"
echo "2. After reboot, start services:"
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "   sudo systemctl start bme280-sensor.service sensor-dashboard.service"
else
    echo "   ./start.sh"
fi
echo ""
echo "3. Access dashboard: http://$LOCAL_IP:3000"
echo ""
echo "=========================================="

