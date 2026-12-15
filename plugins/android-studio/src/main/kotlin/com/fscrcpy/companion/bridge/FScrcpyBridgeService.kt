package com.fscrcpy.companion.bridge

import com.fscrcpy.companion.context.ProjectContextCollector
import com.fscrcpy.companion.ide.DebuggerAttachHelper
import com.fscrcpy.companion.ide.PsiSourceNavigator
import com.fscrcpy.companion.settings.FScrcpyCompanionSettings
import com.google.gson.JsonObject
import com.intellij.ide.ActivityTracker
import com.intellij.notification.NotificationGroupManager
import com.intellij.notification.NotificationType
import com.intellij.openapi.Disposable
import com.intellij.openapi.application.ApplicationInfo
import com.intellij.openapi.application.ApplicationManager
import com.intellij.openapi.project.Project
import java.io.File
import java.net.ProxySelector
import java.net.URI
import java.net.http.HttpClient
import java.net.http.WebSocket
import java.time.Duration
import java.util.concurrent.CompletableFuture
import java.util.concurrent.CompletionStage
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

data class RemoteDeviceSummary(
    val serial: String,
    val displayName: String,
    val transport: String,
    val androidVersion: String?,
    val ready: Boolean,
    val mirroring: Boolean,
    val selected: Boolean,
)

/**
 * Application-level singleton managing the persistent loopback WebSocket
 * connection to fScrcpy desktop (`ws://127.0.0.1:<port>/bridge`).
 */
class FScrcpyBridgeService : Disposable {

    // Loopback traffic must never traverse IDE or OS HTTP proxies (e.g. Clash/v2ray).
    private val httpClient: HttpClient = HttpClient.newBuilder()
        .proxy(ProxySelector.of(null))
        .connectTimeout(Duration.ofSeconds(3))
        .build()

    private val sendLock = Any()

    private val scheduler = Executors.newSingleThreadScheduledExecutor { r ->
        Thread(r, "fscrcpy-bridge-worker").apply { isDaemon = true }
    }

    private val rpcSeq = AtomicInteger(0)
    private val pendingResponses = ConcurrentHashMap<String, CompletableFuture<JsonObject>>()
    private val textBuffer = StringBuilder()

    @Volatile
    private var activeSocket: WebSocket? = null

    @Volatile
    private var activeDiscovery: BridgeDiscovery? = null

    @Volatile
    private var connecting = false

    @Volatile
    private var disposed = false

    @Volatile
    private var lastContextDigest: String = ""

    @Volatile
    private var cachedDevicesInternal: List<RemoteDeviceSummary> = emptyList()

    private var pollTask: ScheduledFuture<*>? = null

    val isConnected: Boolean
        get() = activeSocket != null

    val cachedDevices: List<RemoteDeviceSummary>
        get() = cachedDevicesInternal

    val cachedOnlineDevices: List<RemoteDeviceSummary>
        get() = cachedDevicesInternal.filter { it.ready }

    val connectedPort: Int?
        get() = if (isConnected) activeDiscovery?.port else null

    val connectedAppVersion: String?
        get() = if (isConnected) activeDiscovery?.appVersion else null

    fun ensureStarted() {
        if (disposed || pollTask != null) return
        pollTask = scheduler.scheduleWithFixedDelay(
            { tickConnectionAndContext() },
            0,
            3,
            TimeUnit.SECONDS,
        )
    }

    fun triggerContextSyncAsync(force: Boolean = false) {
        if (disposed) return
        scheduler.execute {
            if (activeSocket == null) {
                tryConnectOnce()
            } else {
                sendContextUpdate(force = force)
            }
        }
    }

    /**
     * Fetches the list of devices tracked by fScrcpy (auto-launching fScrcpy
     * desktop if closed and waiting briefly for cold-boot ADB discovery).
     */
    fun fetchDevicesAsync(
        autoLaunchIfNeeded: Boolean = true,
    ): CompletableFuture<List<RemoteDeviceSummary>> {
        return sendCommandAsync(
            method = "fscrcpy.getDevices",
            params = mapOf("waitIfInitializing" to true),
            autoLaunchIfNeeded = autoLaunchIfNeeded,
        ).thenApply { res ->
            val parsed = parseDevicesFromResult(res)
            updateCachedDevices(parsed)
            parsed
        }
    }

    private fun parseDevicesFromResult(res: JsonObject): List<RemoteDeviceSummary> {
        val arr = if (res.has("devices") && res.get("devices").isJsonArray) {
            res.getAsJsonArray("devices")
        } else {
            return emptyList()
        }
        return arr.mapNotNull { el ->
            if (!el.isJsonObject) return@mapNotNull null
            val obj = el.asJsonObject
            val serial = obj.str("serial") ?: return@mapNotNull null
            RemoteDeviceSummary(
                serial = serial,
                displayName = obj.str("displayName") ?: serial,
                transport = obj.str("transport") ?: "",
                androidVersion = obj.str("androidVersion"),
                ready = obj.has("ready") && !obj.get("ready").isJsonNull && obj.get("ready").asBoolean,
                mirroring = obj.has("mirroring") && !obj.get("mirroring").isJsonNull && obj.get("mirroring").asBoolean,
                selected = obj.has("selected") && !obj.get("selected").isJsonNull && obj.get("selected").asBoolean,
            )
        }
    }

    private fun updateCachedDevices(next: List<RemoteDeviceSummary>) {
        if (next != cachedDevicesInternal) {
            cachedDevicesInternal = next
            notifyToolbarActionsChanged()
        }
    }

    fun notifyToolbarActionsChanged() {
        try {
            ActivityTracker.getInstance().inc()
        } catch (_: Throwable) {
        }
    }

    /**
     * Sends an RPC command to fScrcpy desktop. If fScrcpy is closed and auto-launch
     * is enabled, starts fScrcpy automatically and waits up to 12s for handshake.
     */
    fun sendCommandAsync(
        method: String,
        params: Map<String, Any?> = emptyMap(),
        autoLaunchIfNeeded: Boolean = true,
    ): CompletableFuture<JsonObject> {
        val out = CompletableFuture<JsonObject>()
        scheduler.execute {
            try {
                if (activeSocket == null) {
                    tryConnectOnce()
                }
                if (activeSocket == null && autoLaunchIfNeeded &&
                    FScrcpyCompanionSettings.getInstance().state.autoLaunchFScrcpyIfClosed
                ) {
                    if (tryLaunchFScrcpyDesktop()) {
                        val deadline = System.currentTimeMillis() + 12_000L
                        while (activeSocket == null && System.currentTimeMillis() < deadline && !disposed) {
                            Thread.sleep(300)
                            tryConnectOnce()
                        }
                    }
                }
                val ws = activeSocket
                if (ws == null) {
                    out.completeExceptionally(
                        IllegalStateException(
                            "fScrcpy desktop is not running. Start fScrcpy or configure its path in Settings -> Tools -> fScrcpy Companion.",
                        ),
                    )
                    return@execute
                }
                val reqId = "as_${rpcSeq.incrementAndGet()}"
                val waiter = CompletableFuture<JsonObject>()
                pendingResponses[reqId] = waiter
                val payload = BridgeProtocol.buildRequest(reqId, method, params)
                sendTextLocked(ws, payload)

                val response = waiter.get(20, TimeUnit.SECONDS)
                out.complete(response)
            } catch (t: Throwable) {
                out.completeExceptionally(t)
            }
        }
        return out
    }

    private fun sendTextLocked(ws: WebSocket, text: String) {
        synchronized(sendLock) {
            ws.sendText(text, true).get(3, TimeUnit.SECONDS)
        }
    }

    private fun tickConnectionAndContext() {
        if (disposed) return
        try {
            val disc = BridgeProtocol.readDiscovery()
            if (disc == null) {
                if (activeSocket != null) {
                    closeActiveSocket()
                }
                return
            }
            val current = activeDiscovery
            if (activeSocket == null || current == null ||
                current.port != disc.port || current.token != disc.token
            ) {
                closeActiveSocket()
                connectWith(disc)
            } else {
                sendContextUpdate(force = false)
            }
        } catch (_: Throwable) {
        }
    }

    private fun tryConnectOnce() {
        val disc = BridgeProtocol.readDiscovery() ?: return
        connectWith(disc)
    }

    @Synchronized
    private fun connectWith(discovery: BridgeDiscovery) {
        if (disposed || connecting) return
        connecting = true
        try {
            val ws = httpClient.newWebSocketBuilder()
                .header("X-FScrcpy-Token", discovery.token)
                .connectTimeout(Duration.ofSeconds(3))
                .buildAsync(URI.create(discovery.wsUrl), SocketListener())
                .get(4, TimeUnit.SECONDS)
            activeSocket = ws
            activeDiscovery = discovery
            lastContextDigest = ""
            sendHello(ws)
        } catch (_: Throwable) {
            activeSocket = null
            activeDiscovery = null
        } finally {
            connecting = false
        }
    }

    private fun sendHello(ws: WebSocket) {
        val params = buildIdeContextParams()
        val reqId = "hello_${rpcSeq.incrementAndGet()}"
        sendTextLocked(ws, BridgeProtocol.buildRequest(reqId, "ide.hello", params))
    }

    private fun sendContextUpdate(force: Boolean) {
        val ws = activeSocket ?: return
        val params = buildIdeContextParams()
        val digest = BridgeProtocol.gson.toJson(params)
        if (!force && digest == lastContextDigest) return
        lastContextDigest = digest
        sendTextLocked(ws, BridgeProtocol.buildNotification("ide.contextChanged", params))
    }

    private fun buildIdeContextParams(): Map<String, Any?> {
        val appInfo = ApplicationInfo.getInstance()
        val projects = ProjectContextCollector.collectOpenProjects()
        val adbPath = ProjectContextCollector.discoverStudioAdbPath()
        return linkedMapOf(
            "ideName" to (appInfo.versionName ?: "Android Studio"),
            "ideVersion" to appInfo.fullVersion,
            "adbPath" to adbPath,
            "projects" to projects.map { p ->
                linkedMapOf(
                    "projectId" to p.projectId,
                    "name" to p.name,
                    "basePath" to p.basePath,
                    "applicationIds" to p.applicationIds,
                    "activeVariant" to p.activeVariant,
                    "gitBranch" to p.gitBranch,
                    "gitCommit" to p.gitCommit,
                    "selectedDeviceSerial" to p.selectedDeviceSerial,
                    "focused" to p.focused,
                )
            },
        )
    }

    private fun tryLaunchFScrcpyDesktop(): Boolean {
        val customPath = FScrcpyCompanionSettings.getInstance().state.fscrcpyExecutablePath
        val exePath = BridgeProtocol.readSavedExecutablePath(customPath = customPath) ?: return false
        return try {
            val os = System.getProperty("os.name", "").lowercase()
            if (os.contains("mac") && exePath.endsWith(".app")) {
                ProcessBuilder("open", exePath).start()
            } else {
                val exeFile = File(exePath)
                ProcessBuilder(exeFile.absolutePath)
                    .directory(exeFile.parentFile)
                    .start()
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun handleIncomingMessage(raw: String) {
        val msg = BridgeProtocol.parseMessage(raw) ?: return
        val hasMethod = msg.has("method") && !msg.get("method").isJsonNull

        if (!hasMethod && msg.has("id")) {
            val id = msg.get("id").asString
            val waiter = pendingResponses.remove(id) ?: return
            if (msg.has("error") && !msg.get("error").isJsonNull) {
                val errObj = msg.get("error")
                val errMsg = if (errObj.isJsonObject && errObj.asJsonObject.has("message")) {
                    errObj.asJsonObject.get("message").asString
                } else {
                    errObj.toString()
                }
                waiter.completeExceptionally(IllegalStateException(errMsg))
            } else {
                val res = if (msg.has("result") && msg.get("result").isJsonObject) {
                    msg.getAsJsonObject("result")
                } else {
                    JsonObject()
                }
                waiter.complete(res)
            }
            return
        }

        if (!hasMethod) return
        val method = msg.get("method").asString
        val id = if (msg.has("id") && !msg.get("id").isJsonNull) msg.get("id").asString else null
        val params = if (msg.has("params") && msg.get("params").isJsonObject) {
            msg.getAsJsonObject("params")
        } else {
            JsonObject()
        }

        scheduler.execute {
            handleServerRequest(id, method, params)
        }
    }

    private fun handleServerRequest(id: String?, method: String, params: JsonObject) {
        val ws = activeSocket ?: return
        try {
            val resultMap: Map<String, Any?> = when (method) {
                "ide.openSymbol" -> {
                    val className = params.str("className")
                    val fileName = params.str("fileName")
                    val lineNumber = if (params.has("lineNumber") && !params.get("lineNumber").isJsonNull) {
                        params.get("lineNumber").asInt
                    } else {
                        null
                    }
                    val packageName = params.str("packageName")
                    val nav = PsiSourceNavigator.openSymbolAcrossProjects(
                        className = className,
                        fileName = fileName,
                        lineNumber = lineNumber,
                        packageName = packageName,
                    )
                    linkedMapOf(
                        "ok" to nav.ok,
                        "message" to nav.message,
                        "projectName" to nav.projectName,
                        "filePath" to nav.filePath,
                        "lineNumber" to nav.lineNumber,
                    )
                }

                "ide.attachDebugger" -> {
                    val serial = params.str("serial") ?: ""
                    val pkg = params.str("packageName") ?: ""
                    val res = DebuggerAttachHelper.attachToProcess(serial, pkg)
                    linkedMapOf(
                        "ok" to res.ok,
                        "message" to res.message,
                        "projectName" to res.projectName,
                    )
                }

                "ide.getProjectMetadata" -> {
                    buildIdeContextParams()
                }

                "fscrcpy.devicesChanged" -> {
                    updateCachedDevices(parseDevicesFromResult(params))
                    linkedMapOf("ok" to true)
                }

                else -> throw UnsupportedOperationException("Unknown IDE bridge method: $method")
            }

            if (id != null) {
                sendTextLocked(ws, BridgeProtocol.buildSuccessResponse(id, resultMap))
            }
        } catch (t: Throwable) {
            if (id != null) {
                sendTextLocked(
                    ws,
                    BridgeProtocol.buildErrorResponse(id, t.message ?: t.toString()),
                )
            }
        }
    }

    private fun JsonObject.str(key: String): String? {
        if (!has(key) || get(key).isJsonNull) return null
        return get(key).asString.trim().takeIf { it.isNotEmpty() }
    }

    private fun closeActiveSocket() {
        val ws = activeSocket
        activeSocket = null
        activeDiscovery = null
        updateCachedDevices(emptyList())
        if (ws != null) {
            try {
                ws.sendClose(WebSocket.NORMAL_CLOSURE, "closing")
            } catch (_: Throwable) {
            }
        }
        pendingResponses.forEach { (k, future) ->
            pendingResponses.remove(k)
            if (!future.isDone) {
                future.completeExceptionally(IllegalStateException("Bridge connection closed."))
            }
        }
    }

    override fun dispose() {
        disposed = true
        pollTask?.cancel(true)
        pollTask = null
        closeActiveSocket()
        scheduler.shutdownNow()
    }

    private inner class SocketListener : WebSocket.Listener {
        override fun onText(webSocket: WebSocket, data: CharSequence, last: Boolean): CompletionStage<*>? {
            textBuffer.append(data)
            if (last) {
                val complete = textBuffer.toString()
                textBuffer.setLength(0)
                handleIncomingMessage(complete)
            }
            webSocket.request(1)
            return null
        }

        override fun onClose(webSocket: WebSocket, statusCode: Int, reason: String?): CompletionStage<*>? {
            if (activeSocket === webSocket) {
                closeActiveSocket()
            }
            return null
        }

        override fun onError(webSocket: WebSocket, error: Throwable?) {
            if (activeSocket === webSocket) {
                closeActiveSocket()
            }
        }
    }

    companion object {
        fun getInstance(): FScrcpyBridgeService {
            return ApplicationManager.getApplication().getService(FScrcpyBridgeService::class.java)
        }

        fun notify(project: Project?, title: String, content: String, type: NotificationType = NotificationType.INFORMATION) {
            ApplicationManager.getApplication().invokeLater {
                NotificationGroupManager.getInstance()
                    .getNotificationGroup("fScrcpy Companion")
                    .createNotification(title, content, type)
                    .notify(project)
            }
        }
    }
}
