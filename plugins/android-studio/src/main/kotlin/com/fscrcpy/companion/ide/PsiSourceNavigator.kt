package com.fscrcpy.companion.ide

import com.fscrcpy.companion.context.ProjectContextCollector
import com.intellij.openapi.application.ApplicationManager
import com.intellij.openapi.fileEditor.OpenFileDescriptor
import com.intellij.openapi.project.Project
import com.intellij.openapi.project.ProjectManager
import com.intellij.openapi.vfs.VirtualFile
import com.intellij.openapi.wm.WindowManager
import com.intellij.psi.JavaPsiFacade
import com.intellij.psi.search.FilenameIndex
import com.intellij.psi.search.GlobalSearchScope
import java.io.File
import java.util.concurrent.CompletableFuture

/**
 * Multi-project IntelliJ PSI source navigator:
 * - Resolves Activity / Fragment / Crash stack frames across ALL open Android Studio projects
 * - Uses `JavaPsiFacade.findClass` (supports project sources + compiled third-party SDK classes)
 * - Falls back to `FilenameIndex` for top-level Kotlin files (e.g. Compose screens)
 * - Brings the matching Android Studio window to the foreground and jumps to the exact line
 */
object PsiSourceNavigator {

    data class NavigationResult(
        val ok: Boolean,
        val message: String? = null,
        val projectName: String? = null,
        val filePath: String? = null,
        val lineNumber: Int? = null,
    )

    fun openSymbolAcrossProjects(
        className: String?,
        fileName: String?,
        lineNumber: Int?,
        packageName: String?,
    ): NavigationResult {
        val normalizedClass = normalizeClassName(className)
        val openProjects = prioritizeProjects(packageName)
        if (openProjects.isEmpty()) {
            return NavigationResult(ok = false, message = "No open Android Studio project found.")
        }

        // 1. Prefer project-scope PSI matches first so app sources win over library stubs.
        for (project in openProjects) {
            val found = findInProject(
                project = project,
                className = normalizedClass,
                fileName = fileName,
                includeLibraries = false,
            )
            if (found != null) {
                return openInEditor(project, found, lineNumber)
            }
        }

        // 2. Fallback to allScope (allows jumping into third-party SDK / AndroidX decompiled sources).
        for (project in openProjects) {
            val found = findInProject(
                project = project,
                className = normalizedClass,
                fileName = fileName,
                includeLibraries = true,
            )
            if (found != null) {
                return openInEditor(project, found, lineNumber)
            }
        }

        val target = normalizedClass ?: fileName ?: "(unknown)"
        return NavigationResult(
            ok = false,
            message = "Symbol not found in open Android Studio projects: $target",
        )
    }

    private fun prioritizeProjects(packageName: String?): List<Project> {
        val open = ProjectManager.getInstance().openProjects.filter { !it.isDisposed }
        val wm = WindowManager.getInstance()
        val pkg = packageName?.trim()

        return open.sortedByDescending { project ->
            var score = 0
            if (wm.getFrame(project)?.isActive == true) score += 20
            if (!pkg.isNullOrEmpty()) {
                val base = project.basePath
                if (base != null) {
                    val appIds = ProjectContextCollector.discoverApplicationIds(File(base))
                    if (appIds.contains(pkg)) score += 100
                }
            }
            score
        }
    }

    private fun findInProject(
        project: Project,
        className: String?,
        fileName: String?,
        includeLibraries: Boolean,
    ): VirtualFile? {
        return ApplicationManager.getApplication().runReadAction<VirtualFile?> {
            val scope = if (includeLibraries) {
                GlobalSearchScope.allScope(project)
            } else {
                GlobalSearchScope.projectScope(project)
            }

            if (!className.isNullOrBlank()) {
                val facade = JavaPsiFacade.getInstance(project)
                val psiClass = facade.findClass(className, scope)
                val navFile = psiClass?.navigationElement?.containingFile?.virtualFile
                    ?: psiClass?.containingFile?.virtualFile
                if (navFile != null) {
                    return@runReadAction navFile
                }
            }

            val candidateNames = linkedSetOf<String>()
            if (!fileName.isNullOrBlank()) {
                candidateNames.add(fileName.trim())
            }
            if (!className.isNullOrBlank()) {
                val simple = className.substringAfterLast('.')
                if (simple.isNotBlank()) {
                    candidateNames.add("$simple.kt")
                    candidateNames.add("$simple.java")
                }
            }

            val pkgPathHint = className
                ?.substringBeforeLast('.', "")
                ?.takeIf { it.isNotBlank() }
                ?.replace('.', '/')

            for (name in candidateNames) {
                val files = FilenameIndex.getVirtualFilesByName(name, scope)
                if (files.isEmpty()) continue
                if (files.size == 1) return@runReadAction files.first()
                val best = files.maxByOrNull { vf ->
                    var score = 0
                    val p = vf.path.replace('\\', '/')
                    if (pkgPathHint != null && p.contains("/$pkgPathHint/")) score += 100
                    if (p.contains("/src/main/")) score += 20
                    score
                }
                if (best != null) return@runReadAction best
            }
            null
        }
    }

    private fun openInEditor(
        project: Project,
        vFile: VirtualFile,
        lineNumber: Int?,
    ): NavigationResult {
        val future = CompletableFuture<NavigationResult>()
        ApplicationManager.getApplication().invokeLater {
            try {
                val targetLine = if (lineNumber != null && lineNumber > 0) lineNumber - 1 else 0
                val descriptor = OpenFileDescriptor(project, vFile, targetLine, 0)
                descriptor.navigate(true)
                WindowManager.getInstance().getFrame(project)?.let { frame ->
                    frame.toFront()
                    frame.requestFocus()
                }
                future.complete(
                    NavigationResult(
                        ok = true,
                        projectName = project.name,
                        filePath = vFile.path,
                        lineNumber = lineNumber,
                    ),
                )
            } catch (t: Throwable) {
                future.complete(NavigationResult(ok = false, message = t.message ?: t.toString()))
            }
        }
        return future.get()
    }

    fun normalizeClassName(raw: String?): String? {
        val trimmed = raw?.trim() ?: return null
        if (trimmed.isEmpty()) return null
        val slash = trimmed.indexOf('/')
        val resolved = if (slash > 0 && slash < trimmed.length - 1) {
            val pkg = trimmed.substring(0, slash)
            val act = trimmed.substring(slash + 1)
            if (act.startsWith(".")) "$pkg$act" else act
        } else {
            trimmed
        }
        return resolved.substringBefore('$').takeIf { it.isNotBlank() }
    }
}
