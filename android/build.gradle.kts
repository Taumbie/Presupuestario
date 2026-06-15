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

// Los plugins de Flutter (file_picker, share_plus, sqlite3_flutter_libs, etc.)
// a veces fijan su propio compileSdk antiguo. Las dependencias entre plugins
// (flutter_plugin_android_lifecycle, jni) requieren compilar contra API 36.
// Forzamos compileSdk=36 en todos los subproyectos android para que coincida.
// Importante: este bloque se registra en el `subprojects {}` para que el
// `afterEvaluate` quede agendado ANTES de que Gradle evalue cada subproyecto.
subprojects {
    plugins.withId("com.android.library") {
        afterEvaluate {
            extensions.configure<com.android.build.api.dsl.LibraryExtension>("android") {
                compileSdk = 36
            }
        }
    }
    plugins.withId("com.android.application") {
        afterEvaluate {
            extensions.configure<com.android.build.api.dsl.ApplicationExtension>("android") {
                compileSdk = 36
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}
