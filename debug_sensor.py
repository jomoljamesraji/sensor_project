#!/usr/bin/env python3
"""
Debug script to test BME280 sensor and identify issues
"""

import sys
import time

print("=" * 60)
print("BME280 Sensor Debug Script")
print("=" * 60)
print()

# Test 1: Check imports
print("1. Testing library imports...")
try:
    from smbus2 import SMBus
    print("   ✓ smbus2 imported successfully")
except ImportError as e:
    print(f"   ✗ Failed to import smbus2: {e}")
    print("   Fix: pip3 install smbus2 --user --break-system-packages")
    sys.exit(1)

try:
    from bme280 import BME280
    print("   ✓ bme280 imported successfully")
except ImportError as e:
    print(f"   ✗ Failed to import bme280: {e}")
    print("   Fix: pip3 install RPi.bme280 --user --break-system-packages")
    sys.exit(1)

print()

# Test 2: Check I2C device
print("2. Checking I2C device...")
import os
if os.path.exists('/dev/i2c-1'):
    print("   ✓ /dev/i2c-1 exists")
else:
    print("   ✗ /dev/i2c-1 not found")
    print("   Fix: Enable I2C in raspi-config")
    sys.exit(1)

print()

# Test 3: Try to open I2C bus
print("3. Opening I2C bus...")
try:
    bus = SMBus(1)
    print("   ✓ I2C bus opened successfully")
except Exception as e:
    print(f"   ✗ Failed to open I2C bus: {e}")
    print("   Fix: Check permissions - run 'groups' to see if you're in i2c group")
    sys.exit(1)

print()

# Test 4: Try both I2C addresses
print("4. Detecting BME280 sensor...")
sensor = None
working_address = None

for address in [0x76, 0x77]:
    try:
        print(f"   Trying address 0x{address:02x}...")
        test_sensor = BME280(i2c_dev=bus, i2c_addr=address)
        # Try to read to verify it works
        temp = test_sensor.get_temperature()
        print(f"   ✓ BME280 found at address 0x{address:02x}")
        print(f"     Test reading: {temp:.2f}°C")
        sensor = test_sensor
        working_address = address
        break
    except Exception as e:
        print(f"   ✗ Not at 0x{address:02x}: {e}")

if sensor is None:
    print()
    print("   ✗ BME280 sensor not found at any address")
    print("   Check wiring:")
    print("      VIN → 3.3V (Pin 1)")
    print("      GND → GND (Pin 6)")
    print("      SDA → GPIO 2 (Pin 3)")
    print("      SCL → GPIO 3 (Pin 5)")
    sys.exit(1)

print()

# Test 5: Read sensor data multiple times
print("5. Reading sensor data (5 samples)...")
print()
print("   Sample | Temperature | Humidity | Pressure")
print("   " + "-" * 50)

try:
    for i in range(5):
        temp = sensor.get_temperature()
        humidity = sensor.get_humidity()
        pressure = sensor.get_pressure()
        
        print(f"   {i+1:6d} | {temp:11.2f}°C | {humidity:8.2f}% | {pressure:9.2f} hPa")
        
        if i < 4:  # Don't sleep after last reading
            time.sleep(1)
    
    print()
    print("=" * 60)
    print("✓ BME280 sensor is working correctly!")
    print(f"  Sensor address: 0x{working_address:02x}")
    print("=" * 60)
    
except Exception as e:
    print()
    print(f"✗ Error reading sensor: {e}")
    import traceback
    traceback.print_exc()
    sys.exit(1)

