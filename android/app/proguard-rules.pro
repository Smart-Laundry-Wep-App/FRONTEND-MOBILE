# Keep Flutter & Gson/OkHttp reflection classes cleanly preserved under R8 minification
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
