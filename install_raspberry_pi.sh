#!/bin/bash

# BME280 Sensor Monitoring System - Complete Installation Script for Raspberry Pi
# This script installs all dependencies and sets up auto-start services

set -e  # Exit on error

echo "=========================================="
echo "BME280 Sensor Monitoring System"
echo "Complete Installation for Raspberry Pi"
echo "=========================================="
echo ""

# Check if running as root
if [ "$EUID" -eq 0 ]; then 
    echo "Please do not run this script as root or with sudo"
    echo "Run as: ./install_raspberry_pi.sh"
    exit 1
fi

# Get the current directory
INSTALL_DIR=$(pwd)
echo "Installation directory: $INSTALL_DIR"
echo ""

# Update system
echo "Step 1: Updating system packages..."
echo "=========================================="
sudo apt-get update
echo "✓ System updated"
echo ""

# Install system dependencies
echo "Step 2: Installing system dependencies..."
echo "=========================================="
sudo apt-get install -y python3 python3-pip python3-dev i2c-tools git curl
echo "✓ System dependencies installed"
echo ""

# Install Node.js
echo "Step 3: Installing Node.js..."
echo "=========================================="
if command -v node &> /dev/null; then
    NODE_VERSION=$(node -v)
    echo "Node.js is already installed: $NODE_VERSION"
else
    echo "Installing Node.js 18.x..."
    curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
    sudo apt-get install -y nodejs
    echo "✓ Node.js installed"
fi

node -v
npm -v
echo ""

# Install Python dependencies
echo "Step 4: Installing Python dependencies..."
echo "=========================================="
# Use --break-system-packages flag for newer Debian/Raspberry Pi OS
pip3 install -r requirements.txt --user --break-system-packages
echo "✓ Python dependencies installed"

echo "Installing Python MQTT client (paho-mqtt) for sensor_server.py..."
pip3 install paho-mqtt --user --break-system-packages
echo "✓ paho-mqtt installed"
echo ""

# Install Node.js dependencies
echo "Step 5: Installing Node.js dependencies..."
echo "=========================================="
cd sensor-dashboard
npm install
echo "✓ Node.js dependencies installed"

echo "Installing MQTT client library for React dashboard (mqtt)..."
npm install mqtt
echo "✓ mqtt library installed"
cd ..
echo ""

# Enable I2C
echo "Step 6: Enabling I2C interface..."
echo "=========================================="
# Check both possible config.txt locations (newer and older Raspberry Pi OS)
if ! grep -q "^dtparam=i2c_arm=on" /boot/firmware/config.txt 2>/dev/null; then
    if ! grep -q "^dtparam=i2c_arm=on" /boot/config.txt 2>/dev/null; then
        echo "Enabling I2C in config.txt..."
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

# Load I2C kernel modules
sudo modprobe i2c-dev 2>/dev/null
if ! grep -q "^i2c-dev" /etc/modules; then
    echo "i2c-dev" | sudo tee -a /etc/modules
fi
echo "✓ I2C configured"
echo ""

# Add user to i2c group
echo "Step 7: Setting up I2C permissions..."
echo "=========================================="
sudo usermod -a -G i2c $USER
echo "✓ User added to i2c group"
echo ""

# Make scripts executable
echo "Step 8: Setting up scripts..."
echo "=========================================="
chmod +x setup.sh
chmod +x start.sh
chmod +x manage_services.sh
echo "✓ Scripts made executable"
echo ""

# Check I2C devices
echo "Step 9: Checking I2C devices..."
echo "=========================================="
if command -v i2cdetect &> /dev/null; then
    echo "Scanning I2C bus..."
    sudo i2cdetect -y 1 || echo "No I2C devices detected (sensor may not be connected yet)"
fi
echo ""

# Setup systemd services
echo "Step 10: Setting up auto-start services..."
echo "=========================================="
read -p "Do you want to enable auto-start on boot? (y/n): " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    # Update service files with correct path and username
    sed "s|/home/pi/jomol_sensor_project|$INSTALL_DIR|g" bme280-sensor.service > /tmp/bme280-sensor.service
    sed "s|/home/pi/jomol_sensor_project|$INSTALL_DIR|g" sensor-dashboard.service > /tmp/sensor-dashboard.service

    # Update username if not 'pi'
    sed -i "s|User=pi|User=$USER|g" /tmp/bme280-sensor.service
    sed -i "s|User=pi|User=$USER|g" /tmp/sensor-dashboard.service

    # Copy service files
    sudo cp /tmp/bme280-sensor.service /etc/systemd/system/
    sudo cp /tmp/sensor-dashboard.service /etc/systemd/system/
    
    # Reload systemd
    sudo systemctl daemon-reload
    
    # Enable services
    sudo systemctl enable bme280-sensor.service
    sudo systemctl enable sensor-dashboard.service
    
    echo "✓ Auto-start services enabled"
    echo ""
    echo "Services will start automatically on boot."
    echo "To start now, run:"
    echo "  sudo systemctl start bme280-sensor.service"
    echo "  sudo systemctl start sensor-dashboard.service"
else
    echo "Auto-start not enabled. You can run manually with: ./start.sh"
fi
echo ""

# Get IP address
LOCAL_IP=$(hostname -I | awk '{print $1}')

echo ""
echo "=========================================="
echo "Installation Complete!"
echo "=========================================="
echo ""
echo "📋 Next Steps:"
echo ""
echo "1. Connect your BME280 sensor:"
echo "   - VIN → 3.3V (Pin 1 or 17)"
echo "   - GND → GND (Pin 6)"
echo "   - SDA → GPIO 2 (Pin 3)"
echo "   - SCL → GPIO 3 (Pin 5)"
echo ""
echo "2. Reboot to apply I2C changes:"
echo "   sudo reboot"
echo ""
echo "3. After reboot, start the services:"
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "   sudo systemctl start bme280-sensor.service"
    echo "   sudo systemctl start sensor-dashboard.service"
    echo ""
    echo "   Or they will start automatically on boot!"
else
    echo "   ./start.sh"
fi
echo ""
echo "4. Access the dashboard:"
echo "   Local:   http://localhost:3000"
echo "   Network: http://$LOCAL_IP:3000"
echo ""
echo "=========================================="
echo ""

