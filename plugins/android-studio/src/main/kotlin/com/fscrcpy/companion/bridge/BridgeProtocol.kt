package com.fscrcpy.companion.bridge

import com.google.gson.Gson
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.io.File

data class BridgeDiscovery(
    val protocolVersion: Int = 1,
    val host: String = "127.0.0.1",
    val port: Int = 0,
    val token: String = "",
    val pid: Long = 0,
    val executablePath: String = "",
    val appVersion: String = "",
) {
    val wsUrl: String get() = "ws://$host:$port/bridge"
    val isValid: Boolean get() = host.isNotBlank() && port > 0 && token.isNotBlank()
}

data class IdeProjectPayload(
    val projectId: String,
    val name: String,
    val basePath: String,
    val applicationIds: List<String> = emptyList(),
    val activeVariant: String? = null,
    val gitBranch: String? = null,
    val gitCommit: String? = null,
    val selectedDeviceSerial: String? = null,
    val focused: Boolean = false,
)

object BridgeProtocol {
    val gson: Gson = Gson()

    fun bridgeDir(): File {
        val home = System.getProperty("user.home") ?: System.getenv("USERPROFILE") ?: "."
        return File(home, ".fscrcpy")
    }

    fun discoveryFile(): File = File(bridgeDir(), "bridge.json")

    fun launcherHintFile(): File = File(bridgeDir(), "launcher.json")

    fun readDiscovery(file: File = discoveryFile()): BridgeDiscovery? {
        if (!file.exists()) return null
        return try {
            val raw = file.readText(Charsets.UTF_8)
            val parsed = gson.fromJson(raw, BridgeDiscovery::class.java)
            if (parsed != null && parsed.isValid) parsed else null
        } catch (_: Throwable) {
            null
        }
    }

    fun readSavedExecutablePath(
        customPath: String = "",
        discovery: File = discoveryFile(),
        launcherHint: File = launcherHintFile(),
    ): String? {
        if (customPath.isNotBlank() && File(customPath).exists()) {
            return customPath
        }
        readDiscovery(discovery)?.executablePath?.takeIf { it.isNotBlank() && File(it).exists() }?.let {
            return it
        }
        if (launcherHint.exists()) {
            try {
                val obj = JsonParser.parseString(launcherHint.readText(Charsets.UTF_8)).asJsonObject
                val exe = obj.get("executablePath")?.asString?.trim()
                if (!exe.isNullOrBlank() && File(exe).exists()) {
                    return exe
                }
            } catch (_: Throwable) {
            }
        }
        val os = System.getProperty("os.name", "").lowercase()
        val fallbacks = when {
            os.contains("win") -> listOf(
                "${System.getenv("LOCALAPPDATA") ?: ""}\\Programs\\fScrcpy\\fscrcpy.exe",
                "C:\\Program Files\\fScrcpy\\fscrcpy.exe",
            )
            os.contains("mac") -> listOf(
                "/Applications/fScrcpy.app/Contents/MacOS/fScrcpy",
                "/Applications/fScrcpy.app",
            )
            else -> listOf("/opt/fscrcpy/fscrcpy", "/usr/local/bin/fscrcpy")
        }
        return fallbacks.firstOrNull { it.isNotBlank() && File(it).exists() }
    }

    fun buildRequest(id: String, method: String, params: Map<String, Any?>): String {
        val envelope = linkedMapOf<String, Any?>(
            "jsonrpc" to "2.0",
            "id" to id,
            "method" to method,
            "params" to params,
        )
        return gson.toJson(envelope)
    }

    fun buildNotification(method: String, params: Map<String, Any?>): String {
        val envelope = linkedMapOf<String, Any?>(
            "jsonrpc" to "2.0",
            "method" to method,
            "params" to params,
        )
        return gson.toJson(envelope)
    }

    fun buildSuccessResponse(id: Any?, result: Map<String, Any?>): String {
        val envelope = linkedMapOf<String, Any?>(
            "jsonrpc" to "2.0",
            "id" to id,
            "result" to result,
        )
        return gson.toJson(envelope)
    }

    fun buildErrorResponse(id: Any?, message: String, code: Int = -32000): String {
        val envelope = linkedMapOf<String, Any?>(
            "jsonrpc" to "2.0",
            "id" to id,
            "error" to mapOf("code" to code, "message" to message),
        )
        return gson.toJson(envelope)
    }

    fun parseMessage(raw: String): JsonObject? {
        return try {
            val elem = JsonParser.parseString(raw)
            if (elem.isJsonObject) elem.asJsonObject else null
        } catch (_: Throwable) {
            null
        }
    }

    /**
     * Reads current Git branch name and short 7-char HEAD commit hash directly
     * from `.git/HEAD` without requiring Git4Idea plugin APIs.
     */
    fun readGitHeadInfo(projectRoot: File): Pair<String?, String?> {
        var gitDir = File(projectRoot, ".git")
        if (gitDir.isFile) {
            // Worktree / submodule: `gitdir: <path>`
            val pointer = try {
                gitDir.readText(Charsets.UTF_8).trim()
            } catch (_: Throwable) {
                ""
            }
            if (pointer.startsWith("gitdir:")) {
                val target = pointer.removePrefix("gitdir:").trim()
                val resolved = File(target)
                gitDir = if (resolved.isAbsolute) resolved else File(projectRoot, target)
            }
        }
        val headFile = File(gitDir, "HEAD")
        if (!headFile.exists()) return null to null
        val headText = try {
            headFile.readText(Charsets.UTF_8).trim()
        } catch (_: Throwable) {
            return null to null
        }
        if (headText.startsWith("ref:")) {
            val refPath = headText.removePrefix("ref:").trim()
            val branch = refPath.removePrefix("refs/heads/")
            val refFile = File(gitDir, refPath)
            var hash: String? = null
            if (refFile.exists()) {
                hash = try {
                    refFile.readText(Charsets.UTF_8).trim().take(7)
                } catch (_: Throwable) {
                    null
                }
            } else {
                // Fallback: `.git/packed-refs`
                val packed = File(gitDir, "packed-refs")
                if (packed.exists()) {
                    try {
                        for (line in packed.readLines(Charsets.UTF_8)) {
                            if (line.startsWith("#") || line.startsWith("^")) continue
                            val parts = line.trim().split(Regex("\\s+"))
                            if (parts.size >= 2 && parts[1] == refPath) {
                                hash = parts[0].take(7)
                                break
                            }
                        }
                    } catch (_: Throwable) {
                    }
                }
            }
            return branch to hash
        }
        // Detached HEAD
        return "detached" to headText.take(7).ifBlank { null }
    }

    /**
     * Extracts a DeepLink URI template from an AndroidManifest `<intent-filter>` XML snippet.
     */
    fun composeDeepLinkUri(scheme: String, host: String?, port: String?, path: String?): String {
        val sb = StringBuilder(scheme).append("://")
        if (!host.isNullOrBlank()) {
            sb.append(host)
            if (!port.isNullOrBlank()) {
                sb.append(':').append(port)
            }
        }
        if (!path.isNullOrBlank()) {
            val normalized = path.replace(".*", "{id}")
            if (normalized.startsWith("/")) sb.append(normalized) else sb.append('/').append(normalized)
        }
        return sb.toString()
    }
}
