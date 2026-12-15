package com.fscrcpy.companion.bridge

import com.fscrcpy.companion.context.ProjectContextCollector
import com.fscrcpy.companion.settings.FScrcpyCompanionSettings
import com.intellij.notification.NotificationType
import com.intellij.openapi.actionSystem.DataContext
import com.intellij.openapi.application.ApplicationManager
import com.intellij.openapi.project.Project
import com.intellij.openapi.ui.popup.JBPopupFactory

/**
 * Unified target-device resolution across all Android Studio -> fScrcpy actions:
 * 1. Pinned default device in [FScrcpyCompanionSettings] (when online)
 * 2. Currently selected Android Studio toolbar device (when `followStudioSelectedDevice` is enabled and online)
 * 3. Single online device (zero-prompt)
 * 4. Multi-device native chooser popup with inline "Set Default Device..." option
 */
object TargetDeviceResolver {

    private const val CONFIGURE_DEFAULT_ITEM = "⚙  Set / Change Default Device..."
    private const val AUTO_DEFAULT_ITEM = "Auto (Follow Android Studio Selected Device / Ask if Multiple)"

    /**
     * Deterministic direct-selection rule used both by the toolbar left-side
     * dropdown display and by 1-click `Mirror in fScrcpy` (no popup interruption):
     * 1. Anchored / pinned default device (if online)
     * 2. Android Studio selected device (if `followStudioSelectedDevice` & online)
     * 3. fScrcpy currently selected online device
     * 4. First online device
     */
    fun pickDirectDevice(
        project: Project?,
        onlineDevices: List<RemoteDeviceSummary>,
    ): RemoteDeviceSummary? {
        if (onlineDevices.isEmpty()) return null
        val settings = FScrcpyCompanionSettings.getInstance().state
        val pinnedSerial = settings.defaultDeviceSerial.trim()
        if (pinnedSerial.isNotEmpty()) {
            onlineDevices.firstOrNull { it.serial == pinnedSerial }?.let { return it }
        }
        if (settings.followStudioSelectedDevice) {
            val studioSerial = ProjectContextCollector.detectSelectedDeviceSerial(project)
            if (!studioSerial.isNullOrBlank()) {
                onlineDevices.firstOrNull { it.serial == studioSerial }?.let { return it }
            }
        }
        onlineDevices.firstOrNull { it.selected }?.let { return it }
        return onlineDevices.first()
    }

    /**
     * Resolves an online device immediately without popping up a chooser dialog.
     * Used by the toolbar `Mirror in fScrcpy` button so clicking it always
     * focuses or starts the anchored device directly.
     */
    fun resolveDirectDevice(
        project: Project?,
        service: FScrcpyBridgeService,
        autoLaunchIfNeeded: Boolean = true,
        onResolved: (RemoteDeviceSummary) -> Unit,
    ) {
        service.fetchDevicesAsync(autoLaunchIfNeeded = autoLaunchIfNeeded).whenComplete { devices, err ->
            if (err != null) {
                FScrcpyBridgeService.notify(
                    project,
                    "fScrcpy Mirror Failed",
                    err.cause?.message ?: err.message ?: err.toString(),
                    NotificationType.ERROR,
                )
                return@whenComplete
            }
            val online = devices.filter { it.ready }
            val picked = pickDirectDevice(project, online)
            if (picked == null) {
                FScrcpyBridgeService.notify(
                    project,
                    "fScrcpy Companion",
                    "No online Android device connected in fScrcpy. Connect a device via USB or Wi-Fi.",
                    NotificationType.WARNING,
                )
                return@whenComplete
            }
            onResolved(picked)
        }
    }

    /**
     * Best-effort synchronous preference for actions that directly dispatch an RPC
     * (Gutter Activity/DeepLink launch, Run auto-focus, single-device APK push).
     */
    fun resolvePreferredSerial(project: Project?): String? {
        val state = FScrcpyCompanionSettings.getInstance().state
        val pinned = state.defaultDeviceSerial.trim()
        if (pinned.isNotEmpty()) return pinned
        if (state.followStudioSelectedDevice) {
            val studioSerial = ProjectContextCollector.detectSelectedDeviceSerial(project)
            if (!studioSerial.isNullOrBlank()) return studioSerial
        }
        return null
    }

    /**
     * Resolves an online device automatically using the default / AS-selected priority
     * rules, or prompts with a crisp native chooser when multiple devices are connected
     * with no active match (or when [forcePrompt] is true).
     */
    fun resolveOrChooseDevice(
        project: Project?,
        dataContext: DataContext,
        service: FScrcpyBridgeService,
        autoLaunchIfNeeded: Boolean = true,
        forcePrompt: Boolean = false,
        onChosen: (RemoteDeviceSummary) -> Unit,
    ) {
        service.fetchDevicesAsync(autoLaunchIfNeeded = autoLaunchIfNeeded).whenComplete { devices, err ->
            if (err != null) {
                FScrcpyBridgeService.notify(
                    project,
                    "fScrcpy Mirror Failed",
                    err.cause?.message ?: err.message ?: err.toString(),
                    NotificationType.ERROR,
                )
                return@whenComplete
            }

            val online = devices.filter { it.ready }
            if (online.isEmpty()) {
                FScrcpyBridgeService.notify(
                    project,
                    "fScrcpy Companion",
                    "No online Android device connected in fScrcpy. Connect a device via USB or Wi-Fi.",
                    NotificationType.WARNING,
                )
                return@whenComplete
            }

            val settings = FScrcpyCompanionSettings.getInstance().state
            val pinnedSerial = settings.defaultDeviceSerial.trim()
            val studioSerial = if (settings.followStudioSelectedDevice) {
                ProjectContextCollector.detectSelectedDeviceSerial(project)
            } else {
                null
            }

            if (!forcePrompt) {
                if (pinnedSerial.isNotEmpty()) {
                    val pinnedMatch = online.firstOrNull { it.serial == pinnedSerial }
                    if (pinnedMatch != null) {
                        onChosen(pinnedMatch)
                        return@whenComplete
                    }
                }
                if (!studioSerial.isNullOrBlank()) {
                    val studioMatch = online.firstOrNull { it.serial == studioSerial }
                    if (studioMatch != null) {
                        onChosen(studioMatch)
                        return@whenComplete
                    }
                }
                if (online.size == 1) {
                    onChosen(online.first())
                    return@whenComplete
                }
            }

            val ordered = online.sortedWith(
                compareByDescending<RemoteDeviceSummary> { it.serial == pinnedSerial }
                    .thenByDescending { it.serial == studioSerial }
                    .thenByDescending { it.mirroring }
                    .thenByDescending { it.selected }
                    .thenBy { it.displayName.lowercase() },
            )

            ApplicationManager.getApplication().invokeLater {
                if (project != null && project.isDisposed) return@invokeLater
                val labelToDevice = linkedMapOf<String, RemoteDeviceSummary>()
                val items = mutableListOf<String>()
                for (d in ordered) {
                    val tags = mutableListOf<String>()
                    if (d.serial == pinnedSerial) tags.add("Default")
                    if (d.serial == studioSerial) tags.add("AS Selected")
                    tags.add(if (d.mirroring) "Mirroring · Focus" else "Start Mirror")
                    val meta = listOfNotNull(
                        d.transport.takeIf { it.isNotBlank() },
                        d.androidVersion?.let { "Android $it" },
                        d.serial,
                    ).joinToString(" · ")
                    val label = "${d.displayName}  [${tags.joinToString(" | ")}]  ($meta)"
                    labelToDevice[label] = d
                    items.add(label)
                }
                items.add(CONFIGURE_DEFAULT_ITEM)

                val popup = JBPopupFactory.getInstance()
                    .createPopupChooserBuilder(items)
                    .setTitle("fScrcpy — Select Target Device")
                    .setItemChosenCallback { chosenLabel ->
                        if (chosenLabel == CONFIGURE_DEFAULT_ITEM) {
                            showDefaultDevicePicker(project, dataContext, service)
                            return@setItemChosenCallback
                        }
                        val target = labelToDevice[chosenLabel] ?: return@setItemChosenCallback
                        onChosen(target)
                    }
                    .createPopup()

                if (project != null) {
                    popup.showCenteredInCurrentWindow(project)
                } else {
                    popup.showInBestPositionFor(dataContext)
                }
            }
        }
    }

    /**
     * Opens a popup to pin a specific device as the plugin's default target, or
     * switch back to automatic mode (follow Android Studio selected device).
     */
    fun showDefaultDevicePicker(
        project: Project?,
        dataContext: DataContext,
        service: FScrcpyBridgeService,
    ) {
        service.fetchDevicesAsync(autoLaunchIfNeeded = true).whenComplete { devices, err ->
            if (err != null) {
                FScrcpyBridgeService.notify(
                    project,
                    "fScrcpy Default Device",
                    err.cause?.message ?: err.message ?: err.toString(),
                    NotificationType.ERROR,
                )
                return@whenComplete
            }

            val online = devices.filter { it.ready }
            val settings = FScrcpyCompanionSettings.getInstance().state
            val currentPinned = settings.defaultDeviceSerial.trim()
            val studioSerial = ProjectContextCollector.detectSelectedDeviceSerial(project)

            ApplicationManager.getApplication().invokeLater {
                if (project != null && project.isDisposed) return@invokeLater
                val autoLabel = if (currentPinned.isEmpty()) {
                    "✓  $AUTO_DEFAULT_ITEM"
                } else {
                    AUTO_DEFAULT_ITEM
                }
                val items = mutableListOf(autoLabel)
                val labelToDevice = linkedMapOf<String, RemoteDeviceSummary>()

                for (d in online) {
                    val prefix = if (d.serial == currentPinned) "✓  " else ""
                    val tags = mutableListOf<String>()
                    if (d.serial == currentPinned) tags.add("Default")
                    if (d.serial == studioSerial) tags.add("AS Selected")
                    val suffix = if (tags.isNotEmpty()) "  [${tags.joinToString(" | ")}]" else ""
                    val label = "$prefix${d.displayName}$suffix  (${d.serial})"
                    labelToDevice[label] = d
                    items.add(label)
                }

                val popup = JBPopupFactory.getInstance()
                    .createPopupChooserBuilder(items)
                    .setTitle("fScrcpy — Select Default Device")
                    .setItemChosenCallback { chosen ->
                        if (chosen == autoLabel) {
                            settings.defaultDeviceSerial = ""
                            settings.defaultDeviceName = ""
                            service.notifyToolbarActionsChanged()
                            FScrcpyBridgeService.notify(
                                project,
                                "fScrcpy Default Device",
                                "Switched to Auto mode (follows Android Studio selected device).",
                            )
                        } else {
                            val dev = labelToDevice[chosen] ?: return@setItemChosenCallback
                            settings.defaultDeviceSerial = dev.serial
                            settings.defaultDeviceName = dev.displayName
                            service.notifyToolbarActionsChanged()
                            FScrcpyBridgeService.notify(
                                project,
                                "fScrcpy Default Device",
                                "Pinned default device: ${dev.displayName} (${dev.serial}).",
                            )
                        }
                    }
                    .createPopup()

                if (project != null) {
                    popup.showCenteredInCurrentWindow(project)
                } else {
                    popup.showInBestPositionFor(dataContext)
                }
            }
        }
    }
}
