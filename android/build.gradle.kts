import com.android.build.gradle.BaseExtension
import org.gradle.api.file.Directory
import org.gradle.api.tasks.Delete
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

allprojects {
    repositories {
        google()
        maven { url = uri("https://maven-central.storage-download.googleapis.com/maven2/") }
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Force compileSdk 36 on all Android modules (plugins like flutter_keyboard_visibility ship with 31).
subprojects {
    if (!state.executed) {
        afterEvaluate {
            extensions.findByType(BaseExtension::class.java)?.apply {
                compileSdkVersion(36)
            }
            extensions.findByType(BaseExtension::class.java)?.compileOptions {
                sourceCompatibility = JavaVersion.VERSION_17
                targetCompatibility = JavaVersion.VERSION_17
            }
        }
    }
    tasks.withType<KotlinCompile>().configureEach {
        compilerOptions { jvmTarget.set(JvmTarget.JVM_17) }
    }
}

// AGP 9 re-enables lintVital after configuration; skip it on the task graph
// so plugin modules (barcode_scan2, firebase_core, …) cannot crash release packaging.
gradle.taskGraph.whenReady {
    gradle.taskGraph.allTasks
        .filter { it.name.startsWith("lint") }
        .forEach { task ->
            task.enabled = false
            task.onlyIf { false }
        }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}