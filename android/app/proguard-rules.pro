# Keep Flutter embedding & plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }

# Keep ONNX Runtime & flutter_onnxruntime JNI/reflection classes
-keep class ai.onnxruntime.** { *; }
-keep class com.masicai.flutteronnxruntime.** { *; }
-dontwarn ai.onnxruntime.**

# Keep AndroidX CameraX classes used by camera_android_camerax
-keep class androidx.camera.** { *; }
-keepclassmembers class androidx.camera.** { *; }
-dontwarn androidx.camera.**

# Keep permission_handler & gal
-keep class com.baseflow.permissionhandler.** { *; }

# Suppress optional Play Store deferred component warnings
-dontwarn com.google.android.play.core.**
