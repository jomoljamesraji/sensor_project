#!/usr/bin/env python3
"""Simplified BME280 Sensor Server for Raspberry Pi.

Reads temperature, humidity and pressure from a BME280 over I2C and exposes
them via:

- a small HTTP API used by the React dashboard; and
- (optionally) an MQTT topic that the dashboard can subscribe to.

HTTP Endpoints:
  - GET /api/sensor  -> latest reading
  - GET /api/health  -> server / sensor status

If the BME280 libraries or hardware are not available, the server will run in
"simulation" mode and generate random-but-plausible readings so the
dashboard still works.
"""

import time
import threading
import random
import base64
import json
from typing import Optional, Dict, Any

from flask import Flask, jsonify
from flask_cors import CORS

try:
    from smbus2 import SMBus
    import bme280

    SENSOR_AVAILABLE = True
except ImportError:  # pragma: no cover - only hits on systems without hardware libs
    SMBus = None  # type: ignore
    bme280 = None  # type: ignore
    SENSOR_AVAILABLE = False
    print("Warning: smbus2 or RPi.bme280 not available. Running in simulation mode.")


app = Flask(__name__)
CORS(app)  # Allow dashboard to call from http://<pi>:3000


# I2C configuration (standard Raspberry Pi defaults)
I2C_PORT = 1
I2C_ADDRESSES = [0x76, 0x77]


# Global sensor state
sensor_bus: Optional[SMBus] = None  # type: ignore
sensor_instance: Optional[Dict[str, Any]] = None


# Latest reading shared between the background thread and HTTP/MQTT handlers
latest_data: Dict[str, Any] = {
    "temperature": 0.0,
    "humidity": 0.0,
    "pressure": 0.0,
    "timestamp": time.time(),
}

_data_lock = threading.Lock()


# ---------------------------------------------------------------------------
# Optional MQTT publishing (for React dashboard subscription)
# ---------------------------------------------------------------------------

try:
    import paho.mqtt.client as mqtt  # type: ignore[import]

    MQTT_LIB_AVAILABLE = True
except ImportError:  # pragma: no cover - only hits when paho-mqtt is not installed
    mqtt = None  # type: ignore
    MQTT_LIB_AVAILABLE = False
    print("Warning: paho-mqtt not available. MQTT publishing disabled.")


# Basic MQTT configuration. The broker is typically running on the same Pi
# (e.g. Mosquitto with a WebSocket listener for the React app).
MQTT_ENABLED = True
MQTT_BROKER_HOST = "localhost"
MQTT_BROKER_PORT = 1883
MQTT_TOPIC = "sensors/jomol/room1"

# MQTT authentication. These must match the Mosquitto user configuration
# (e.g. a user "jomol" with password "123456" created via mosquitto_passwd).
MQTT_USERNAME = "jomol"
MQTT_PASSWORD = "123456"

mqtt_client = None  # Will be initialised lazily by init_mqtt_client()


# ---------------------------------------------------------------------------
# Simple encryption helpers
# ---------------------------------------------------------------------------

# NOTE: This is a lightweight, custom scheme intended for demonstration,
# not for real security. It XORs the string representation of the value with
# a short key and then base64-encodes the result so it is safe to send as JSON.

_ENCRYPTION_KEY = b"jomol_sensor_key"


def encrypt_temperature(value: float) -> str:
    """Encrypt a temperature value into a base64 string.

    When the temperature exceeds 25°C, we will call this function and include
    the encrypted value in the API response.
    """

    # Keep two decimal places as a string, e.g. "26.37"
    plain = f"{value:.2f}".encode("utf-8")
    key = _ENCRYPTION_KEY

    # XOR each byte with the key (repeated as needed)
    xored = bytes(b ^ key[i % len(key)] for i, b in enumerate(plain))

    # Base64 so it is JSON-safe text
    return base64.urlsafe_b64encode(xored).decode("ascii")


def initialize_sensor() -> bool:
    """Initialise the BME280 sensor, trying both common I2C addresses.

    Returns True if a sensor is successfully initialised, False otherwise.
    """

    global sensor_bus, sensor_instance

    if not SENSOR_AVAILABLE:
        return False

    if sensor_instance is not None:
        return True

    try:
        sensor_bus = SMBus(I2C_PORT)  # type: ignore[arg-type]

        for address in I2C_ADDRESSES:
            try:
                print(f"Trying to initialise BME280 at 0x{address:02x} ...")
                params = bme280.load_calibration_params(sensor_bus, address)  # type: ignore[call-arg]
                # Test read to confirm the sensor responds
                _ = bme280.sample(sensor_bus, address, params)  # type: ignore[call-arg]

                sensor_instance = {
                    "bus": sensor_bus,
                    "address": address,
                    "params": params,
                }
                print(f"✓ BME280 initialised at 0x{address:02x}")
                return True
            except Exception as exc:  # pragma: no cover - hardware dependent
                print(f"Failed to initialise BME280 at 0x{address:02x}: {exc}")
                continue

        print("✗ Could not initialise BME280 on any known address")
        return False

    except Exception as exc:  # pragma: no cover - hardware / OS dependent
        print(f"Error initialising I2C bus: {exc}")
        return False


def read_sensor_once() -> Optional[Dict[str, Any]]:
    """Read a single sample from the sensor (or generate simulated data)."""

    global sensor_instance

    if not SENSOR_AVAILABLE:
        # Simulation mode for testing on non‑Pi machines or without hardware
        return {
            "temperature": round(20 + random.uniform(-5, 5), 2),
            "humidity": round(50 + random.uniform(-10, 10), 2),
            "pressure": round(1013.25 + random.uniform(-20, 20), 2),
            "timestamp": time.time(),
        }

    if sensor_instance is None:
        if not initialize_sensor():
            return None

    try:
        sample = bme280.sample(  # type: ignore[call-arg]
            sensor_instance["bus"],
            sensor_instance["address"],
            sensor_instance["params"],
        )

        return {
            "temperature": round(sample.temperature, 2),
            "humidity": round(sample.humidity, 2),
            "pressure": round(sample.pressure, 2),
            "timestamp": time.time(),
        }
    except Exception as exc:  # pragma: no cover - hardware dependent
        print(f"Error reading BME280: {exc}")
        sensor_instance = None  # Force re‑initialisation next time
        return None


def sensor_update_loop() -> None:
    """Background loop that continually refreshes ``latest_data`` and
    publishes the public view over MQTT (if configured).

    The MQTT payload shape is intentionally the same as the /api/sensor
    response so the React dashboard can switch between HTTP polling and MQTT
    subscription without changing how it renders data.
    """

    global latest_data

    # Lazy MQTT initialisation so a missing broker does not prevent HTTP
    # serving or simulation mode from working.
    init_mqtt_client()

    while True:
        data = read_sensor_once()
        if data is not None:
            # Update shared latest_data
            with _data_lock:
                latest_data = data
                public_view = build_public_data(latest_data)

            # Publish to MQTT outside the lock using the snapshot we just
            # prepared. If MQTT is not available, this is a no-op.
            publish_mqtt(public_view)

        time.sleep(2)


@app.route("/api/sensor", methods=["GET"])
def api_sensor():
    """Return the most recent sensor reading as JSON."""

    with _data_lock:
        data = build_public_data(latest_data)

    return jsonify(data)


@app.route("/api/health", methods=["GET"])
def api_health():
    """Health‑check endpoint used for debugging and monitoring."""

    with _data_lock:
        data = build_public_data(latest_data)

    return jsonify(
        {
            "status": "ok",
            "sensor_available": SENSOR_AVAILABLE,
            "sensor_initialized": sensor_instance is not None,
            "mode": "hardware"
            if (SENSOR_AVAILABLE and sensor_instance is not None)
            else "simulation",
            "latest_data": data,
        }
    )


def build_public_data(raw: Dict[str, Any]) -> Dict[str, Any]:
    """Return a copy of the latest data formatted for public consumption.

    Applies the same "encrypt temperature above 25°C" rule used by the HTTP
    API to a raw sensor reading.
    """

    data = dict(raw)

    temp = data.get("temperature")
    if isinstance(temp, (int, float)) and temp > 25.0:
        data["temperature"] = encrypt_temperature(float(temp))
        data["encrypted"] = True
    else:
        data["encrypted"] = False

    return data


def init_mqtt_client() -> None:
    """Initialise the global MQTT client if possible.

    This function fails softly: if the paho-mqtt library is missing or the
    broker is not reachable, it logs a warning and leaves MQTT disabled so
    that the HTTP API and simulation mode still work normally.
    """

    global mqtt_client

    if not MQTT_ENABLED or not MQTT_LIB_AVAILABLE:
        return

    if mqtt_client is not None:
        return

    try:
        client = mqtt.Client()  # type: ignore[call-arg]

        # Configure username/password if set. This must match the broker.
        if MQTT_USERNAME and MQTT_PASSWORD:
            client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD)

        client.connect(MQTT_BROKER_HOST, MQTT_BROKER_PORT, keepalive=60)
        client.loop_start()
        mqtt_client = client
        print(
            f"✓ MQTT publishing enabled: broker={MQTT_BROKER_HOST}:{MQTT_BROKER_PORT}, "
            f"topic='{MQTT_TOPIC}'"
        )
    except Exception as exc:  # pragma: no cover - broker/network dependent
        print(f"Warning: Failed to connect to MQTT broker: {exc}")
        mqtt_client = None


def publish_mqtt(payload: Dict[str, Any]) -> None:
    """Publish a single payload to the configured MQTT topic, if enabled."""

    if not MQTT_ENABLED or mqtt_client is None:
        return

    try:
        # Retain the last reading so new subscribers immediately receive one
        # message on subscription.
        mqtt_client.publish(MQTT_TOPIC, json.dumps(payload), qos=0, retain=True)
    except Exception as exc:  # pragma: no cover - broker/network dependent
        print(f"Warning: Failed to publish MQTT message: {exc}")


def get_local_ip() -> str:
    """Best‑effort attempt to discover the Pi's LAN IP address."""

    import socket

    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:  # pragma: no cover - environment dependent
        return "localhost"


def main() -> None:
    # Start background reader thread
    thread = threading.Thread(target=sensor_update_loop, daemon=True)
    thread.start()

    local_ip = get_local_ip()
    port = 5000

    print("\n" + "=" * 60)
    print("BME280 Sensor Server Starting...")
    print("=" * 60)
    print(f"Mode: {'Hardware' if SENSOR_AVAILABLE else 'Simulation'}")
    print("\nAccess the API at:")
    print(f"  Local:   http://localhost:{port}")
    print(f"  Network: http://{local_ip}:{port}")
    print("\nAPI Endpoints:")
    print("  GET /api/sensor  - Get current sensor data")
    print("  GET /api/health  - Health check")
    print("\nMQTT (if enabled):")
    print(f"  Broker: {MQTT_BROKER_HOST}:{MQTT_BROKER_PORT}")
    print(f"  Topic:  {MQTT_TOPIC}")
    print("=" * 60 + "\n")

    # Run Flask in production mode, accessible on the network
    app.run(host="0.0.0.0", port=port, debug=False)


if __name__ == "__main__":  # pragma: no cover - script entry point
    main()
