plugins { id("com.android.application") }
android {
 namespace = "org.example.isolateddiag.probe"
 compileSdk = 35
 defaultConfig { applicationId = "org.example.isolateddiag.probe"; minSdk = 26; targetSdk = 33; versionCode = 2; versionName = "1.1" }
 compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}

