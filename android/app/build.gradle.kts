import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

fun envOrProp(envName: String, propName: String): String? =
    System.getenv(envName)?.takeIf { it.isNotBlank() }
        ?: keystoreProperties.getProperty(propName)?.takeIf { it.isNotBlank() }

fun resolveStoreFile(raw: String?): java.io.File? {
    if (raw.isNullOrBlank()) return null
    val direct = file(raw)
    if (direct.isAbsolute || direct.exists()) return direct.takeIf { it.exists() }
    // key.properties storeFile is usually relative to android/app/
    val fromApp = file(raw)
    if (fromApp.exists()) return fromApp
    val fromAndroid = rootProject.file(raw)
    if (fromAndroid.exists()) return fromAndroid
    return null
}

val releaseStoreRaw =
    envOrProp("ANDROID_KEYSTORE_PATH", "storeFile")
        ?: listOf("upload.keystore", "upload-ci.keystore", "release.keystore")
            .firstOrNull { file(it).exists() }
val releaseStoreFile = resolveStoreFile(releaseStoreRaw)
val releaseStorePassword = envOrProp("ANDROID_KEYSTORE_PASSWORD", "storePassword")
val releaseKeyAlias = envOrProp("ANDROID_KEY_ALIAS", "keyAlias")
val releaseKeyPassword = envOrProp("ANDROID_KEY_PASSWORD", "keyPassword")
val releaseSigningConfigured =
    releaseStoreFile != null &&
        !releaseStorePassword.isNullOrBlank() &&
        !releaseKeyAlias.isNullOrBlank() &&
        !releaseKeyPassword.isNullOrBlank()

android {
    namespace = "com.ekddigital.connect.ekd_connect_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.ekddigital.connect.ekd_connect_mobile"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (releaseSigningConfigured) {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                enableV1Signing = true
                enableV2Signing = true
            }
        }
        getByName("debug") {
            enableV1Signing = true
            enableV2Signing = true
        }
    }

    buildTypes {
        release {
            // Prefer upload/release keystore (CI secrets or key.properties).
            // Fall back to debug keystore so local/CI sideload APKs still install,
            // but always require v1+v2 signing (AGP 9 defaults can omit v1).
            signingConfig =
                if (releaseSigningConfigured) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
        }
    }

    // Uncompressed / page-aligned .so (AGP default for minSdk>=23) makes apksigner
    // skip JAR v1 even with --v1-signing-enabled. Legacy packaging restores v1 so
    // sideload installers that require META-INF signature files can install.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // FileProvider for in-app updates.
    implementation("androidx.core:core:1.13.1")
}

flutter {
    source = "../.."
}
