#!/bin/bash

# BME280 Sensor Monitoring System Setup Script

echo "=========================================="
echo "BME280 Sensor Monitoring System Setup"
echo "=========================================="
echo ""

# Check if running on Raspberry Pi
if [ -f /proc/device-tree/model ]; then
    MODEL=$(cat /proc/device-tree/model)
    echo "Detected: $MODEL"
else
    echo "Warning: Not running on Raspberry Pi"
fi

echo ""
echo "Step 1: Installing Python dependencies..."
echo "=========================================="
pip3 install -r requirements.txt

if [ $? -eq 0 ]; then
    echo "✓ Python dependencies installed successfully"
else
    echo "✗ Failed to install Python dependencies"
    exit 1
fi

echo ""
echo "Step 2: Installing Node.js dependencies..."
echo "=========================================="
cd sensor-dashboard

if [ ! -d "node_modules" ]; then
    npm install
    if [ $? -eq 0 ]; then
        echo "✓ Node.js dependencies installed successfully"
    else
        echo "✗ Failed to install Node.js dependencies"
        exit 1
    fi
else
    echo "✓ Node.js dependencies already installed"
fi

cd ..

echo ""
echo "Step 3: Checking I2C configuration..."
echo "=========================================="

if command -v i2cdetect &> /dev/null; then
    echo "Scanning I2C bus..."
    sudo i2cdetect -y 1
    echo ""
    echo "If you see a device at 0x76 or 0x77, your BME280 is connected correctly!"
else
    echo "i2c-tools not found. Installing..."
    sudo apt-get update
    sudo apt-get install -y i2c-tools
fi

echo ""
echo "Step 4: Setting permissions..."
echo "=========================================="
chmod +x start.sh
echo "✓ Made start.sh executable"

echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Make sure I2C is enabled: sudo raspi-config"
echo "2. Connect your BME280 sensor according to README.md"
echo "3. Run: ./start.sh"
echo ""
echo "For detailed instructions, see README.md"
echo "=========================================="

