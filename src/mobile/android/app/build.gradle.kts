plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.meusveiculos.meus_veiculos"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.meusveiculos.meus_veiculos"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val releaseStoreFile = providers.gradleProperty("releaseStoreFile")
        .orElse(providers.environmentVariable("MEUSVEICULOS_RELEASE_STORE_FILE"))
    val releaseStorePassword = providers.environmentVariable("MEUSVEICULOS_RELEASE_STORE_PASSWORD")
    val releaseKeyAlias = providers.environmentVariable("MEUSVEICULOS_RELEASE_KEY_ALIAS")
    val releaseKeyPassword = providers.environmentVariable("MEUSVEICULOS_RELEASE_KEY_PASSWORD")

    signingConfigs {
        create("release") {
            storeFile = releaseStoreFile.map(::file).orNull
            storePassword = releaseStorePassword.orNull
            keyAlias = releaseKeyAlias.orNull
            keyPassword = releaseKeyPassword.orNull
        }
    }

    buildTypes {
        create("development") {
            initWith(getByName("debug"))
            applicationIdSuffix = ".dev"
            matchingFallbacks += listOf("debug")
        }
        release {
            // Keep the release variant fail-closed without evaluating credentials during
            // project configuration, so debug and Windows tasks remain usable.
            signingConfig = signingConfigs.getByName("release")
        }
    }

}

// O plugin Flutter registra o motor para o tipo personalizado antes de
// initWith(debug) estar refletido em todas as configurações. Mantenha o
// motor nativo coerente com os assets Dart de debug somente nesta variante.
configurations.configureEach {
    if (name.startsWith("development", ignoreCase = true)) {
        resolutionStrategy.eachDependency {
            if (requested.group == "io.flutter" &&
                requested.name in setOf("arm64_v8a_release", "armeabi_v7a_release", "x86_64_release")) {
                useTarget("${requested.group}:${requested.name.removeSuffix("_release")}_debug:${requested.version}")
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

// O buildType "development" tem um ponto de entrada Dart próprio
// (lib/main_development.dart, com o SecurityContext HTTPS restrito a localhost:7443 só
// para uso local) em vez do padrão lib/main.dart. O plugin do Flutter não expõe um
// "target" por buildType/variante na DSL (`flutter { target = ... }` é um valor global
// único) — por isso selecionamos aqui, condicionado às tasks realmente pedidas nesta
// execução do Gradle, para não afetar debug/profile/release (que continuam resolvendo
// para lib/main.dart por padrão).
if (gradle.startParameter.taskNames.any { it.contains("Development", ignoreCase = true) }) {
    extra["target"] = "lib/main_development.dart"
}
