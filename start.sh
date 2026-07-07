#!/bin/bash

# BME280 Sensor Monitoring System Startup Script

echo "=========================================="
echo "BME280 Sensor Monitoring System"
echo "=========================================="
echo ""

# Get local IP address
LOCAL_IP=$(hostname -I | awk '{print $1}')

echo "Starting services..."
echo ""

# Start Python backend in background
echo "Starting Python backend server..."
python3 sensor_server.py &
BACKEND_PID=$!

# Wait for backend to start
sleep 3

# Start React frontend
echo "Starting React frontend..."
cd sensor-dashboard
npm run dev &
FRONTEND_PID=$!

echo ""
echo "=========================================="
echo "Services Started Successfully!"
echo "=========================================="
echo ""
echo "Access the dashboard at:"
echo "  Local:   http://localhost:3000"
echo "  Network: http://$LOCAL_IP:3000"
echo ""
echo "Backend API:"
echo "  Local:   http://localhost:5000"
echo "  Network: http://$LOCAL_IP:5000"
echo ""
echo "Press Ctrl+C to stop all services"
echo "=========================================="

# Function to cleanup on exit
cleanup() {
    echo ""
    echo "Stopping services..."
    kill $BACKEND_PID 2>/dev/null
    kill $FRONTEND_PID 2>/dev/null
    echo "Services stopped."
    exit 0
}

# Trap Ctrl+C
trap cleanup INT

# Wait for processes
wait

