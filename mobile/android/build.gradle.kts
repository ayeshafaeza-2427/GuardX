allprojects {
    repositories {
        google()
        mavenCentral()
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

// Align Android library plugins that hardcode compileSdk < 36 (e.g., file_picker 8.3.7,
// permission_handler_android 12.1.0, flutter_secure_storage 9.2.4, connectivity_plus 6.1.5,
// jni/jni_flutter) with Flutter 3.50.4 / flutter_plugin_android_lifecycle (requires API 36+).
subprojects {
    if (project.name != "app") {
        afterEvaluate {
            val androidExt = extensions.findByName("android") ?: return@afterEvaluate
            val getCompileSdk = androidExt.javaClass.methods.firstOrNull {
                it.name == "getCompileSdk" && it.parameterCount == 0
            }
            val current = (getCompileSdk?.invoke(androidExt) as? Number)?.toInt()
            if (current == null || current < 36) {
                val setCompileSdk = androidExt.javaClass.methods.firstOrNull {
                    it.name == "setCompileSdk" && it.parameterCount == 1
                } ?: androidExt.javaClass.methods.firstOrNull {
                    it.name == "compileSdkVersion" &&
                        it.parameterCount == 1 &&
                        it.parameterTypes[0] == Int::class.javaPrimitiveType
                }
                setCompileSdk?.invoke(androidExt, 36)
                logger.lifecycle("GuardX: aligned ${project.name} compileSdk $current -> 36")
            }
            if (project.name == "camera_android_camerax") {
                dependencies.add("implementation", "androidx.concurrent:concurrent-futures:1.2.0")
                logger.lifecycle("GuardX: added concurrent-futures:1.2.0 to camera_android_camerax")
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
