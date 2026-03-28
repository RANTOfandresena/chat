allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory
    .dir("../../build")
    .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    // Configuration du répertoire de build
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // On applique la logique de correction du namespace
    // en vérifiant si le projet n'a pas déjà été évalué
    val fixNamespace = Action<Project> {
        val android = extensions.findByName("android") as? com.android.build.gradle.BaseExtension
        android?.apply {
            if (namespace == null) {
                namespace = project.group.toString().ifEmpty { "com.example.${project.name.replace(":", ".")}" }
            }
        }
    }

    if (project.state.executed) {
        fixNamespace.execute(project)
    } else {
        project.afterEvaluate(fixNamespace)
    }
}

// Ce bloc doit rester à part et après les configurations de base
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
