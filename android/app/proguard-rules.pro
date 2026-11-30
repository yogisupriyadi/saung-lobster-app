# =====================================================
# ProGuard / R8 Rules — SaungLobster (Flutter Release)
# =====================================================

# 1. Flutter Engine & Plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# 2. flutter_local_notifications (Scheduled receivers & Gson reflection)
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keepattributes Signature, InnerClasses, EnclosingMethod

# 3. Firebase (Auth, Firestore, Messaging) & gRPC / Protobuf
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class com.google.protobuf.** { *; }
-keep class io.grpc.** { *; }
-dontwarn com.google.firebase.**
-dontwarn io.grpc.**
-dontwarn javax.annotation.**

# 4. mobile_scanner (ML Kit Barcode & CameraX)
-keep class com.google.mlkit.** { *; }
-keep class androidx.camera.** { *; }
-keep class dev.steenbakker.mobile_scanner.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn androidx.camera.**

# 5. Geolocator, Geocoding, Printing, Connectivity
-keep class com.baseflow.geolocator.** { *; }
-keep class com.baseflow.geocoding.** { *; }
-keep class net.nfet.flutter.printing.** { *; }
-keep class dev.fluttercommunity.plus.connectivity.** { *; }
