#!/bin/bash

# Quick fix script to complete the installation
# This handles the Python package installation issue

echo "=========================================="
echo "Completing Installation..."
echo "=========================================="
echo ""

INSTALL_DIR=$(pwd)

# Install Python dependencies with --break-system-packages flag
echo "Installing Python dependencies..."
echo "=========================================="
pip3 install -r requirements.txt --user --break-system-packages
if [ $? -eq 0 ]; then
    echo "✓ Python dependencies installed"
else
    echo "✗ Failed to install Python dependencies"
    exit 1
fi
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
echo "Enabling I2C interface..."
echo "=========================================="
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
echo "Setting up I2C permissions..."
echo "=========================================="
sudo usermod -a -G i2c $USER
echo "✓ User added to i2c group"
echo ""

# Make scripts executable
echo "Setting up scripts..."
echo "=========================================="
chmod +x setup.sh
chmod +x start.sh
chmod +x manage_services.sh
chmod +x install_raspberry_pi.sh
echo "✓ Scripts made executable"
echo ""

# Check I2C devices
echo "Checking I2C devices..."
echo "=========================================="
if command -v i2cdetect &> /dev/null; then
    echo "Scanning I2C bus..."
    sudo i2cdetect -y 1 || echo "No I2C devices detected (sensor may not be connected yet)"
fi
echo ""

# Setup systemd services
echo "Setting up auto-start services..."
echo "=========================================="
read -p "Do you want to enable auto-start on boot? (y/n): " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    # Update service files with correct path
    sed "s|/home/pi/jomol_sensor_project|$INSTALL_DIR|g" bme280-sensor.service > /tmp/bme280-sensor.service
    sed "s|/home/pi/jomol_sensor_project|$INSTALL_DIR|g" sensor-dashboard.service > /tmp/sensor-dashboard.service
    
    # Also update username if not 'pi'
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

