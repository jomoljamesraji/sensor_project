#!/bin/bash

# Quick script to restart both services

echo "Restarting BME280 Sensor Services..."
echo "=========================================="

echo "Stopping services..."
sudo systemctl stop bme280-sensor.service sensor-dashboard.service

echo "Starting backend service..."
sudo systemctl start bme280-sensor.service
sleep 2

echo "Starting frontend service..."
sudo systemctl start sensor-dashboard.service
sleep 2

echo ""
echo "Service Status:"
echo "=========================================="
echo "Backend:"
sudo systemctl status bme280-sensor.service --no-pager -l

echo ""
echo "Frontend:"
sudo systemctl status sensor-dashboard.service --no-pager -l

echo ""
echo "=========================================="
LOCAL_IP=$(hostname -I | awk '{print $1}')
echo "Dashboard: http://$LOCAL_IP:3000"
echo "Backend API: http://$LOCAL_IP:5000/api/health"
echo "=========================================="

