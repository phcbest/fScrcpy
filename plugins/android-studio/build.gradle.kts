import org.jetbrains.intellij.platform.gradle.TestFrameworkType
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("java")
    id("org.jetbrains.kotlin.jvm") version "2.3.0"
    id("org.jetbrains.intellij.platform") version "2.20.1"
}

group = providers.gradleProperty("pluginGroup").get()
version = providers.gradleProperty("pluginVersion").get()

repositories {
    mavenCentral()
    intellijPlatform {
        defaultRepositories()
    }
}

val localStudioPath: String? = providers.gradleProperty("androidStudioPath").orNull
    ?: System.getenv("ANDROID_STUDIO_PATH")
    ?: listOf(
        "C:\\Program Files\\Android\\Android Studio",
        "${System.getProperty("user.home")}\\AppData\\Local\\Programs\\Android Studio",
        "/Applications/Android Studio.app/Contents",
        "/opt/android-studio",
    ).firstOrNull { file(it).exists() }

dependencies {
    intellijPlatform {
        if (localStudioPath != null && file(localStudioPath).exists()) {
            local(localStudioPath)
        } else {
            androidStudio("2024.3.1.13")
        }
        bundledPlugin("com.intellij.java")
        testFramework(TestFrameworkType.Platform)
    }

    testImplementation("junit:junit:4.13.2")
}

java {
    sourceCompatibility = JavaVersion.VERSION_21
    targetCompatibility = JavaVersion.VERSION_21
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_21)
    }
}

intellijPlatform {
    pluginConfiguration {
        id = "com.fscrcpy.companion"
        name = "fScrcpy Companion"
        version = providers.gradleProperty("pluginVersion")
        description = """
            Lightweight bidirectional companion plugin bridging Android Studio with fScrcpy Desktop.
            <ul>
              <li>One-click high-FPS independent mirroring from Android Studio toolbar (replaces heavy Running Devices).</li>
              <li>Automatic multi-project context sync (applicationId, build variant, Git branch/commit, SDK ADB alignment).</li>
              <li>Editor gutter icons &amp; context menu to launch Activities and AndroidManifest DeepLinks directly on phone.</li>
              <li>Bidirectional reverse control from fScrcpy: multi-project PSI Jump-to-Source and one-click Attach Debugger.</li>
              <li>Optional Run-auto-focus and zero-polling APK push after Gradle builds.</li>
            </ul>
        """.trimIndent()
        ideaVersion {
            sinceBuild = "241"
            untilBuild = provider { null }
        }
        vendor {
            name = "fScrcpy"
            url = "https://github.com/phcbest/fScrcpy"
        }
    }

    buildSearchableOptions = false
}

tasks {
    withType<JavaCompile> {
        sourceCompatibility = "21"
        targetCompatibility = "21"
    }

    withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile> {
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_21)
        }
    }

    test {
        useJUnit()
    }

    register<Copy>("syncPluginAsset") {
        group = "distribution"
        description = "Builds, tests, and syncs the companion plugin ZIP into Flutter assets/plugins/."
        dependsOn(named("test"), named("buildPlugin"))
        from(named("buildPlugin"))
        into(layout.projectDirectory.dir("../../assets/plugins"))
        rename { "fscrcpy-android-studio-companion.zip" }
        doLast {
            val outFile = layout.projectDirectory.file("../../assets/plugins/fscrcpy-android-studio-companion.zip").asFile
            logger.lifecycle("Synced Android Studio Companion Plugin v${project.version} -> ${outFile.absolutePath} (${outFile.length()} bytes)")
        }
    }
}
