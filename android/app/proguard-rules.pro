# ML Kit text recognition ships separate artifacts per script. The app only
# bundles the Latin recognizer, but google_mlkit_text_recognition references
# the Chinese, Devanagari, Japanese and Korean option classes, so R8 reports
# them as missing. They are never loaded at runtime because OcrService uses
# TextRecognitionScript.latin, so suppressing the warnings is safe.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Google Play Services (pulled in by ML Kit) references its own resource
# classes reflectively from GoogleApiAvailability. R8 cannot see those R
# classes and reports them as missing, even though the resources are present
# in the merged APK.
-dontwarn com.google.android.gms.base.R$*
-dontwarn com.google.android.gms.common.R$*

# ---------------------------------------------------------------------------
# ML Kit component discovery (text recognition + barcode scanning)
#
# This is what breaks the RELEASE build only. The Flutter Gradle plugin turns
# on isMinifyEnabled (R8) and isShrinkResources for every release build, so
# the rules in this file never ran in debug.
#
# ML Kit lists its components as meta-data in AndroidManifest.xml
# (com.google.firebase.components:com.google.mlkit.vision.text.internal.TextRegistrar,
# etc.) and firebase-components' ComponentDiscovery loads them by name with
# Class.newInstance(). Because that constructor call is reflective, R8 thinks
# the no-argument constructors are unused and strips them. At startup the app
# then logs:
#
#   W ComponentDiscovery: Could not instantiate
#     com.google.mlkit.vision.text.internal.TextRegistrar
#   Caused by: java.lang.NoSuchMethodException: ...TextRegistrar.<init> []
#
# ML Kit therefore registers no text recognizer and no barcode scanner, so
# processImage() returns nothing (or throws) and label/tag reading silently
# stops working in release APKs while debug builds keep working.
#
# Keep the registrars (name + no-arg constructor) so discovery succeeds.
# ---------------------------------------------------------------------------
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}

# Keep the ML Kit public API and internals that are resolved by name or
# reached through the registrar/JNI (TextRecognizer, BarcodeScanner,
# options, bundled model loaders, etc.).
-keep class com.google.mlkit.** { *; }

# Bundled OCR / barcode pipelines live in Play Services internal packages and
# are invoked from native code and reflection, so keep them too.
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_** { *; }

-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.internal.mlkit_**
