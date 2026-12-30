plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "id.chrstbell.note"
    // flutter_local_notifications compiles against API 37; the app must use at
    // least the same compile SDK. targetSdk stays on Flutter's stable default.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "id.chrstbell.note"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            // Use the stable local debug keystore by default so local and CI
            // release APKs share the same SHA-1 (needed for the Android OAuth
            // client and for in-place updates). CI sets NOTE_KEYSTORE_FILE to
            // the restored copy of the same keystore.
            val keystorePath = System.getenv("NOTE_KEYSTORE_FILE")
                ?: File(System.getProperty("user.home"), ".android/debug.keystore").absolutePath
            storeFile = file(keystorePath)
            storePassword = System.getenv("NOTE_KEYSTORE_PASSWORD") ?: "android"
            keyAlias = System.getenv("NOTE_KEY_ALIAS") ?: "androiddebugkey"
            keyPassword = System.getenv("NOTE_KEY_PASSWORD") ?: "android"
        }
    }

    buildTypes {
        release {
            // Replace with your own keystore before publishing to Google Play.
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // FileProvider for handing downloaded update APKs to the installer.
    implementation("androidx.core:core-ktx:1.13.1")
}

flutter {
    source = "../.."
}
