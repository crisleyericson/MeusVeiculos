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
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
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
        // O applicationId sem sufixo é o do aplicativo com dados reais: só o release
        // o usa. Assim `flutter run` (debug/profile) nunca o sobrescreve.
        getByName("debug") {
            applicationIdSuffix = ".debug"
        }
        // Criado pelo plugin do Flutter antes deste bloco; não herda o sufixo acima.
        getByName("profile") {
            applicationIdSuffix = ".profile"
        }
        create("development") {
            initWith(getByName("debug"))
            // -PpacoteTeste isola o integration_test em outro pacote, sem tocar nos
            // dados do app instalado.
            applicationIdSuffix = if (project.hasProperty("pacoteTeste")) ".itest" else ".local"
            // Esquema do redirect OIDC local; "_" não é válido em esquema de URI.
            manifestPlaceholders["redirectScheme"] =
                if (project.hasProperty("pacoteTeste")) "com.meusveiculos.itest" else "com.meusveiculos.local"
            matchingFallbacks += listOf("debug")
        }
        create("staging") {
            initWith(getByName("debug"))
            // ".dev" é o pacote já publicado no assetlinks.json do Staging e o que
            // guarda os dados desse ambiente no aparelho: não renomear.
            applicationIdSuffix = ".dev"
            matchingFallbacks += listOf("debug")
        }
        // Uso diário no aparelho: atualiza o app instalado (mesmo applicationId e
        // assinatura debug), compilado como release, sem depurável e sem INTERNET.
        create("pessoal") {
            initWith(getByName("debug"))
            isDebuggable = false
            applicationIdSuffix = null
            matchingFallbacks += listOf("release")
        }
        release {
            // Keep the release variant fail-closed without evaluating credentials during
            // project configuration, so debug and Windows tasks remain usable.
            signingConfig = signingConfigs.getByName("release")
            // App Link de Production. O padrão reservado nunca casa com um domínio real.
            manifestPlaceholders["appLinkHost"] = providers
                .environmentVariable("MEUSVEICULOS_APP_LINK_HOST").getOrElse("production.invalid")
            manifestPlaceholders["appLinkPath"] = providers
                .environmentVariable("MEUSVEICULOS_APP_LINK_PATH").getOrElse("/mobile/callback")
        }
    }

}

// O plugin Flutter registra o motor para o tipo personalizado antes de
// initWith(debug) estar refletido em todas as configurações. Mantenha o
// motor nativo coerente com os assets Dart de debug somente nesta variante.
configurations.configureEach {
    if (name.startsWith("development", ignoreCase = true) ||
        name.startsWith("staging", ignoreCase = true)
    ) {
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.16")
    testImplementation("org.ow2.asm:asm:9.9")
    testImplementation("org.ow2.asm:asm-commons:9.9")
    testImplementation("org.ow2.asm:asm-tree:9.9")
    testImplementation("org.ow2.asm:asm-util:9.9")
}

// Com Robolectric (`isIncludeAndroidResources = true`), Gradle 9 exige
// dependência explícita sobre `copyFlutterAssets*` nos unit tests.
tasks.configureEach {
    if (name == "packageDebugUnitTestForUnitTest") {
        dependsOn("copyFlutterAssetsDebug")
    }
}

// Cada ambiente tem um ponto de entrada Dart próprio. O plugin do Flutter não expõe
// "target" por buildType na DSL (`flutter { target = ... }` é global): a task de um
// ambiente nomeado o escolhe aqui, e a validação abaixo vale para qualquer execução.
val entradaDevelopment = "lib/main_development.dart"
val entradaStaging = "lib/main_staging.dart"

if (!project.hasProperty("target")) {
    val tarefas = gradle.startParameter.taskNames
    if (tarefas.any { it.contains("Development", ignoreCase = true) }) {
        extra["target"] = entradaDevelopment
    } else if (tarefas.any { it.contains("Staging", ignoreCase = true) }) {
        extra["target"] = entradaStaging
    }
}

// Falha fechado antes de compilar o Dart: cobre `assemble`, `build`, IDE e `flutter run -t`.
tasks.withType<com.flutter.gradle.tasks.FlutterTask>().configureEach {
    doFirst {
        val variante = name.removePrefix("compileFlutterBuild")
        val alvo = (targetPath ?: "lib/main.dart").replace('\\', '/')
        fun aponta(entrada: String) = alvo == entrada || alvo.endsWith("/$entrada")
        val compativel = when (variante) {
            "Development" -> aponta(entradaDevelopment) || alvo.contains("integration_test/")
            "Staging" -> aponta(entradaStaging)
            "Release", "Pessoal" -> aponta("lib/main.dart")
            // Debug/Profile: main.dart e os alvos temporários do `flutter test`.
            else -> !aponta(entradaDevelopment) && !aponta(entradaStaging)
        }
        if (!compativel) {
            throw GradleException("Ponto de entrada $alvo incompatível com o build $variante.")
        }
    }
}
