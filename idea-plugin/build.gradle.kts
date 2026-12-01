plugins {
    id("org.jetbrains.intellij.platform") version "2.20.1"
    kotlin("jvm") version "2.4.21"
}

group = "mermaid3d"
version = "0.1.0"

repositories {
    mavenCentral()
    intellijPlatform {
        defaultRepositories()
    }
}

dependencies {
    intellijPlatform {
        val localIde = providers.gradleProperty("ideaLocalPath")
        if (localIde.isPresent) {
            local(localIde.get())
        } else {
            intellijIdea(providers.gradleProperty("ideaVersion"))
        }
        // The embedded Chromium browser is a bundled plugin since 2026.2.
        bundledPlugin("com.intellij.modules.jcef")
    }
    testImplementation(kotlin("test"))
    testImplementation("junit:junit:4.13.2")
}

kotlin {
    jvmToolchain(25)
}

intellijPlatform {
    buildSearchableOptions = false
    pluginConfiguration {
        ideaVersion {
            sinceBuild = "262"
        }
    }
}

tasks {
    // The diagram page (HTML, CSS, JS and the embedded wasm module) is built
    // in the parent project with `moon run scripts/build.mbtx`.
    processResources {
        from("../web") {
            into("web")
            include("index.html", "style.css", "app.js", "wasm.js", "samples.js")
        }
    }
    test {
        useJUnit()
    }
}
