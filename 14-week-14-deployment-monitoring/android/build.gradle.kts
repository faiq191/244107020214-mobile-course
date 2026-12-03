buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // Week 14: Crashlytics Gradle plugin (not available as a plugin
        // marker, so it is added through the buildscript classpath).
        classpath("com.google.firebase:firebase-crashlytics-gradle:3.0.8")
    }
}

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
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
