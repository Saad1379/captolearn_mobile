import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.bytesforge.captolearn"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.bytesforge.captolearn"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val keystoreProperties = Properties()
            val keystorePropertiesFile = rootProject.file("key.properties")
            if (keystorePropertiesFile.exists()) {
                keystoreProperties.load(FileInputStream(keystorePropertiesFile))
            }
            
            val keyAliasStr = keystoreProperties["keyAlias"] as String?
            val keyPasswordStr = keystoreProperties["keyPassword"] as String?
            val storeFileStr = keystoreProperties["storeFile"] as String?
            val storePasswordStr = keystoreProperties["storePassword"] as String?

            println("DEBUG: keyAlias found: ${keyAliasStr != null}")
            println("DEBUG: keyPassword found: ${keyPasswordStr != null}")
            println("DEBUG: storeFile found: ${storeFileStr != null}")
            println("DEBUG: storePassword found: ${storePasswordStr != null}")
            if (storeFileStr != null) {
                println("DEBUG: storeFile path: ${rootProject.file(storeFileStr).absolutePath}")
            }

            keyAlias = keyAliasStr
            keyPassword = keyPasswordStr
            storeFile = storeFileStr?.let { file(it) }
            storePassword = storePasswordStr
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}
