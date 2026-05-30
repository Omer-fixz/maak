# Flutter/Dart
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Supabase / Realtime
-keep class io.supabase.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# Google ML Kit (Face Detection)
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# Google Play Core (often missing in ML Kit Face Detection, causes R8 to fail)
-dontwarn com.google.android.play.core.**

# Isar
-keep class dev.isar.** { *; }

# Cloudinary
-dontwarn org.codehaus.**
-dontwarn java.nio.**

# General
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-dontwarn javax.annotation.**
