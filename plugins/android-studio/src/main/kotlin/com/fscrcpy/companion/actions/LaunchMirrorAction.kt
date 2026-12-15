package com.fscrcpy.companion.actions

import com.fscrcpy.companion.bridge.FScrcpyBridgeService
import com.fscrcpy.companion.bridge.RemoteDeviceSummary
import com.fscrcpy.companion.bridge.TargetDeviceResolver
import com.fscrcpy.companion.context.ProjectContextCollector
import com.fscrcpy.companion.settings.FScrcpyCompanionSettings
import com.intellij.notification.NotificationType
import com.intellij.openapi.actionSystem.ActionUpdateThread
import com.intellij.openapi.actionSystem.AnAction
import com.intellij.openapi.actionSystem.AnActionEvent
import com.intellij.openapi.project.Project
import com.intellij.openapi.ui.Messages

/**
 * Main toolbar action:
 * - Auto-launches fScrcpy desktop if closed.
 * - Resolves target device via pinned default -> Android Studio selected device ->
 *   single online device -> interactive multi-device chooser popup.
 * - If the target device is already mirroring, brings its window to front;
 *   otherwise launches a fresh high-FPS mirroring session.
 */
class LaunchMirrorAction : AnAction() {

    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

    override fun actionPerformed(e: AnActionEvent) {
        val project = e.project
        val service = FScrcpyBridgeService.getInstance()
        service.ensureStarted()

        // Never interrupt with a chooser popup on toolbar click:
        // uses the device anchored in the left-side toolbar dropdown (or Auto fallback).
        TargetDeviceResolver.resolveDirectDevice(
            project = project,
            service = service,
            autoLaunchIfNeeded = true,
        ) { target ->
            launchOrFocusDevice(project, service, target)
        }
    }

    companion object {
        fun launchOrFocusDevice(
            project: Project?,
            service: FScrcpyBridgeService,
            device: RemoteDeviceSummary,
        ) {
            service.sendCommandAsync(
                method = "fscrcpy.launchMirror",
                params = mapOf(
                    "serial" to device.serial,
                    "bringToFront" to true,
                ),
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
                    val label = res.get("displayName")?.asString
                        ?: res.get("serial")?.asString
                        ?: device.displayName
                    val already = res.get("alreadyRunning")?.asBoolean == true
                    FScrcpyBridgeService.notify(
                        project,
                        "fScrcpy Companion",
                        if (already) {
                            "Brought mirroring window for $label to front."
                        } else {
                            "Started high-FPS mirroring for $label."
                        },
                    )
                }
            }
        }
    }
}

/**
 * Lets the user explicitly pick any connected device to mirror/focus (even when
 * a default device is pinned) or change the pinned default device.
 */
class SelectDefaultDeviceAction : AnAction() {
    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

    override fun actionPerformed(e: AnActionEvent) {
        val service = FScrcpyBridgeService.getInstance()
        service.ensureStarted()
        TargetDeviceResolver.showDefaultDevicePicker(e.project, e.dataContext, service)
    }
}

/**
 * Always opens the multi-device picker so the user can mirror/focus any device
 * on demand regardless of the pinned default.
 */
class SwitchAndMirrorDeviceAction : AnAction() {
    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

    override fun actionPerformed(e: AnActionEvent) {
        val project = e.project
        val service = FScrcpyBridgeService.getInstance()
        service.ensureStarted()
        TargetDeviceResolver.resolveOrChooseDevice(
            project = project,
            dataContext = e.dataContext,
            service = service,
            autoLaunchIfNeeded = true,
            forcePrompt = true,
        ) { target ->
            LaunchMirrorAction.launchOrFocusDevice(project, service, target)
        }
    }
}

/**
 * Tools menu action: locates the newest Gradle-built APK in the current project
 * and installs it via fScrcpy's zero-subprocess streaming installer.
 */
class PushBuiltApkAction : AnAction() {
    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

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
        val preferredSerial = TargetDeviceResolver.resolvePreferredSerial(project)
        val singleLabel = if (preferredSerial != null) "Target Device ($preferredSerial)" else "Selected Device"
        val choice = Messages.showYesNoCancelDialog(
            project,
            "Push '${latest.name}' (${latest.length() / (1024 * 1024)} MB) via fScrcpy?\n\n" +
                "Path: ${latest.absolutePath}",
            "Push Built APK via fScrcpy",
            singleLabel,
            "All Online Devices",
            "Cancel",
            null,
        )
        if (choice == Messages.CANCEL) return
        val installAll = (choice == Messages.NO)

        val params = linkedMapOf<String, Any?>(
            "apkPaths" to listOf(latest.absolutePath),
            "installAllDevices" to installAll,
        )
        if (!installAll && preferredSerial != null) {
            params["serial"] = preferredSerial
        }

        FScrcpyBridgeService.getInstance()
            .sendCommandAsync(method = "fscrcpy.installApk", params = params)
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
                        "Installed ${latest.name} ${if (installAll) "to all online devices" else "to target device"}.",
                    )
                }
            }
    }
}

/**
 * Displays live connection status, default device config, & manually triggers sync.
 */
class CompanionStatusAction : AnAction() {
    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

    override fun actionPerformed(e: AnActionEvent) {
        val project = e.project
        val service = FScrcpyBridgeService.getInstance()
        service.ensureStarted()
        service.triggerContextSyncAsync(force = true)

        val settings = FScrcpyCompanionSettings.getInstance().state
        val defaultSummary = if (settings.defaultDeviceSerial.isNotBlank()) {
            val name = settings.defaultDeviceName.takeIf { it.isNotBlank() }?.let { "$it " } ?: ""
            "Pinned default: $name(${settings.defaultDeviceSerial})"
        } else {
            val studioSerial = ProjectContextCollector.detectSelectedDeviceSerial(project)
            "Default mode: Auto${studioSerial?.let { " (AS selected: $it)" } ?: ""}"
        }

        val projects = ProjectContextCollector.collectOpenProjects()
        val statusMsg = if (service.isConnected) {
            "Connected to fScrcpy ${service.connectedAppVersion ?: ""} on 127.0.0.1:${service.connectedPort}.\n" +
                "$defaultSummary\n" +
                "Synced ${projects.size} open project(s): ${projects.joinToString { it.name }}"
        } else {
            "Not connected yet. $defaultSummary\nStart fScrcpy desktop to auto-handshake via ~/.fscrcpy/bridge.json."
        }
        FScrcpyBridgeService.notify(project, "fScrcpy Companion Status", statusMsg)
    }
}
