# Build and Run Options for Poco C75

## 🎯 Option 1: Run with Test Screen (Recommended)

### Windows:
```bash
cd c:\Users\Omer fixz\Desktop\maak
flutter clean
flutter pub get
flutter run
```

### Then in app:
1. Tap the button labeled "اختبر الاتصال"
2. Wait for the test to complete
3. View connection status

---

## 📱 Option 2: Run on Specific Device

### List all devices:
```bash
flutter devices
```

### Run on your device:
```bash
flutter run -d <device-id>
```

Example:
```bash
flutter run -d emulator-5554
flutter run -d "Poco C75"
```

---

## 🔍 Option 3: Debug Mode

### With verbose logging:
```bash
flutter run -v
```

### With profile profiling:
```bash
flutter run --profile
```

### With release build (fast):
```bash
flutter run --release
```

---

## 🛠️ Option 4: Build Only (No Run)

### Debug APK:
```bash
flutter build apk --debug
```

### Release APK:
```bash
flutter build apk --release
```

### Install APK manually:
```bash
adb install build/app/outputs/flutter-app-release.apk
```

---

## 📲 Option 5: Install and Run Already Built APK

```bash
# Build APK
flutter build apk --release

# List devices
flutter devices

# Install
adb install -r build/app/outputs/flutter-app-release.apk

# Launch
adb shell am start -n maak.fixz/.MainActivity
```

---

## ⚡ Option 6: Hot Reload (Development)

```bash
flutter run
# Press 'r' for hot reload
# Press 'R' for hot restart
# Press 'q' to quit
```

---

## 🎬 Option 7: Run on Emulator

```bash
# List emulators
flutter emulators

# Launch emulator
flutter emulators --launch <emulator-name>

# Run app
flutter run
```

---

## 🔧 Option 8: Using ADB Directly

```bash
# Enable WiFi ADB (no USB needed)
adb connect <device-ip>:5555

# Disconnect USB
adb usb

# Or use USB
adb usb

# Check connection
adb devices

# Install
adb install -r <apk-file>

# Run app
adb shell am start -n maak.fixz/.MainActivity
```

---

## 📊 Option 9: Monitor Logs

### While running:
```bash
flutter logs
```

### Or with ADB:
```bash
adb logcat
```

### Filter by app:
```bash
adb logcat | grep -i supabase
adb logcat | grep -i flutter
```

---

## 🚀 Option 10: Full Workflow

```bash
# 1. Clean
flutter clean

# 2. Get dependencies
flutter pub get

# 3. Check device
flutter devices

# 4. Run on device
flutter run -v

# 5. Monitor logs
# (In another terminal)
flutter logs
```

---

## ⚙️ Environment Setup

### Check Flutter version:
```bash
flutter --version
```

### Check device status:
```bash
flutter doctor
```

### Get detailed diagnostics:
```bash
flutter doctor -v
```

---

## 📝 Common Commands

```bash
# Update Flutter
flutter upgrade

# Update packages
flutter pub upgrade

# Fix all issues automatically
flutter fix --apply

# Format code
dart format lib/

# Analyze code
flutter analyze

# Run tests
flutter test

# Build and upload (when ready)
flutter build appbundle --release
```

---

## 🔐 Security Notes

### Never commit:
- `.env` file with real credentials
- Private keys
- Access tokens
- API keys in code

### Store in:
- Environment variables
- `.env` file (in .gitignore)
- Secure storage
- Firebase/Supabase secrets

### Example .env:
```
SUPABASE_URL=https://okbfpyfmdldbsmxjegdy.supabase.co
SUPABASE_ANON_KEY=sb_publishable_e_ll3kfNTRu8EOsyzr4wcQ_6Oeh0PPp
FIREBASE_API_KEY=your_api_key
```

### Load in main.dart:
```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  await dotenv.load(fileName: ".env");
  // ... rest of main
}
```

---

## 🆘 Troubleshooting Commands

```bash
# Clear cache
flutter clean
rm -rf pubspec.lock

# Rebuild app
flutter pub get
flutter pub upgrade

# Check for issues
flutter analyze

# Get logs
adb logcat | grep -i error

# Restart device connection
adb disconnect
adb connect <device-ip>
```

---

## ✅ Before Running

- [ ] Device connected via USB
- [ ] USB Debugging enabled
- [ ] Developer Mode enabled
- [ ] At least 100MB free space
- [ ] Internet connection on device
- [ ] Flutter installed and updated
- [ ] Dependencies installed (`flutter pub get`)

---

## 📞 Need Help?

If something goes wrong:

1. Check `flutter doctor` output
2. Read error messages carefully
3. Check Flutter documentation
4. Search on Stack Overflow
5. Open GitHub issue

---

*Ready to build and test? Pick an option above and get started! 🚀*
