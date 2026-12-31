import java.util.Properties

// Clave de subida a Play. El archivo vive solo en la máquina del desarrollador (está en .gitignore).
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) keystorePropertiesFile.inputStream().use { load(it) }
}

fun claveDeFirma(nombre: String): String =
    keystoreProperties.getProperty(nombre) ?: throw GradleException("Falta \"$nombre\" en android/key.properties")

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.alejandrovaldez.santorosario"
    // flutter_local_notifications 22 exige compileSdk 36 y receive_sharing_intent 1.9 exige 37.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Necesario para las notificaciones programadas.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.alejandrovaldez.santorosario"
        // flutter_local_notifications 21+ exige Android 7.0 (API 24).
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = claveDeFirma("keyAlias")
                keyPassword = claveDeFirma("keyPassword")
                storeFile = file(claveDeFirma("storeFile"))
                storePassword = claveDeFirma("storePassword")
            }
        }
    }

    buildTypes {
        // La versión de prueba se instala junto a la de verdad, sin tocarla.
        debug {
            applicationIdSuffix = ".prueba"
        }
        release {
            // Sin key.properties (por ejemplo en CI) se firma con la clave de depuración.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
