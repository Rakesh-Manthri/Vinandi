import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingFile = rootProject.file("key.properties")
val signingProperties = Properties().apply {
    if (signingFile.isFile) signingFile.inputStream().use { load(it) }
}
val signingKeys = mapOf(
    "storeFile" to "VINANDI_KEYSTORE",
    "storePassword" to "VINANDI_STORE_PASSWORD",
    "keyAlias" to "VINANDI_KEY_ALIAS",
    "keyPassword" to "VINANDI_KEY_PASSWORD",
)
val productionSigning = signingFile.isFile ||
    signingKeys.values.any { System.getenv(it) != null } ||
    System.getenv("VINANDI_REQUIRE_PRODUCTION_SIGNING") == "true"

fun signingValue(key: String): String {
    val variable = signingKeys.getValue(key)
    val value = System.getenv(variable) ?: signingProperties.getProperty(key)
    if (value.isNullOrBlank()) {
        throw GradleException("Missing release signing value: set $variable or $key in android/key.properties.")
    }
    return value
}

android {
    namespace = "io.github.rakeshmanthri.vinandi"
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
        applicationId = "io.github.rakeshmanthri.vinandi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (productionSigning) {
            create("production") {
                storeFile = file(signingValue("storeFile")).also {
                    if (!it.isFile) throw GradleException("Release keystore file not found: $it")
                }
                storePassword = signingValue("storePassword")
                keyAlias = signingValue("keyAlias")
                keyPassword = signingValue("keyPassword")
            }
        }
    }
    buildTypes {
        release {
            signingConfig = if (productionSigning) {
                signingConfigs.getByName("production")
            } else {
                logger.warn("No production keystore configured. Release builds use the debug key for testing only.")
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    implementation("com.google.android.gms:play-services-cast-framework:22.1.0")
}
flutter {
    source = "../.."
}
