package com.fscrcpy.companion.settings

import com.intellij.openapi.application.ApplicationManager
import com.intellij.openapi.components.PersistentStateComponent
import com.intellij.openapi.components.State
import com.intellij.openapi.components.Storage
import com.intellij.openapi.options.Configurable
import java.awt.GridBagConstraints
import java.awt.GridBagLayout
import java.awt.Insets
import javax.swing.JCheckBox
import javax.swing.JComponent
import javax.swing.JLabel
import javax.swing.JPanel
import javax.swing.JTextField

@State(
    name = "FScrcpyCompanionSettings",
    storages = [Storage("fscrcpy_companion.xml")],
)
class FScrcpyCompanionSettings : PersistentStateComponent<FScrcpyCompanionSettings.State> {

    data class State(
        var fscrcpyExecutablePath: String = "",
        var defaultDeviceSerial: String = "",
        var defaultDeviceName: String = "",
        var followStudioSelectedDevice: Boolean = true,
        var autoFocusMirrorOnRun: Boolean = true,
        var notifyBuiltApkPush: Boolean = true,
        var autoLaunchFScrcpyIfClosed: Boolean = true,
    )

    private var myState = State()

    override fun getState(): State = myState

    override fun loadState(state: State) {
        myState = state
    }

    companion object {
        fun getInstance(): FScrcpyCompanionSettings {
            return ApplicationManager.getApplication().getService(FScrcpyCompanionSettings::class.java)
        }
    }
}

class FScrcpyCompanionConfigurable : Configurable {
    private var exeField: JTextField? = null
    private var defaultDeviceField: JTextField? = null
    private var followStudioDeviceCheck: JCheckBox? = null
    private var autoFocusCheck: JCheckBox? = null
    private var notifyApkCheck: JCheckBox? = null
    private var autoLaunchCheck: JCheckBox? = null

    override fun getDisplayName(): String = "fScrcpy Companion"

    override fun createComponent(): JComponent {
        val panel = JPanel(GridBagLayout())
        val gbc = GridBagConstraints().apply {
            anchor = GridBagConstraints.WEST
            fill = GridBagConstraints.HORIZONTAL
            insets = Insets(4, 4, 4, 4)
            weightx = 1.0
            gridx = 0
            gridy = 0
        }

        panel.add(
            JLabel("fScrcpy Executable Path (optional; auto-discovered from ~/.fscrcpy/launcher.json):"),
            gbc,
        )
        gbc.gridy++
        exeField = JTextField(40)
        panel.add(exeField!!, gbc)

        gbc.gridy++
        panel.add(
            JLabel("Pinned Default Device Serial (optional; leave blank for Auto / Tools -> fScrcpy Companion -> Select Default Device):"),
            gbc,
        )
        gbc.gridy++
        defaultDeviceField = JTextField(40)
        panel.add(defaultDeviceField!!, gbc)

        gbc.gridy++
        followStudioDeviceCheck = JCheckBox("Follow Android Studio toolbar selected target device automatically when no default device is pinned")
        panel.add(followStudioDeviceCheck!!, gbc)

        gbc.gridy++
        autoFocusCheck = JCheckBox("Auto-launch / focus fScrcpy mirroring when Running or Debugging in Android Studio")
        panel.add(autoFocusCheck!!, gbc)

        gbc.gridy++
        notifyApkCheck = JCheckBox("Show quick push-APK notification after Gradle builds complete")
        panel.add(notifyApkCheck!!, gbc)

        gbc.gridy++
        autoLaunchCheck = JCheckBox("Auto-start fScrcpy desktop when clicking toolbar button while closed")
        panel.add(autoLaunchCheck!!, gbc)

        gbc.gridy++
        gbc.weighty = 1.0
        panel.add(JPanel(), gbc)

        reset()
        return panel
    }

    override fun isModified(): Boolean {
        val s = FScrcpyCompanionSettings.getInstance().state
        return (exeField?.text?.trim() ?: "") != s.fscrcpyExecutablePath ||
            (defaultDeviceField?.text?.trim() ?: "") != s.defaultDeviceSerial ||
            (followStudioDeviceCheck?.isSelected ?: true) != s.followStudioSelectedDevice ||
            (autoFocusCheck?.isSelected ?: true) != s.autoFocusMirrorOnRun ||
            (notifyApkCheck?.isSelected ?: true) != s.notifyBuiltApkPush ||
            (autoLaunchCheck?.isSelected ?: true) != s.autoLaunchFScrcpyIfClosed
    }

    override fun apply() {
        val s = FScrcpyCompanionSettings.getInstance().state
        s.fscrcpyExecutablePath = exeField?.text?.trim() ?: ""
        val nextSerial = defaultDeviceField?.text?.trim() ?: ""
        if (nextSerial != s.defaultDeviceSerial) {
            s.defaultDeviceSerial = nextSerial
            if (nextSerial.isEmpty()) {
                s.defaultDeviceName = ""
            }
        }
        s.followStudioSelectedDevice = followStudioDeviceCheck?.isSelected ?: true
        s.autoFocusMirrorOnRun = autoFocusCheck?.isSelected ?: true
        s.notifyBuiltApkPush = notifyApkCheck?.isSelected ?: true
        s.autoLaunchFScrcpyIfClosed = autoLaunchCheck?.isSelected ?: true
    }

    override fun reset() {
        val s = FScrcpyCompanionSettings.getInstance().state
        exeField?.text = s.fscrcpyExecutablePath
        defaultDeviceField?.text = s.defaultDeviceSerial
        followStudioDeviceCheck?.isSelected = s.followStudioSelectedDevice
        autoFocusCheck?.isSelected = s.autoFocusMirrorOnRun
        notifyApkCheck?.isSelected = s.notifyBuiltApkPush
        autoLaunchCheck?.isSelected = s.autoLaunchFScrcpyIfClosed
    }

    override fun disposeUIResources() {
        exeField = null
        defaultDeviceField = null
        followStudioDeviceCheck = null
        autoFocusCheck = null
        notifyApkCheck = null
        autoLaunchCheck = null
    }
}
