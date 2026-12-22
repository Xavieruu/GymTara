plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val cloudBuild = providers.gradleProperty("gymtaraCloud").orNull == "true"

android {
    namespace = "com.gymtara.gymtara"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.gymtara.gymtara"
        manifestPlaceholders["authScheme"] = if (cloudBuild) "com.gymtara.gymtara.cloud" else "gymtara"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (cloudBuild) {
        val credentials = file(System.getProperty("user.home") + "/.config/gymtara")
        signingConfigs.create("cloud") {
            storeFile = credentials.resolve("cloud.p12")
            storePassword = credentials.resolve("password").readText().trim()
            keyAlias = "gymtara"
            keyPassword = storePassword
        }
    }

    buildTypes {
        release {
            if (cloudBuild) {
                applicationIdSuffix = ".cloud"
                signingConfig = signingConfigs.getByName("cloud")
            } else {
                signingConfig = signingConfigs.getByName("debug")
            }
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
