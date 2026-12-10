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
