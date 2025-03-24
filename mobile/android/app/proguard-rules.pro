# Flutter specific rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep your app-specific classes that use native code or reflection
-keep class com.yourcompany.yourapp.** { *; }

# Preserve all annotations
-keepattributes *Annotation*

# Preserve all public classes with their public and protected fields and methods
-keep public class * {
    public protected *;
}

# Preserve the special static methods that are required in all enumeration classes
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Preserve native method names and the names of classes that contain native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Preserve WebView-related classes and their methods
-keep public class * extends android.webkit.WebView
-keep public class * extends android.webkit.WebViewClient

# Preserve JavaScript interface methods
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

# Keep json serialization classes
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.** { *; }
-keep class org.json.** { *; }

# Keep Dart-specific methods
-keep class **.generated.** { *; }