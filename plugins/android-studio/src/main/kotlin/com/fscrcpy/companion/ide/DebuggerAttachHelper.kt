package com.fscrcpy.companion.ide

import com.fscrcpy.companion.context.ProjectContextCollector
import com.intellij.openapi.actionSystem.ActionManager
import com.intellij.openapi.actionSystem.ActionPlaces
import com.intellij.openapi.actionSystem.AnActionEvent
import com.intellij.openapi.actionSystem.CommonDataKeys
import com.intellij.openapi.actionSystem.impl.SimpleDataContext
import com.intellij.openapi.application.ApplicationManager
import com.intellij.openapi.project.Project
import com.intellij.openapi.project.ProjectManager
import com.intellij.openapi.wm.WindowManager
import java.io.File
import java.util.concurrent.CompletableFuture

/**
 * Attaches Android Studio's Java/Kotlin debugger to a live Android process on [serial].
 *
 * Strategy:
 * 1. Match the open Android Studio project owning [packageName] (or focused project).
 * 2. Attempt direct silent attach via Android plugin's `AndroidDebugBridge` + `AndroidDebugger`
 *    reflection (version-safe across Android Studio 2024.x - 2026.2+).
 * 3. If the internal API signature differs or the process is non-debuggable, bring the
 *    matching Android Studio window to front and open its native "Attach Debugger to Android Process"
 *    dialog so the developer is one Enter key away.
 */
object DebuggerAttachHelper {

    data class AttachResult(
        val ok: Boolean,
        val message: String,
        val projectName: String? = null,
    )

    fun attachToProcess(serial: String, packageName: String): AttachResult {
        val project = selectProject(packageName)
            ?: return AttachResult(ok = false, message = "No open Android Studio project found.")

        // Attempt silent reflective attach via AndroidDebugBridge + AndroidJavaDebugger
        val silentAttempt = trySilentAndroidAttach(project, serial, packageName)
        if (silentAttempt != null) {
            return silentAttempt
        }

        // Graceful fallback: focus project window & open Android Studio's native Attach Debugger action
        val future = CompletableFuture<AttachResult>()
        ApplicationManager.getApplication().invokeLater {
            try {
                WindowManager.getInstance().getFrame(project)?.let { frame ->
                    frame.toFront()
                    frame.requestFocus()
                }
                val actionManager = ActionManager.getInstance()
                val attachAction = actionManager.getAction("AndroidConnectDebuggerAction")
                    ?: actionManager.getAction("XDebugger.AttachToProcess")
                if (attachAction != null) {
                    val dataContext = SimpleDataContext.builder()
                        .add(CommonDataKeys.PROJECT, project)
                        .build()
                    @Suppress("DEPRECATION")
                    val event = AnActionEvent.createFromAnAction(
                        attachAction,
                        null,
                        ActionPlaces.UNKNOWN,
                        dataContext,
                    )
                    attachAction.actionPerformed(event)
                    future.complete(
                        AttachResult(
                            ok = true,
                            projectName = project.name,
                            message = "Opened Android Studio Attach Debugger dialog for $packageName (${project.name})",
                        ),
                    )
                } else {
                    future.complete(
                        AttachResult(
                            ok = false,
                            projectName = project.name,
                            message = "Android Studio debugger action unavailable in this IDE edition.",
                        ),
                    )
                }
            } catch (t: Throwable) {
                future.complete(
                    AttachResult(
                        ok = false,
                        projectName = project.name,
                        message = t.message ?: t.toString(),
                    ),
                )
            }
        }
        return future.get()
    }

    private fun trySilentAndroidAttach(
        project: Project,
        serial: String,
        packageName: String,
    ): AttachResult? {
        return try {
            val bridgeCls = Class.forName("com.android.ddmlib.AndroidDebugBridge")
            val bridge = bridgeCls.getMethod("getBridge").invoke(null) ?: return null
            val devices = bridgeCls.getMethod("getDevices").invoke(bridge) as? Array<*> ?: return null
            val targetDevice = devices.firstOrNull { dev ->
                dev != null && dev.javaClass.getMethod("getSerialNumber").invoke(dev) == serial
            } ?: return null

            val clients = targetDevice.javaClass.getMethod("getClients").invoke(targetDevice) as? Array<*>
                ?: return null
            val targetClient = clients.firstOrNull { c ->
                if (c == null) return@firstOrNull false
                val data = c.javaClass.getMethod("getClientData").invoke(c) ?: return@firstOrNull false
                val clientPkg = data.javaClass.methods.firstOrNull { it.name == "getPackageName" }
                    ?.invoke(data) as? String
                val clientDesc = data.javaClass.methods.firstOrNull { it.name == "getClientDescription" }
                    ?.invoke(data) as? String
                clientPkg == packageName || clientDesc == packageName
            } ?: return null

            val debuggerCls = Class.forName("com.android.tools.idea.execution.common.debug.impl.java.AndroidJavaDebugger")
            val debugger = debuggerCls.getDeclaredConstructor().newInstance()
            val attachMethod = debuggerCls.methods.firstOrNull { m ->
                m.name == "attachToClient" && m.parameterCount >= 2
            } ?: return null

            val future = CompletableFuture<AttachResult?>()
            ApplicationManager.getApplication().invokeLater {
                try {
                    when (attachMethod.parameterCount) {
                        2 -> attachMethod.invoke(debugger, project, targetClient)
                        3 -> attachMethod.invoke(debugger, project, targetClient, null)
                        else -> {
                            future.complete(null)
                            return@invokeLater
                        }
                    }
                    WindowManager.getInstance().getFrame(project)?.toFront()
                    future.complete(
                        AttachResult(
                            ok = true,
                            projectName = project.name,
                            message = "Attached Android Studio Java/Kotlin debugger to $packageName",
                        ),
                    )
                } catch (_: Throwable) {
                    future.complete(null)
                }
            }
            future.get()
        } catch (_: Throwable) {
            null
        }
    }

    private fun selectProject(packageName: String): Project? {
        val open = ProjectManager.getInstance().openProjects.filter { !it.isDisposed }
        if (open.isEmpty()) return null
        val matched = open.firstOrNull { proj ->
            val base = proj.basePath ?: return@firstOrNull false
            ProjectContextCollector.discoverApplicationIds(File(base)).contains(packageName)
        }
        if (matched != null) return matched
        val wm = WindowManager.getInstance()
        return open.firstOrNull { wm.getFrame(it)?.isActive == true } ?: open.first()
    }
}
