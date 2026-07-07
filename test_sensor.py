#!/usr/bin/env python3
"""
Quick test script to check if BME280 sensor is working
"""

import sys

print("Testing BME280 Sensor...")
print("=" * 50)

# Test 1: Check if libraries are installed
print("\n1. Checking libraries...")
try:
    from smbus2 import SMBus
    print("   ✓ smbus2 installed")
except ImportError as e:
    print(f"   ✗ smbus2 not installed: {e}")
    sys.exit(1)

try:
    import bme280
    print("   ✓ bme280 library installed")
except ImportError as e:
    print(f"   ✗ bme280 library not installed: {e}")
    sys.exit(1)

# Test 2: Try to open I2C bus
print("\n2. Opening I2C bus...")
try:
    bus = SMBus(1)
    print("   ✓ I2C bus opened successfully")
except Exception as e:
    print(f"   ✗ Failed to open I2C bus: {e}")
    print("   Try: sudo usermod -a -G i2c $USER")
    print("   Then logout and login again")
    sys.exit(1)

# Test 3: Try both common I2C addresses
print("\n3. Detecting BME280 sensor...")
sensor = None
calibration_params = None
sensor_address = None
for address in [0x76, 0x77]:
    try:
        print(f"   Trying address 0x{address:02x}...")
        calibration_params = bme280.load_calibration_params(bus, address)
        sensor_address = address
        sensor = True  # Mark as found
        print(f"   ✓ BME280 found at address 0x{address:02x}")
        break
    except Exception as e:
        print(f"   ✗ Not found at 0x{address:02x}: {e}")

if sensor is None:
    print("\n   ✗ BME280 sensor not detected!")
    print("\n   Troubleshooting:")
    print("   1. Check wiring:")
    print("      VIN → 3.3V (Pin 1 or 17)")
    print("      GND → GND (Pin 6)")
    print("      SDA → GPIO 2 (Pin 3)")
    print("      SCL → GPIO 3 (Pin 5)")
    print("   2. Run: sudo i2cdetect -y 1")
    print("   3. Check if I2C is enabled: sudo raspi-config")
    sys.exit(1)

# Test 4: Read sensor data
print("\n4. Reading sensor data...")
try:
    data = bme280.sample(bus, sensor_address, calibration_params)

    print(f"\n   ✓ Sensor readings:")
    print(f"      Temperature: {data.temperature:.2f} °C")
    print(f"      Humidity:    {data.humidity:.2f} %")
    print(f"      Pressure:    {data.pressure:.2f} hPa")

    print("\n" + "=" * 50)
    print("✓ BME280 sensor is working correctly!")
    print("=" * 50)

except Exception as e:
    print(f"   ✗ Failed to read sensor: {e}")
    sys.exit(1)

