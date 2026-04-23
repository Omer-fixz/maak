#!/bin/bash
# ==========================================
# Supabase Test - Setup and Run Script (macOS/Linux)
# ==========================================

echo ""
echo "========================================"
echo "  معك - Maak: Supabase Test Setup"
echo "========================================"
echo ""

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter is not installed"
    echo "Please install Flutter from https://flutter.dev"
    exit 1
fi

echo "✅ Flutter detected"
echo ""

echo "📦 Getting dependencies..."
flutter pub get

if [ $? -ne 0 ]; then
    echo "❌ Failed to get dependencies"
    exit 1
fi

echo "✅ Dependencies installed"

echo ""
echo "🧹 Cleaning build..."
flutter clean

echo ""
echo "📱 Checking connected devices..."
flutter devices

echo ""
echo "🚀 Running Supabase Test on your device..."
echo ""
flutter run -v

if [ $? -ne 0 ]; then
    echo "❌ Failed to run app"
    echo ""
    echo "Troubleshooting:"
    echo "- Check if device is connected"
    echo "- Enable USB Debugging"
    echo "- Try: flutter run -d [device_id]"
    exit 1
fi

echo ""
echo "✅ App started successfully!"
echo ""
echo "Test Instructions:"
echo "1. Tap 'اختبر الاتصال' button"
echo "2. Wait for connection test"
echo "3. Check the status message"
echo ""
