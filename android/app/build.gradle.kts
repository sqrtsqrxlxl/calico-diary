import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// A checkout beside the main one borrows its key instead of holding a copy.
val signingPropertiesFile = rootProject.file(System.getenv("CALICO_KEY_PROPERTIES") ?: "key.properties")
val signingProperties = Properties()
if (signingPropertiesFile.exists()) {
    signingPropertiesFile.inputStream().use { signingProperties.load(it) }
}

// A build of what is still being tried out, which installs beside calico and shares nothing with it. Set by
// tools/build_nightly.ps1.
val nightly = System.getenv("CALICO_NIGHTLY") == "1"

android {
    namespace = "app.kronoblok.kronoblok"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.kronoblok.kronoblok"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appLabel"] = if (nightly) "calico nightly" else "calico"
        manifestPlaceholders["widgetTask"] = if (nightly) "app.kronoblok.widget.nightly" else "app.kronoblok.widget"
        if (nightly) {
            applicationIdSuffix = ".nightly"
            versionNameSuffix = "-nightly"
        }
    }

    signingConfigs {
        create("release") {
            if (signingPropertiesFile.exists()) {
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
                storeFile = signingPropertiesFile.resolveSibling("app").resolve(signingProperties.getProperty("storeFile"))
                storePassword = signingProperties.getProperty("storePassword")
            }
        }
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
    // Unit tests for the widgets and the reminder, run with `gradlew testDebugUnitTest`. Robolectric runs Android's own
    // code on the computer, so the widgets can be tested without a phone.
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.16")
}

// Flutter copies its assets without telling the unit tests' packaging, which reads the same folder.
tasks.matching { it.name.startsWith("package") && it.name.endsWith("UnitTestForUnitTest") }.configureEach {
    dependsOn(tasks.matching { it.name.startsWith("copyFlutterAssets") && !it.name.contains("Release") && !it.name.contains("Profile") })
}
