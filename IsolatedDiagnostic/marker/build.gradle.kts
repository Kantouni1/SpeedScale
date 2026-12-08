plugins { id("com.android.application") }
android {
 namespace = "org.example.isolateddiag.marker"
 compileSdk = 35
 defaultConfig { applicationId = "org.example.isolateddiag.marker"; minSdk = 26; targetSdk = 33; versionCode = 1; versionName = "1.0" }
 compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
dependencies { compileOnly("de.robv.android.xposed:api:82") }
