#!/bin/bash

# Service Management Script for BME280 Sensor Monitoring System

show_status() {
    echo "=========================================="
    echo "Service Status"
    echo "=========================================="
    echo ""
    echo "Backend Service:"
    sudo systemctl status bme280-sensor.service --no-pager | head -n 10
    echo ""
    echo "Frontend Service:"
    sudo systemctl status sensor-dashboard.service --no-pager | head -n 10
    echo ""
}

start_services() {
    echo "Starting services..."
    sudo systemctl start bme280-sensor.service
    sudo systemctl start sensor-dashboard.service
    echo "✓ Services started"
    sleep 2
    show_status
}

stop_services() {
    echo "Stopping services..."
    sudo systemctl stop bme280-sensor.service
    sudo systemctl stop sensor-dashboard.service
    echo "✓ Services stopped"
}

restart_services() {
    echo "Restarting services..."
    sudo systemctl restart bme280-sensor.service
    sudo systemctl restart sensor-dashboard.service
    echo "✓ Services restarted"
    sleep 2
    show_status
}

enable_autostart() {
    echo "Enabling auto-start on boot..."
    sudo systemctl enable bme280-sensor.service
    sudo systemctl enable sensor-dashboard.service
    echo "✓ Auto-start enabled"
}

disable_autostart() {
    echo "Disabling auto-start on boot..."
    sudo systemctl disable bme280-sensor.service
    sudo systemctl disable sensor-dashboard.service
    echo "✓ Auto-start disabled"
}

view_logs() {
    echo "=========================================="
    echo "Service Logs"
    echo "=========================================="
    echo ""
    echo "Which logs do you want to view?"
    echo "1) Backend logs"
    echo "2) Frontend logs"
    echo "3) Both"
    read -p "Enter choice [1-3]: " choice
    
    case $choice in
        1)
            echo ""
            echo "Backend logs (last 50 lines):"
            sudo journalctl -u bme280-sensor.service -n 50 --no-pager
            ;;
        2)
            echo ""
            echo "Frontend logs (last 50 lines):"
            sudo journalctl -u sensor-dashboard.service -n 50 --no-pager
            ;;
        3)
            echo ""
            echo "Backend logs (last 30 lines):"
            sudo journalctl -u bme280-sensor.service -n 30 --no-pager
            echo ""
            echo "Frontend logs (last 30 lines):"
            sudo journalctl -u sensor-dashboard.service -n 30 --no-pager
            ;;
        *)
            echo "Invalid choice"
            ;;
    esac
}

show_menu() {
    LOCAL_IP=$(hostname -I | awk '{print $1}')
    
    echo ""
    echo "=========================================="
    echo "BME280 Sensor Service Manager"
    echo "=========================================="
    echo ""
    echo "Dashboard URL: http://$LOCAL_IP:3000"
    echo "Backend API:   http://$LOCAL_IP:5000"
    echo ""
    echo "1) Start services"
    echo "2) Stop services"
    echo "3) Restart services"
    echo "4) Show status"
    echo "5) View logs"
    echo "6) Enable auto-start on boot"
    echo "7) Disable auto-start on boot"
    echo "8) Exit"
    echo ""
    read -p "Enter choice [1-8]: " choice
    
    case $choice in
        1) start_services ;;
        2) stop_services ;;
        3) restart_services ;;
        4) show_status ;;
        5) view_logs ;;
        6) enable_autostart ;;
        7) disable_autostart ;;
        8) exit 0 ;;
        *) echo "Invalid choice" ;;
    esac
}

# Main loop
while true; do
    show_menu
    echo ""
    read -p "Press Enter to continue..."
done

