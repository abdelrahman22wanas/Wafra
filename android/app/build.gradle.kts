import java.util.Properties
import java.util.Base64
import java.net.URI
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingPropertiesFile = rootProject.file("key.properties")
val signingProperties = Properties().apply {
    if (signingPropertiesFile.isFile) {
        signingPropertiesFile.inputStream().use { load(it) }
    }
}

fun signingValue(property: String, environmentVariable: String): String? =
    signingProperties.getProperty(property)?.takeIf { it.isNotBlank() }
        ?: System.getenv(environmentVariable)?.takeIf { it.isNotBlank() }

val releaseStorePath = signingValue("storeFile", "WAFRA_RELEASE_STORE_FILE")
val releaseStorePassword = signingValue("storePassword", "WAFRA_RELEASE_STORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "WAFRA_RELEASE_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "WAFRA_RELEASE_KEY_PASSWORD")
val releaseSigningReady = releaseStorePath != null &&
    releaseStorePassword != null &&
    releaseKeyAlias != null &&
    releaseKeyPassword != null &&
    rootProject.file(releaseStorePath).isFile

val releasePrivacyPolicyUrl = providers.gradleProperty("dart-defines").orNull
    .orEmpty()
    .split(',')
    .asSequence()
    .mapNotNull { encoded ->
        runCatching { String(Base64.getDecoder().decode(encoded), Charsets.UTF_8) }
            .getOrNull()
    }
    .firstOrNull { it.startsWith("PRIVACY_POLICY_URL=") }
    ?.substringAfter('=')

fun isReleasePrivacyPolicyUrl(value: String?): Boolean {
    val uri = value?.let { runCatching { URI(it) }.getOrNull() } ?: return false
    val host = uri.host?.lowercase() ?: return false
    return uri.scheme.equals("https", ignoreCase = true) &&
        uri.userInfo == null &&
        uri.path.isNotBlank() &&
        host != "example.com" &&
        host != "example.net" &&
        host != "example.org" &&
        !host.endsWith(".example") &&
        host != "localhost" &&
        !host.endsWith(".localhost") &&
        !host.endsWith(".test") &&
        !host.endsWith(".invalid")
}

val releasePrivacyPolicyReady = isReleasePrivacyPolicyUrl(releasePrivacyPolicyUrl)

android {
    namespace = "io.github.abdelrahman22wanas.wafra"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications (java.time on older Android).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Permanent Android id; keep it in sync with the iOS bundle id later.
        applicationId = "io.github.abdelrahman22wanas.wafra"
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

    signingConfigs {
        create("release") {
            if (releaseSigningReady) {
                storeFile = rootProject.file(releaseStorePath!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

val validateReleaseConfiguration by tasks.registering {
    doLast {
        if (!releaseSigningReady) {
            throw GradleException(
                "Release signing is not configured. Add android/key.properties " +
                    "or set WAFRA_RELEASE_STORE_FILE, WAFRA_RELEASE_STORE_PASSWORD, " +
                    "WAFRA_RELEASE_KEY_ALIAS, and WAFRA_RELEASE_KEY_PASSWORD."
            )
        }
        if (!releasePrivacyPolicyReady) {
            throw GradleException(
                "Release needs a non-placeholder HTTPS privacy policy URL. " +
                    "Pass --dart-define=PRIVACY_POLICY_URL=https://your-domain/policy."
            )
        }
    }
}

tasks.configureEach {
    if (name == "assembleRelease" || name == "bundleRelease") {
        dependsOn(validateReleaseConfiguration)
    }
}

dependencies {
    // Backports the Java 8+ language APIs used by flutter_local_notifications.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
