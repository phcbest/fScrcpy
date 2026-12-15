package com.fscrcpy.companion.listeners

import com.fscrcpy.companion.bridge.FScrcpyBridgeService
import com.fscrcpy.companion.bridge.TargetDeviceResolver
import com.fscrcpy.companion.context.ProjectContextCollector
import com.fscrcpy.companion.settings.FScrcpyCompanionSettings
import com.intellij.execution.ExecutionListener
import com.intellij.execution.process.ProcessHandler
import com.intellij.execution.runners.ExecutionEnvironment
import com.intellij.notification.NotificationAction
import com.intellij.notification.NotificationGroupManager
import com.intellij.notification.NotificationType
import com.intellij.openapi.application.ApplicationManager
import com.intellij.openapi.project.Project
import com.intellij.openapi.startup.ProjectActivity
import com.intellij.openapi.wm.WindowManager
import java.awt.event.WindowAdapter
import java.awt.event.WindowEvent

/**
 * Starts the background bridge service when any Android Studio project opens
 * and attaches a lightweight window-focus listener for zero-config multi-project sync.
 */
class FScrcpyStartupActivity : ProjectActivity {
    override suspend fun execute(project: Project) {
        val bridge = FScrcpyBridgeService.getInstance()
        bridge.ensureStarted()
        bridge.triggerContextSyncAsync(force = true)

        ApplicationManager.getApplication().invokeLater {
            if (project.isDisposed) return@invokeLater
            val frame = WindowManager.getInstance().getFrame(project) ?: return@invokeLater
            frame.addWindowFocusListener(object : WindowAdapter() {
                override fun windowGainedFocus(e: WindowEvent?) {
                    bridge.triggerContextSyncAsync(force = false)
                }
            })
        }
    }
}

/**
 * Listens to Android Studio Run / Debug / Gradle execution lifecycle:
 * 1. When Run / Debug starts an Android app, optionally auto-focuses/launches fScrcpy mirroring.
 * 2. When a Gradle assemble/build task finishes and produces a fresh APK, offers a one-click push notification.
 */
class RunAndBuildCompanionListener(private val project: Project) : ExecutionListener {

    @Volatile
    private var lastNotifiedApkStamp: String = ""

    override fun processStarted(
        executorId: String,
        env: ExecutionEnvironment,
        handler: ProcessHandler,
    ) {
        val bridge = FScrcpyBridgeService.getInstance()
        bridge.triggerContextSyncAsync(force = false)

        val settings = FScrcpyCompanionSettings.getInstance().state
        if (!settings.autoFocusMirrorOnRun || !bridge.isConnected) return

        val runName = env.runProfile.name.lowercase()
        val profileClass = env.runProfile.javaClass.name.lowercase()
        val isAndroidRun = (executorId.equals("Run", ignoreCase = true) ||
            executorId.equals("Debug", ignoreCase = true)) &&
            !runName.contains("test") &&
            !runName.contains("gradle") &&
            !runName.contains("windows") &&
            !runName.contains("macos") &&
            !runName.contains("linux") &&
            !runName.contains("desktop") &&
            (profileClass.contains("android") || profileClass.contains("flutter"))

        if (isAndroidRun) {
            val params = linkedMapOf<String, Any?>("bringToFront" to true)
            TargetDeviceResolver.resolvePreferredSerial(project)?.let { params["serial"] = it }
            bridge.sendCommandAsync(
                method = "fscrcpy.launchMirror",
                params = params,
                autoLaunchIfNeeded = false,
            )
        }
    }

    override fun processTerminated(
        executorId: String,
        env: ExecutionEnvironment,
        handler: ProcessHandler,
        exitCode: Int,
    ) {
        if (exitCode != 0) return
        val settings = FScrcpyCompanionSettings.getInstance().state
        val bridge = FScrcpyBridgeService.getInstance()
        if (!settings.notifyBuiltApkPush || !bridge.isConnected) return

        val runName = env.runProfile.name.lowercase()
        if (!runName.contains("assemble") && !runName.contains("build")) return

        val latestApk = ProjectContextCollector.findLatestBuiltApks(project, maxCount = 1).firstOrNull()
            ?: return
        val ageMs = System.currentTimeMillis() - latestApk.lastModified()
        if (ageMs > 30_000L) return

        val stamp = "${latestApk.absolutePath}|${latestApk.lastModified()}"
        if (stamp == lastNotifiedApkStamp) return
        lastNotifiedApkStamp = stamp

        ApplicationManager.getApplication().invokeLater {
            if (project.isDisposed) return@invokeLater
            val notification = NotificationGroupManager.getInstance()
                .getNotificationGroup("fScrcpy Companion")
                .createNotification(
                    "Gradle APK Ready",
                    "${latestApk.name} built. Push directly via fScrcpy?",
                    NotificationType.INFORMATION,
                )
            notification.addAction(
                NotificationAction.createSimple("Install to Selected Device") {
                    notification.expire()
                    bridge.sendCommandAsync(
                        "fscrcpy.installApk",
                        mapOf("apkPaths" to listOf(latestApk.absolutePath), "installAllDevices" to false),
                    )
                },
            )
            notification.addAction(
                NotificationAction.createSimple("Install to All Devices") {
                    notification.expire()
                    bridge.sendCommandAsync(
                        "fscrcpy.installApk",
                        mapOf("apkPaths" to listOf(latestApk.absolutePath), "installAllDevices" to true),
                    )
                },
            )
            notification.notify(project)
        }
    }
}
