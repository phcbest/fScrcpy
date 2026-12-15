package com.fscrcpy.companion.actions

import com.fscrcpy.companion.bridge.FScrcpyBridgeService
import com.fscrcpy.companion.bridge.RemoteDeviceSummary
import com.fscrcpy.companion.bridge.TargetDeviceResolver
import com.fscrcpy.companion.context.ProjectContextCollector
import com.fscrcpy.companion.settings.FScrcpyCompanionSettings
import com.intellij.openapi.actionSystem.ActionUpdateThread
import com.intellij.openapi.actionSystem.AnAction
import com.intellij.openapi.actionSystem.AnActionEvent
import com.intellij.openapi.actionSystem.DataContext
import com.intellij.openapi.actionSystem.DefaultActionGroup
import com.intellij.openapi.actionSystem.ex.ComboBoxAction
import javax.swing.JComponent

/**
 * Compact toolbar device selector placed directly to the LEFT of the
 * `Mirror in fScrcpy` button:
 * - Automatically hidden when 0 or 1 online device is connected (zero clutter).
 * - Appears automatically whenever 2+ online devices are detected in fScrcpy,
 *   showing the currently anchored target device and letting the user switch
 *   devices inline without interrupting mirroring with a modal chooser popup.
 */
class TargetDeviceDropdownAction : ComboBoxAction() {

    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

    override fun update(e: AnActionEvent) {
        val service = FScrcpyBridgeService.getInstance()
        val online = service.cachedOnlineDevices
        if (!service.isConnected || online.size < 2) {
            e.presentation.isEnabledAndVisible = false
            return
        }

        e.presentation.isEnabledAndVisible = true
        val settings = FScrcpyCompanionSettings.getInstance().state
        val active = TargetDeviceResolver.pickDirectDevice(e.project, online)
        val isAuto = settings.defaultDeviceSerial.isBlank()

        val shortName = compactLabel(active?.displayName ?: "Select Device")
        e.presentation.text = shortName
        e.presentation.description = if (active != null) {
            val mode = if (isAuto) "Auto" else "Anchored"
            val mirrorTag = if (active.mirroring) " · Mirroring" else ""
            "fScrcpy Target ($mode): ${active.displayName} (${active.serial})$mirrorTag — click to switch device"
        } else {
            "Select anchored fScrcpy target device"
        }
    }

    override fun createPopupActionGroup(button: JComponent, dataContext: DataContext): DefaultActionGroup {
        val group = DefaultActionGroup()
        val service = FScrcpyBridgeService.getInstance()
        val online = service.cachedOnlineDevices
        val settings = FScrcpyCompanionSettings.getInstance().state
        val pinnedSerial = settings.defaultDeviceSerial.trim()
        val project = com.intellij.openapi.actionSystem.CommonDataKeys.PROJECT.getData(dataContext)
        val studioSerial = ProjectContextCollector.detectSelectedDeviceSerial(project)

        val ordered = online.sortedWith(
            compareByDescending<RemoteDeviceSummary> { it.serial == pinnedSerial }
                .thenByDescending { it.serial == studioSerial }
                .thenByDescending { it.mirroring }
                .thenByDescending { it.selected }
                .thenBy { it.displayName.lowercase() },
        )

        for (device in ordered) {
            val isPinned = device.serial == pinnedSerial
            val tags = mutableListOf<String>()
            if (device.mirroring) tags.add("Mirroring")
            if (device.serial == studioSerial) tags.add("AS")
            if (device.transport.isNotBlank()) tags.add(device.transport)
            val prefix = if (isPinned) "✓ " else "   "
            val suffix = if (tags.isNotEmpty()) "  [${tags.joinToString(" · ")}]" else ""
            val label = "$prefix${device.displayName}$suffix"

            group.add(
                object : AnAction(label, "${device.displayName} (${device.serial})", null) {
                    override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

                    override fun actionPerformed(e: AnActionEvent) {
                        val st = FScrcpyCompanionSettings.getInstance().state
                        st.defaultDeviceSerial = device.serial
                        st.defaultDeviceName = device.displayName
                        service.notifyToolbarActionsChanged()
                    }
                },
            )
        }

        group.addSeparator()
        val autoPrefix = if (pinnedSerial.isEmpty()) "✓ " else "   "
        group.add(
            object : AnAction(
                "${autoPrefix}Auto (Follow Android Studio)",
                "Automatically follow Android Studio's selected target device",
                null,
            ) {
                override fun getActionUpdateThread(): ActionUpdateThread = ActionUpdateThread.BGT

                override fun actionPerformed(e: AnActionEvent) {
                    val st = FScrcpyCompanionSettings.getInstance().state
                    st.defaultDeviceSerial = ""
                    st.defaultDeviceName = ""
                    service.notifyToolbarActionsChanged()
                }
            },
        )
        return group
    }

    private fun compactLabel(name: String): String {
        val trimmed = name.trim()
        return if (trimmed.length <= 16) trimmed else "${trimmed.take(15)}…"
    }
}
