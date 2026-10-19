# Regras do R8 para a build de release.

# O SDK de anúncios do Google usa o WorkManager, que cria o banco Room por reflexão
# (WorkDatabase_Impl). Sem isto o app fecha ao abrir na build de release.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.** { *; }
-keep class androidx.startup.** { *; }

# Google Mobile Ads / UMP.
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.android.ump.** { *; }
-dontwarn com.google.android.gms.**
