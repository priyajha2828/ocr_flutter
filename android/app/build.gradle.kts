plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.tag_reader"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.tag_reader"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Only build the ABIs we actually run on. Without this, AGP runs a full
        // CMake configure + compile for arm64-v8a, armeabi-v7a and x86_64
        // (native assets from package:jni), which is the bulk of a cold debug
        // build on a 4-core machine. RMX3830 and every modern phone is arm64.
        // Requires `disable-abi-filtering=true` in android/gradle.properties,
        // otherwise the Flutter Gradle plugin overwrites this list.
        // Add "x86_64" back when you want to run on an emulator.
        ndk {
            abiFilters.clear()
            abiFilters.addAll(listOf("arm64-v8a"))
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    lint {
        // lintVitalRelease runs by default on release builds and dominates build
        // time (it was still running after 13 minutes on a 4-core machine).
        // Local release APKs for device testing do not need it; run
        // `android\gradlew.bat lint` explicitly before publishing.
        checkReleaseBuilds = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
