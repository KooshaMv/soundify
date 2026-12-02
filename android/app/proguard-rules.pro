# Flutter's own rules are added by the Flutter Gradle plugin.
# Keep the media session / audio service classes used by just_audio_background.
-keep class com.ryanheise.** { *; }
# Keep the biometric prompt classes used by local_auth.
-keep class androidx.biometric.** { *; }
# flutter_secure_storage (Tink)
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
-dontwarn com.google.android.play.core.**
