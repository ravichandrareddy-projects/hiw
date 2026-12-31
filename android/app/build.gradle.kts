import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.valtooy.hiw"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    buildFeatures {
        buildConfig = true
    }

    defaultConfig {
        applicationId = "com.valtooy.hiw"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
        manifestPlaceholders["appLabel"] = "HIW"
        manifestPlaceholders["widgetLabel"] = "HIW"
        manifestPlaceholders["authScheme"] = "io.supabase.hiw"
    }

    flavorDimensions += "env"
    productFlavors {
        create("prod") {
            dimension = "env"
            applicationId = "com.valtooy.hiw"
            buildConfigField("boolean", "IS_TEST_FLAVOR", "false")
            buildConfigField("String", "FLAVOR_NAME", "\"prod\"")
            buildConfigField("String", "WIDGET_ACTION_PREFIX", "\"com.valtooy.hiw.WIDGET\"")
            manifestPlaceholders["appLabel"] = "HIW"
            manifestPlaceholders["widgetLabel"] = "HIW"
            manifestPlaceholders["authScheme"] = "io.supabase.hiw"
        }
        create("hiwt") {
            dimension = "env"
            applicationId = "com.valtooy.hiw.test"
            buildConfigField("boolean", "IS_TEST_FLAVOR", "true")
            buildConfigField("String", "FLAVOR_NAME", "\"hiwt\"")
            buildConfigField("String", "WIDGET_ACTION_PREFIX", "\"com.valtooy.hiw.test.WIDGET\"")
            manifestPlaceholders["appLabel"] = "HIWT"
            manifestPlaceholders["widgetLabel"] = "HIWT"
            manifestPlaceholders["authScheme"] = "io.supabase.hiwtest"
        }
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            val isProdReleaseRequested = gradle.startParameter.taskNames.any {
                it.contains("ProdRelease", ignoreCase = true) ||
                    (it.contains("Release", ignoreCase = true) && !it.contains("Hiwt", ignoreCase = true))
            }
            if (!hasReleaseKeystore && isProdReleaseRequested) {
                throw GradleException(
                    "Production release build blocked: android/key.properties is missing. " +
                        "Never sign HIW production releases with debug credentials. " +
                        "Copy android/key.properties.example to android/key.properties and configure your release keystore."
                )
            }
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.3")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// Keep HIW-T (com.valtooy.hiw.test) completely isolated from the production
// Firebase project and avoid missing-client errors in google-services.json.
tasks.matching {
    it.name.contains("Hiwt", ignoreCase = false) &&
        it.name.contains("GoogleServices", ignoreCase = false)
}.configureEach {
    enabled = false
}
