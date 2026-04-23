@echo off
REM ==========================================
REM Supabase Test - Setup and Run Script
REM ==========================================

echo.
echo ========================================
echo   معك - Maak: Supabase Test Setup
echo ========================================
echo.

REM Check if Flutter is installed
flutter --version >nul 2>&1
if errorlevel 1 (
    echo ❌ Flutter is not installed or not in PATH
    echo Please install Flutter from https://flutter.dev
    pause
    exit /b 1
)

echo ✅ Flutter detected
echo.

REM Enable Developer Mode
echo 🔧 Attempting to enable Developer Mode...
start ms-settings:developers
echo ⏳ Please enable Developer Mode if prompted
echo ⏳ Press OK and wait 10 seconds...
timeout /t 10 /nobreak

echo.
echo 📦 Getting dependencies...
call flutter pub get

if errorlevel 1 (
    echo ❌ Failed to get dependencies
    pause
    exit /b 1
)

echo ✅ Dependencies installed

echo.
echo 🧹 Cleaning build...
call flutter clean

echo.
echo 🚀 Preparing to run...
echo.
echo Device requirements:
echo - Connected via USB
echo - USB Debugging enabled
echo - Developer Mode enabled
echo.

REM Get devices list
flutter devices

echo.
echo 📱 Running Supabase Test on your device...
echo.
call flutter run -v

if errorlevel 1 (
    echo ❌ Failed to run app
    echo.
    echo Troubleshooting:
    echo - Check if device is connected
    echo - Enable USB Debugging
    echo - Enable Developer Mode
    echo - Try: flutter run -d [device_id]
    pause
    exit /b 1
)

echo.
echo ✅ App started successfully!
echo.
echo Test Instructions:
echo 1. Tap "اختبر الاتصال" button
echo 2. Wait for connection test
echo 3. Check the status message
echo.
pause
