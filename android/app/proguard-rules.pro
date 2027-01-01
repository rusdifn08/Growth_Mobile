# Flutter embedding & plugin wrapper rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep native JNI entrypoints intact
-keepclasseswithmembernames class * {
    native <methods>;
}

# flutter_rust_bridge & JNA bindings
-keep class com.flutter_rust_bridge.** { *; }
-keep class com.sun.jna.** { *; }
-keep class * implements com.sun.jna.** { *; }

# Android Home Widget receiver
-keep class com.example.mobile_productivity.HomeWidgetProvider { *; }
-keep class es.antonborri.home_widget.** { *; }

# FileProvider / OTA / video_compress / sqflite
-keep class androidx.core.content.FileProvider { *; }
-keep class com.crazecoder.openfile.** { *; }
-keep class com.otaliastudios.transcoder.** { *; }
-keep class com.tekartik.sqflite.** { *; }

# Suppress harmless warnings from optional reflection dependencies
-dontwarn com.sun.jna.**
-dontwarn javax.annotation.**
-dontwarn org.slf4j.**
-dontwarn com.google.errorprone.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**
