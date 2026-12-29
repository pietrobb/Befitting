plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "io.github.pietrobb.befitting"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "io.github.pietrobb.befitting"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // play: rozpoznanie chôdze cez služby Google Play. foss: len senzory telefónu.
    // Rôzne ID, aby sa v teréne dali porovnať obe zostavy na jednom telefóne.
    flavorDimensions += "detector"
    productFlavors {
        create("play") {
            dimension = "detector"
            resValue("string", "app_name", "Befitting")
        }
        create("foss") {
            dimension = "detector"
            applicationIdSuffix = ".foss"
            proguardFile("foss-rules.pro")
            resValue("string", "app_name", "Befitting FOSS")
        }
    }

    buildTypes {
        release {
            // Prototyp sa podpisuje ladiacim kľúčom; vlastný kľúč príde s vydaním (etapa 7).
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// maplibre_gl pribaľuje služby Google len na bodku „tu som“, ktorú appka nepoužíva.
// mobile_scanner stojí na uzavretom ML Kite, foss má namiesto neho ZXing a prázdnu triedu pluginu.
configurations.configureEach {
    if (name.startsWith("foss")) {
        exclude(group = "com.google.android.gms")
        exclude(module = "mobile_scanner")
    }
}

flutter {
    source = "../.."
}

dependencies {
    // FileProvider na zdieľanie trás (Apache-2.0); Flutter ju aj tak pribaľuje.
    implementation("androidx.core:core-ktx:1.16.0")
    // Kroky, váha, tep a spánok z Health Connect (Apache-2.0).
    implementation("androidx.health.connect:connect-client:1.1.0")
    // Čítanie čiarových kódov bez uzavretého kódu (Apache-2.0).
    "fossImplementation"("com.journeyapps:zxing-android-embedded:4.3.0")
    // Activity Recognition Transition API, len v zostave play (Android SDK License).
    "playImplementation"("com.google.android.gms:play-services-location:21.4.0")
    // Len testy (EPL-1.0).
    testImplementation("junit:junit:4.13.2")
}
