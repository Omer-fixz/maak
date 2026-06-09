allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// ─── إصلاح توافق المكتبات مع AGP 8.x و Kotlin 2.1.x برمجياً ──────────────────
subprojects {
    afterEvaluate {
        val project = this
        if (project.plugins.hasPlugin("com.android.library") || project.plugins.hasPlugin("com.android.application")) {
            val android = project.extensions.findByName("android") as? com.android.build.gradle.BaseExtension
            android?.apply {
                // 1. فرض الـ Namespace (يحل مشكلة lifecycle و maps و sqflite)
                if (namespace == null) {
                    namespace = "io.flutter.plugins.${project.name.replace("-", ".")}"
                }
                
                // 2. توحيد إصدارات الـ SDK
                compileSdkVersion(35)
                
                // 3. تجاوز أخطاء الـ Lint التي قد توقف البناء في المكتبات القديمة
                lintOptions {
                    isCheckReleaseBuilds = false
                    isAbortOnError = false
                }
            }
        }

        // 4. حل مشكلة إصدار Kotlin و AndroidX في جميع المكتبات الفرعية
        project.configurations.all {
            resolutionStrategy.eachDependency {
                if (requested.group == "org.jetbrains.kotlin") {
                    useVersion("2.1.0")
                }
                if (requested.group == "androidx.core" && (requested.name == "core" || requested.name == "core-ktx")) {
                    useVersion("1.15.0")
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
