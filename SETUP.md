# خطوات إعداد مشروع معك

## 1. تثبيت الـ packages
```bash
flutter pub get
```

## 2. إعداد Supabase
افتح `lib/core/config/supabase_config.dart` وضع بياناتك:
```dart
static const String supabaseUrl = 'https://xxxx.supabase.co';
static const String supabaseAnonKey = 'your-anon-key';
static const String otpApiUrl = 'https://your-oracle-server/send-otp';
static const String livenessApiUrl = 'https://your-oracle-server/verify-liveness';
```

## 3. Android Permissions
في `android/app/src/main/AndroidManifest.xml` أضف داخل `<manifest>`:
```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
```

## 4. MLKit - تفعيل Face Detection على Android
في `android/app/build.gradle` أضف:
```gradle
dependencies {
    implementation 'com.google.mlkit:face-detection:16.1.5'
}
```

## 5. iOS Permissions (إذا احتجت iOS)
في `ios/Runner/Info.plist` أضف:
```xml
<key>NSCameraUsageDescription</key>
<string>نحتاج الكاميرا للتحقق من هويتك</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>نحتاج الوصول للصور لرفع هويتك</string>
```

## هيكل المشروع
```
lib/
├── core/
│   ├── config/supabase_config.dart   ← بيانات الاتصال
│   └── providers/auth_provider.dart  ← Riverpod state management
├── models/
│   ├── user_model.dart
│   ├── trip_model.dart
│   └── booking_model.dart
├── services/
│   ├── auth_service.dart             ← Supabase auth
│   └── otp_service.dart              ← Oracle OTP API
├── screens/
│   ├── login_screen.dart             ← إدخال رقم الهاتف
│   ├── otp_screen.dart               ← إدخال OTP (6 خانات)
│   ├── liveness/
│   │   ├── id_upload_screen.dart     ← رفع صورة الهوية
│   │   └── liveness_check_screen.dart ← Blink Detection
│   ├── trips/
│   │   └── trips_screen.dart         ← TabBar (رحلات + حجوزات)
│   ├── home_map_screen.dart          ← الخريطة
│   ├── main_dashboard.dart           ← BottomNav (4 tabs)
│   ├── chat_screen.dart
│   └── profile_dashboard_screen.dart
└── theme/app_theme.dart
```
