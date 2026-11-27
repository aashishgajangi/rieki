import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Play upload key (app/android/key.properties, not in git).
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val forPlay = System.getenv("RIEKI_PLAY") == "1"

// Cloud login (docs/10-cloud.md): Firebase's settings for this app, read from
// ~/AndroidKeys/rieki-google-services.json at build time — never in git.
// Without the file the build has no cloud login (the cloud card stays hidden).
val firebaseFile = File(System.getProperty("user.home"), "AndroidKeys/rieki-google-services.json")
@Suppress("UNCHECKED_CAST")
val firebase: Map<String, String> = if (!firebaseFile.exists()) emptyMap() else {
    val j = groovy.json.JsonSlurper().parse(firebaseFile) as Map<String, Any?>
    val project = j["project_info"] as Map<String, Any?>
    val client = (j["client"] as List<Map<String, Any?>>).first {
        ((it["client_info"] as Map<String, Any?>)["android_client_info"] as Map<String, Any?>)["package_name"] == "com.gajangi.rieki"
    }
    mapOf(
        "google_app_id" to (client["client_info"] as Map<String, Any?>)["mobilesdk_app_id"] as String,
        "google_api_key" to (client["api_key"] as List<Map<String, Any?>>).first()["current_key"] as String,
        "project_id" to project["project_id"] as String,
        "gcm_defaultSenderId" to project["project_number"] as String,
    )
}

android {
    namespace = "com.gajangi.rieki"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.gajangi.rieki"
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
        firebase.forEach { (k, v) -> resValue("string", k, v) }
    }

    buildFeatures {
        resValues = true
    }

    // Play upload key: only for Play Store bundles (tool/build_play.sh sets
    // RIEKI_PLAY=1). Phone test builds keep the debug key, so the release app
    // already on the owner's phone can still be updated without losing data.
    signingConfigs {
        if (forPlay) {
            create("play") {
                storeFile = file(keyProps.getProperty("storeFile") ?: error("app/android/key.properties missing — see docs/06-strategy.md"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (forPlay) "play" else "debug")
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
    // Cloud login only (OwnerLoginChannel.kt); started when the owner signs in.
    implementation(platform("com.google.firebase:firebase-bom:34.0.0"))
    implementation("com.google.firebase:firebase-auth")
}
