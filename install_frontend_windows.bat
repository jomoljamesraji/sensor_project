@echo off
echo ==========================================
echo Installing Frontend Dependencies
echo ==========================================
echo.

cd sensor-dashboard

if not exist "node_modules" (
    echo Installing npm packages...
    call npm install
    if %errorlevel% neq 0 (
        echo Failed to install dependencies
        pause
        exit /b 1
    )
    echo.
    echo Dependencies installed successfully!
) else (
    echo Dependencies already installed.
)

echo.
echo ==========================================
echo Setup Complete!
echo ==========================================
echo.
echo You can now copy this entire folder to your Raspberry Pi.
echo.
pause

