package com.fscrcpy.companion.actions

import com.fscrcpy.companion.bridge.FScrcpyBridgeService
import com.fscrcpy.companion.context.ProjectContextCollector
import com.intellij.notification.NotificationType
import com.intellij.openapi.actionSystem.AnAction
import com.intellij.openapi.actionSystem.AnActionEvent
import com.intellij.openapi.ui.Messages

/**
 * Main toolbar action: launches or brings to front the independent high-FPS
 * fScrcpy mirroring window (auto-starting fScrcpy desktop if not yet running).
 */
class LaunchMirrorAction : AnAction() {
    override fun actionPerformed(e: AnActionEvent) {
        val project = e.project
        val service = FScrcpyBridgeService.getInstance()
        service.ensureStarted()

        service.sendCommandAsync(
            method = "fscrcpy.launchMirror",
            params = mapOf("bringToFront" to true),
            autoLaunchIfNeeded = true,
        ).whenComplete { res, err ->
            if (err != null) {
                FScrcpyBridgeService.notify(
                    project,
                    "fScrcpy Mirror Failed",
                    err.cause?.message ?: err.message ?: err.toString(),
                    NotificationType.ERROR,
                )
            } else {
                val serial = res.get("serial")?.asString ?: "device"
                val already = res.get("alreadyRunning")?.asBoolean == true
                FScrcpyBridgeService.notify(
                    project,
                    "fScrcpy Companion",
                    if (already) "Focused mirroring window for $serial." else "Started high-FPS mirroring for $serial.",
                )
            }
        }
    }
}

/**
 * Tools menu action: locates the newest Gradle-built APK in the current project
 * and installs it via fScrcpy's zero-subprocess streaming installer.
 */
class PushBuiltApkAction : AnAction() {
    override fun actionPerformed(e: AnActionEvent) {
        val project = e.project ?: return
        val apks = ProjectContextCollector.findLatestBuiltApks(project)
        if (apks.isEmpty()) {
            FScrcpyBridgeService.notify(
                project,
                "fScrcpy APK Push",
                "No built APK found under **/build/outputs/apk/. Run Build -> Build APK(s) first.",
                NotificationType.WARNING,
            )
            return
        }
        val latest = apks.first()
        val choice = Messages.showYesNoCancelDialog(
            project,
            "Push '${latest.name}' (${latest.length() / (1024 * 1024)} MB) via fScrcpy?\n\n" +
                "Path: ${latest.absolutePath}",
            "Push Built APK via fScrcpy",
            "Selected Device",
            "All Online Devices",
            "Cancel",
            null,
        )
        if (choice == Messages.CANCEL) return
        val installAll = (choice == Messages.NO)

        FScrcpyBridgeService.getInstance()
            .sendCommandAsync(
                method = "fscrcpy.installApk",
                params = mapOf(
                    "apkPaths" to listOf(latest.absolutePath),
                    "installAllDevices" to installAll,
                ),
            )
            .whenComplete { _, err ->
                if (err != null) {
                    FScrcpyBridgeService.notify(
                        project,
                        "fScrcpy APK Push Failed",
                        err.cause?.message ?: err.message ?: err.toString(),
                        NotificationType.ERROR,
                    )
                } else {
                    FScrcpyBridgeService.notify(
                        project,
                        "fScrcpy APK Installed",
                        "Installed ${latest.name} ${if (installAll) "to all online devices" else "to selected device"}.",
                    )
                }
            }
    }
}

/**
 * Displays live connection status & manually triggers multi-project context sync.
 */
class CompanionStatusAction : AnAction() {
    override fun actionPerformed(e: AnActionEvent) {
        val project = e.project
        val service = FScrcpyBridgeService.getInstance()
        service.ensureStarted()
        service.triggerContextSyncAsync(force = true)

        val projects = ProjectContextCollector.collectOpenProjects()
        val statusMsg = if (service.isConnected) {
            "Connected to fScrcpy ${service.connectedAppVersion ?: ""} on 127.0.0.1:${service.connectedPort}.\n" +
                "Synced ${projects.size} open project(s): ${projects.joinToString { it.name }}"
        } else {
            "Not connected yet. Start fScrcpy desktop to auto-handshake via ~/.fscrcpy/bridge.json."
        }
        FScrcpyBridgeService.notify(project, "fScrcpy Companion Status", statusMsg)
    }
}
