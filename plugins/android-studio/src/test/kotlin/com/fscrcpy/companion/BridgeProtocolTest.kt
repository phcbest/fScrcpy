package com.fscrcpy.companion

import com.fscrcpy.companion.bridge.BridgeProtocol
import com.fscrcpy.companion.ide.PsiSourceNavigator
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files

class BridgeProtocolTest {

    @Test
    fun `parses valid discovery json and rejects malformed file`() {
        val dir = Files.createTempDirectory("fscrcpy_as_test_").toFile()
        try {
            val file = File(dir, "bridge.json")
            file.writeText(
                """
                {
                  "protocolVersion": 1,
                  "host": "127.0.0.1",
                  "port": 54321,
                  "token": "secret123",
                  "pid": 8888,
                  "executablePath": "C:\\fScrcpy\\fscrcpy.exe",
                  "appVersion": "1.1.0"
                }
                """.trimIndent(),
            )
            val parsed = BridgeProtocol.readDiscovery(file)
            assertNotNull(parsed)
            assertEquals("ws://127.0.0.1:54321/bridge", parsed!!.wsUrl)
            assertEquals("secret123", parsed.token)

            file.writeText("""{"host": "127.0.0.1", "port": 0}""")
            assertNull(BridgeProtocol.readDiscovery(file))
        } finally {
            dir.deleteRecursively()
        }
    }

    @Test
    fun `reads git branch and commit hash from dot-git HEAD`() {
        val dir = Files.createTempDirectory("fscrcpy_git_test_").toFile()
        try {
            val gitDir = File(dir, ".git")
            File(gitDir, "refs/heads/feat").mkdirs()
            File(gitDir, "HEAD").writeText("ref: refs/heads/feat/companion\n")
            File(gitDir, "refs/heads/feat/companion").writeText("abcdef1234567890\n")

            val (branch, commit) = BridgeProtocol.readGitHeadInfo(dir)
            assertEquals("feat/companion", branch)
            assertEquals("abcdef1", commit)
        } finally {
            dir.deleteRecursively()
        }
    }

    @Test
    fun `composes DeepLink URIs and normalizes Activity class names`() {
        assertEquals(
            "shopapp://detail.example.com:8443/item/{id}",
            BridgeProtocol.composeDeepLinkUri("shopapp", "detail.example.com", "8443", "/item/.*"),
        )
        assertEquals(
            "com.example.shop.ui.MainActivity",
            PsiSourceNavigator.normalizeClassName("com.example.shop/.ui.MainActivity"),
        )
        assertEquals(
            "com.example.shop.ui.CartActivity",
            PsiSourceNavigator.normalizeClassName("com.example.shop.ui.CartActivity\$Companion"),
        )
        val req = BridgeProtocol.buildRequest("r1", "fscrcpy.launchMirror", mapOf("bringToFront" to true))
        assertTrue(req.contains("\"jsonrpc\":\"2.0\""))
        assertTrue(req.contains("\"method\":\"fscrcpy.launchMirror\""))
    }
}
