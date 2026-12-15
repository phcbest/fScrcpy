package com.fscrcpy.companion.context

import com.fscrcpy.companion.bridge.BridgeProtocol
import com.fscrcpy.companion.bridge.IdeProjectPayload
import com.intellij.openapi.project.Project
import com.intellij.openapi.project.ProjectManager
import com.intellij.openapi.wm.WindowManager
import java.io.File

/**
 * Collects live multi-project metadata from all open Android Studio windows:
 * - Focused window detection
 * - applicationId / namespace extraction (build.gradle(.kts) + AndroidManifest.xml)
 * - Git branch & short commit hash
 * - Active Android SDK `adb` path for automatic conflict-free alignment
 */
object ProjectContextCollector {

    private val APP_ID_REGEX = Regex("""(?:applicationId|namespace)\s*=?\s*["']([a-zA-Z0-9_.]+)["']""")
    private val MANIFEST_PKG_REGEX = Regex("""<manifest\b[^>]*\bpackage\s*=\s*"([a-zA-Z0-9_.]+)"""")

    fun collectOpenProjects(): List<IdeProjectPayload> {
        val openProjects = ProjectManager.getInstance().openProjects
        val windowManager = WindowManager.getInstance()
        return openProjects
            .filter { !it.isDisposed && !it.basePath.isNullOrBlank() }
            .map { project ->
                val basePath = project.basePath!!
                val rootDir = File(basePath)
                val frame = windowManager.getFrame(project)
                val isFocused = frame?.isActive == true
                val (branch, commit) = BridgeProtocol.readGitHeadInfo(rootDir)
                val appIds = discoverApplicationIds(rootDir)
                val variant = detectActiveBuildVariant(project)
                val selectedSerial = detectSelectedDeviceSerial(project)
                IdeProjectPayload(
                    projectId = basePath,
                    name = project.name,
                    basePath = basePath,
                    applicationIds = appIds,
                    activeVariant = variant,
                    gitBranch = branch,
                    gitCommit = commit,
                    selectedDeviceSerial = selectedSerial,
                    focused = isFocused,
                )
            }
    }

    fun discoverApplicationIds(projectRoot: File): List<String> {
        val result = linkedSetOf<String>()
        val moduleDirs = mutableListOf(projectRoot)
        projectRoot.listFiles()?.forEach { child ->
            if (child.isDirectory && !child.name.startsWith(".") && child.name != "build") {
                moduleDirs.add(child)
            }
        }
        for (dir in moduleDirs.take(16)) {
            for (gradleName in listOf("build.gradle.kts", "build.gradle")) {
                val f = File(dir, gradleName)
                if (!f.exists() || f.length() > 512 * 1024) continue
                try {
                    val content = f.readText(Charsets.UTF_8)
                    APP_ID_REGEX.findAll(content).forEach { m ->
                        val id = m.groupValues[1].trim()
                        if (id.contains('.')) result.add(id)
                    }
                } catch (_: Throwable) {
                }
            }
            val manifest = File(dir, "src/main/AndroidManifest.xml")
            if (manifest.exists() && manifest.length() <= 256 * 1024) {
                try {
                    val content = manifest.readText(Charsets.UTF_8)
                    MANIFEST_PKG_REGEX.find(content)?.groupValues?.getOrNull(1)?.let { pkg ->
                        if (pkg.contains('.')) result.add(pkg)
                    }
                } catch (_: Throwable) {
                }
            }
        }
        return result.toList()
    }

    /**
     * Best-effort reflection probe for the active Android Studio SDK adb binary.
     */
    fun discoverStudioAdbPath(): String? {
        val os = System.getProperty("os.name", "").lowercase()
        val exe = if (os.contains("win")) "adb.exe" else "adb"
        val candidates = mutableListOf<File>()

        // 1. Try local.properties `sdk.dir` from open projects first.
        for (project in ProjectManager.getInstance().openProjects) {
            val base = project.basePath ?: continue
            val localProps = File(base, "local.properties")
            if (localProps.exists()) {
                try {
                    for (line in localProps.readLines(Charsets.UTF_8)) {
                        if (line.trim().startsWith("sdk.dir=")) {
                            val raw = line.substringAfter("sdk.dir=").trim()
                                .replace("\\\\", "\\")
                                .replace("\\:", ":")
                            candidates.add(File(raw, "platform-tools/$exe"))
                        }
                    }
                } catch (_: Throwable) {
                }
            }
        }

        // 2. Environment & platform defaults.
        System.getenv("ANDROID_HOME")?.takeIf { it.isNotBlank() }?.let {
            candidates.add(File(it, "platform-tools/$exe"))
        }
        System.getenv("ANDROID_SDK_ROOT")?.takeIf { it.isNotBlank() }?.let {
            candidates.add(File(it, "platform-tools/$exe"))
        }
        val home = System.getProperty("user.home") ?: ""
        when {
            os.contains("win") -> {
                val localAppData = System.getenv("LOCALAPPDATA") ?: "$home\\AppData\\Local"
                candidates.add(File(localAppData, "Android\\Sdk\\platform-tools\\adb.exe"))
            }
            os.contains("mac") -> {
                candidates.add(File(home, "Library/Android/sdk/platform-tools/adb"))
            }
            else -> {
                candidates.add(File(home, "Android/Sdk/platform-tools/adb"))
            }
        }

        return candidates.firstOrNull { it.exists() && it.isFile }?.absolutePath
    }

    /**
     * Scans `<projectRoot>/**/build/outputs/apk/**/*.apk` and returns the most recently modified APKs.
     */
    fun findLatestBuiltApks(project: Project, maxCount: Int = 5): List<File> {
        val basePath = project.basePath ?: return emptyList()
        val root = File(basePath)
        val apks = mutableListOf<File>()

        fun scanDir(dir: File, depth: Int) {
            val apkOut = File(dir, "build/outputs/apk")
            if (apkOut.exists() && apkOut.isDirectory) {
                apkOut.walkTopDown()
                    .filter { it.isFile && it.name.endsWith(".apk", ignoreCase = true) && it.length() > 0 }
                    .forEach { apks.add(it) }
            }
            if (depth >= 2) return
            dir.listFiles()?.forEach { child ->
                if (child.isDirectory && !child.name.startsWith(".") && child.name != "build") {
                    scanDir(child, depth + 1)
                }
            }
        }

        scanDir(root, 0)
        return apks.sortedByDescending { it.lastModified() }.take(maxCount)
    }

    /**
     * Reads the ADB serial of the currently selected target Android device in
     * Android Studio's toolbar dropdown (supporting AS 2025/2026 `DevicesSelectedService`,
     * AS 2024.x `DeviceAndSnapshotComboBoxAction`, and Flutter `DeviceService`).
     */
    fun detectSelectedDeviceSerial(project: Project?): String? {
        if (project == null || project.isDisposed) return null

        // 1. Android Studio 2025 / 2026+: DevicesSelectedService.getInstance(project).getSelectedTargets()
        try {
            val svcCls = Class.forName(
                "com.android.tools.idea.run.deployment.selector.DevicesSelectedService",
            )
            val svc = svcCls.getMethod("getInstance", Project::class.java).invoke(null, project)
            val targets = svc?.javaClass?.getMethod("getSelectedTargets")?.invoke(svc) as? List<*>
            if (targets != null) {
                for (target in targets) {
                    if (target == null) continue
                    val dev = target.javaClass.methods.firstOrNull { it.name == "getDevice" }?.invoke(target)
                        ?: continue
                    val ddmlib = dev.javaClass.methods.firstOrNull { it.name == "getDdmlibDevice" }?.invoke(dev)
                    val serial = ddmlib?.javaClass?.methods
                        ?.firstOrNull { it.name == "getSerialNumber" }
                        ?.invoke(ddmlib) as? String
                    if (!serial.isNullOrBlank()) return serial.trim()
                }
            }
        } catch (_: Throwable) {
        }

        // 2. Android Studio 2024.x legacy selector fallback
        try {
            val actionCls = Class.forName(
                "com.android.tools.idea.run.deployment.DeviceAndSnapshotComboBoxAction",
            )
            val inst = actionCls.getMethod("getInstance").invoke(null)
            val devices = inst?.javaClass?.methods
                ?.firstOrNull { it.name == "getSelectedDevices" && it.parameterCount == 1 }
                ?.invoke(inst, project) as? List<*>
            if (devices != null) {
                for (dev in devices) {
                    if (dev == null) continue
                    val ddmlib = dev.javaClass.methods.firstOrNull { it.name == "getDdmlibDevice" }?.invoke(dev)
                    val serial = ddmlib?.javaClass?.methods
                        ?.firstOrNull { it.name == "getSerialNumber" }
                        ?.invoke(ddmlib) as? String
                    if (!serial.isNullOrBlank()) return serial.trim()
                }
            }
        } catch (_: Throwable) {
        }

        // 3. Flutter plugin toolbar selected Android device fallback (ignore desktop/web targets)
        try {
            val flutterSvcCls = Class.forName("io.flutter.run.daemon.DeviceService")
            val svc = flutterSvcCls.getMethod("getInstance", Project::class.java).invoke(null, project)
            val dev = svc?.javaClass?.methods
                ?.firstOrNull { it.name == "getSelectedDevice" && it.parameterCount == 0 }
                ?.invoke(svc)
            val id = dev?.javaClass?.methods
                ?.firstOrNull { it.name == "deviceId" && it.parameterCount == 0 }
                ?.invoke(dev) as? String
            val cleaned = id?.trim()
            val nonAndroidIds = setOf("windows", "macos", "linux", "chrome", "edge", "web-server")
            if (!cleaned.isNullOrBlank() && cleaned.lowercase() !in nonAndroidIds) {
                return cleaned
            }
        } catch (_: Throwable) {
        }

        return null
    }

    private fun detectActiveBuildVariant(project: Project): String? {
        // Optional reflection lookup into Android Gradle model when available.
        return try {
            val moduleManagerCls = Class.forName("com.intellij.openapi.module.ModuleManager")
            val mgr = moduleManagerCls.getMethod("getInstance", Project::class.java).invoke(null, project)
            val modules = moduleManagerCls.getMethod("getModules").invoke(mgr) as? Array<*> ?: return null
            val androidFacetCls = Class.forName("org.jetbrains.android.facet.AndroidFacet")
            val getInstance = androidFacetCls.getMethod(
                "getInstance",
                Class.forName("com.intellij.openapi.module.Module"),
            )
            for (mod in modules) {
                val facet = getInstance.invoke(null, mod) ?: continue
                val propertiesMethod = facet.javaClass.methods.firstOrNull { it.name == "getProperties" }
                val props = propertiesMethod?.invoke(facet) ?: continue
                val variantField = props.javaClass.fields.firstOrNull { it.name == "SELECTED_BUILD_VARIANT" }
                val variant = variantField?.get(props) as? String
                if (!variant.isNullOrBlank()) return variant
            }
            null
        } catch (_: Throwable) {
            null
        }
    }
}
