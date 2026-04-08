allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// AGP 8+ requires every Android module to declare a namespace.
// Some older Flutter plugins (e.g. flutter_bluetooth_serial) don't, which breaks builds.
// This assigns a fallback namespace to any Android subproject missing one.
subprojects {
    afterEvaluate {
        extensions.findByName("android")?.let { androidExt ->
            try {
                val current = androidExt.javaClass.methods
                    .firstOrNull { it.name == "getNamespace" && it.parameterCount == 0 }
                    ?.invoke(androidExt) as? String

                if (current.isNullOrBlank()) {
                    val setNs = androidExt.javaClass.methods
                        .firstOrNull { it.name == "setNamespace" && it.parameterCount == 1 }
                    setNs?.invoke(androidExt, "missing.namespace.${project.name}")
                }
            } catch (_: Throwable) {
                // Best-effort: if plugin uses a different Android extension type, ignore.
            }
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
