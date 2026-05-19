import org.jetbrains.kotlin.gradle.tasks.KotlinCompile
import org.gradle.api.tasks.compile.JavaCompile

apply(from = "cmake-version.gradle")

/**
 * Modernization Strategy for Maak Project
 */

fun Project.optimizeKotlinCompiler() {
    // فرض الإعدادات بعد تقييم المشروع لضمان تجاوز إعدادات المكتبات الخارجية
    afterEvaluate {
        tasks.withType<JavaCompile>().configureEach {
            sourceCompatibility = "17"
            targetCompatibility = "17"
        }

        tasks.withType<KotlinCompile>().configureEach {
            @Suppress("DEPRECATION")
            kotlinOptions {
                jvmTarget = "17"
                
                // معالجة المشاكل الخاصة ببعض المكتبات الشهيرة
                val problematicPlugins = listOf(
                    "google_maps_flutter_android", "firebase", "google_mlkit", 
                    "image_picker", "camera", "flutter_local_notifications", "app_links"
                )
                
                if (problematicPlugins.any { project.path.contains(it) || project.name.contains(it) }) {
                    languageVersion = "1.9"
                    apiVersion = "1.9"
                    freeCompilerArgs = freeCompilerArgs + listOf("-Xuse-k2=false", "-Xskip-metadata-version-check")
                }
            }
        }
    }

    // توحيد نسخ Kotlin stdlib لتجنب تعارض الـ metadata
    configurations.all {
        resolutionStrategy.eachDependency {
            if (requested.group == "org.jetbrains.kotlin" && requested.name.startsWith("kotlin-stdlib")) {
                useVersion("2.1.10")
            }
        }
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
    extra.set("minSdkVersion", 24)
    extra.set("targetSdkVersion", 36)
    extra.set("compileSdkVersion", 36)
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    
    optimizeKotlinCompiler()

    afterEvaluate {
        if (plugins.hasPlugin("com.android.library") || plugins.hasPlugin("com.android.application")) {
            val android = extensions.findByName("android") as? com.android.build.gradle.BaseExtension
            android?.apply {
                if (namespace == null) {
                    namespace = "maak.fixz.generated.${project.name.replace("-", ".").replace("_", ".")}"
                }
                
                compileSdkVersion(36)
                
                compileOptions {
                    sourceCompatibility = JavaVersion.VERSION_17
                    targetCompatibility = JavaVersion.VERSION_17
                }

                defaultConfig {
                    minSdkVersion(24)
                    if (this is com.android.build.gradle.internal.dsl.DefaultConfig) {
                        targetSdk = 36
                    }
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
