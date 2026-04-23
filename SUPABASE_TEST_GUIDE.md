# تعليمات اختبار اتصال Supabase

## ✅ تم إنجازه:

### 1. **تحديث pubspec.yaml**
جميع المكتبات المطلوبة موجودة بالفعل:
- ✅ `supabase_flutter: ^2.12.4`
- ✅ `flutter_riverpod: ^2.5.1`
- ✅ `firebase_core` و `firebase_auth` و `cloud_firestore`
- ✅ جميع المكتبات الأخرى

### 2. **تهيئة main.dart**
تم إضافة الكود الكامل:
```dart
// Initialize Supabase
await Supabase.initialize(
  url: SupabaseConfig.supabaseUrl,
  anonKey: SupabaseConfig.supabaseAnonKey,
);
```

**بيانات الاتصال:**
- Project URL: `https://okbfpyfmdldbsmxjegdy.supabase.co`
- Anon Key: `sb_publishable_e_ll3kfNTRu8EOsyzr4wcQ_6Oeh0PPp`
- Project ID: `okbfpyfmdldbsmxjegdy`

### 3. **شاشة اختبار Supabase**
تم إنشاء `supabase_test_screen.dart` مع:
- ✅ زر اختبار الاتصال بـ Supabase
- ✅ عرض حالة الاتصال (✅ متصل / ❌ فشل)
- ✅ عرض بيانات الاتصال والمشروع
- ✅ اختبار الاستعلام من جدول `profiles`
- ✅ واجهة مستخدم جميلة وسهلة الاستخدام

## 🚀 كيفية الاستخدام:

### الخطوة 1: تشغيل التطبيق
```bash
flutter pub get
flutter run
```

### الخطوة 2: الضغط على زر "اختبر الاتصال"
سيقوم التطبيق بـ:
1. التحقق من حالة المصادقة
2. محاولة الاستعلام من جدول `profiles`
3. عرض نتائج الاختبار

### الخطوة 3: التحقق من الرسائل
- **✅ متصل بـ Supabase بنجاح!** = الاتصال يعمل بشكل صحيح
- **❌ فشل الاتصال** = هناك مشكلة في الاتصال

## 📱 الأجهزة المدعومة:
- Poco C75 (Android)
- جميع أجهزة Android 5.0+
- جميع أجهزة iOS 11.0+

## 🔧 عند الانتهاء من الاختبار:

حرّر السطور التالية في `main.dart`:

```dart
// غيّر من:
home: const SupabaseTestScreen(),

// إلى:
home: session != null ? const MainDashboard() : const LoginScreen(),
```

وأضف هذا السطر مرة أخرى:
```dart
final session = Supabase.instance.client.auth.currentSession;
```

## 📋 الملفات التي تم تعديلها:

1. **lib/main.dart** - تهيئة Supabase والتطبيق
2. **lib/screens/supabase_test_screen.dart** - شاشة الاختبار
3. **pubspec.yaml** - المكتبات (لم تتغير، كانت موجودة بالفعل)

## ✨ المميزات الإضافية:

- معالجة الأخطاء الكاملة
- عرض حالة التحميل
- معلومات تفصيلية عن الاتصال
- دعم اللغة العربية
- واجهة مستخدم احترافية

---

**ملاحظة:** إذا واجهت أي مشكلة، تحقق من:
1. أن تطبيق Supabase enabled على المتصفح
2. اتصالك بالإنترنت
3. أن جدول `profiles` موجود في قاعدة البيانات
