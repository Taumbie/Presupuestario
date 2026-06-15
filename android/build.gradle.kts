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
subprojects {
    project.evaluationDependsOn(":app")

    // Los plugins de Flutter (file_picker, share_plus, sqlite3_flutter_libs, etc.)
    // a veces fijan su propio compileSdk antiguo. Las dependencias entre plugins
    // (flutter_plugin_android_lifecycle, jni) requieren compilar contra API 36.
    // Forzamos compileSdk=36 en todos los subproyectos android para que coincida.
    afterEvaluate {
        plugins.withId("com.android.library") {
            extensions.configure<com.android.build.api.dsl.LibraryExtension>("android") {
                compileSdk = 36
            }
        }
        plugins.withId("com.android.application") {
            extensions.configure<com.android.build.api.dsl.ApplicationExtension>("android") {
                compileSdk = 36
            }
        }
    }
}
