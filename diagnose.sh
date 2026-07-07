#!/bin/bash

# BME280 Sensor Diagnostic Script
# This script checks all aspects of the sensor setup

echo "=========================================="
echo "BME280 Sensor Diagnostic Tool"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test 1: Check I2C is enabled
echo "1. Checking I2C configuration..."
if lsmod | grep -q i2c_dev; then
    echo -e "   ${GREEN}✓${NC} I2C kernel module loaded"
else
    echo -e "   ${RED}✗${NC} I2C kernel module NOT loaded"
    echo "   Fix: sudo modprobe i2c-dev"
fi

if [ -e /dev/i2c-1 ]; then
    echo -e "   ${GREEN}✓${NC} I2C device /dev/i2c-1 exists"
else
    echo -e "   ${RED}✗${NC} I2C device /dev/i2c-1 NOT found"
    echo "   Fix: Enable I2C in raspi-config"
fi
echo ""

# Test 2: Check I2C permissions
echo "2. Checking I2C permissions..."
if groups | grep -q i2c; then
    echo -e "   ${GREEN}✓${NC} User is in i2c group"
else
    echo -e "   ${YELLOW}⚠${NC} User NOT in i2c group"
    echo "   Fix: sudo usermod -a -G i2c \$USER"
    echo "   Then logout and login again"
fi
echo ""

# Test 3: Detect I2C devices
echo "3. Scanning I2C bus for devices..."
if command -v i2cdetect &> /dev/null; then
    echo "   Running: i2cdetect -y 1"
    i2cdetect -y 1
    echo ""
    if i2cdetect -y 1 | grep -q "76\|77"; then
        echo -e "   ${GREEN}✓${NC} BME280 sensor detected (address 76 or 77)"
    else
        echo -e "   ${RED}✗${NC} BME280 sensor NOT detected"
        echo "   Check wiring:"
        echo "      VIN → 3.3V (Pin 1 or 17)"
        echo "      GND → GND (Pin 6)"
        echo "      SDA → GPIO 2 (Pin 3)"
        echo "      SCL → GPIO 3 (Pin 5)"
    fi
else
    echo -e "   ${RED}✗${NC} i2c-tools not installed"
    echo "   Fix: sudo apt-get install i2c-tools"
fi
echo ""

# Test 4: Check Python libraries
echo "4. Checking Python libraries..."
if python3 -c "import smbus2" 2>/dev/null; then
    echo -e "   ${GREEN}✓${NC} smbus2 library installed"
else
    echo -e "   ${RED}✗${NC} smbus2 library NOT installed"
    echo "   Fix: pip3 install smbus2 --user --break-system-packages"
fi

if python3 -c "from bme280 import BME280" 2>/dev/null; then
    echo -e "   ${GREEN}✓${NC} bme280 library installed"
else
    echo -e "   ${RED}✗${NC} bme280 library NOT installed"
    echo "   Fix: pip3 install RPi.bme280 --user --break-system-packages"
fi
echo ""

# Test 5: Test sensor reading
echo "5. Testing sensor reading..."
if [ -f "test_sensor.py" ]; then
    python3 test_sensor.py
else
    echo -e "   ${YELLOW}⚠${NC} test_sensor.py not found"
fi
echo ""

# Test 6: Check backend service
echo "6. Checking backend service..."
if systemctl is-active --quiet bme280-sensor.service; then
    echo -e "   ${GREEN}✓${NC} Backend service is running"
    echo "   Service logs (last 10 lines):"
    sudo journalctl -u bme280-sensor.service -n 10 --no-pager
else
    echo -e "   ${RED}✗${NC} Backend service is NOT running"
    echo "   Fix: sudo systemctl start bme280-sensor.service"
    echo "   Check logs: sudo journalctl -u bme280-sensor.service -n 50"
fi
echo ""

# Test 7: Check frontend service
echo "7. Checking frontend service..."
if systemctl is-active --quiet sensor-dashboard.service; then
    echo -e "   ${GREEN}✓${NC} Frontend service is running"
else
    echo -e "   ${RED}✗${NC} Frontend service is NOT running"
    echo "   Fix: sudo systemctl start sensor-dashboard.service"
fi
echo ""

# Test 8: Check network connectivity
echo "8. Checking network connectivity..."
LOCAL_IP=$(hostname -I | awk '{print $1}')
echo "   Local IP: $LOCAL_IP"

if curl -s http://localhost:5000/api/health > /dev/null; then
    echo -e "   ${GREEN}✓${NC} Backend API responding on localhost:5000"
    echo "   Health check response:"
    curl -s http://localhost:5000/api/health | python3 -m json.tool
else
    echo -e "   ${RED}✗${NC} Backend API NOT responding"
fi
echo ""

if curl -s http://localhost:3000 > /dev/null; then
    echo -e "   ${GREEN}✓${NC} Frontend responding on localhost:3000"
else
    echo -e "   ${RED}✗${NC} Frontend NOT responding"
fi
echo ""

# Summary
echo "=========================================="
echo "Diagnostic Summary"
echo "=========================================="
echo ""
echo "Access your dashboard at:"
echo "   http://$LOCAL_IP:3000"
echo ""
echo "Backend API:"
echo "   http://$LOCAL_IP:5000/api/health"
echo "   http://$LOCAL_IP:5000/api/sensor"
echo ""
echo "=========================================="

