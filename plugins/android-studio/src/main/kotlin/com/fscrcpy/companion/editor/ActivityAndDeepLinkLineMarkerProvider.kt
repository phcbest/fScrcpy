package com.fscrcpy.companion.editor

import com.fscrcpy.companion.bridge.BridgeProtocol
import com.fscrcpy.companion.bridge.FScrcpyBridgeService
import com.fscrcpy.companion.bridge.TargetDeviceResolver
import com.fscrcpy.companion.context.ProjectContextCollector
import com.intellij.codeInsight.daemon.LineMarkerInfo
import com.intellij.codeInsight.daemon.LineMarkerProvider
import com.intellij.notification.NotificationType
import com.intellij.openapi.actionSystem.AnAction
import com.intellij.openapi.actionSystem.AnActionEvent
import com.intellij.openapi.actionSystem.CommonDataKeys
import com.intellij.openapi.editor.markup.GutterIconRenderer
import com.intellij.openapi.project.Project
import com.intellij.openapi.ui.Messages
import com.intellij.openapi.util.IconLoader
import com.intellij.psi.PsiClass
import com.intellij.psi.PsiElement
import com.intellij.psi.PsiIdentifier
import com.intellij.psi.util.PsiTreeUtil
import com.intellij.psi.xml.XmlTag
import java.io.File
import javax.swing.Icon

/**
 * Adds a lightweight gutter icon next to:
 * 1. Android `Activity` classes (Java & Kotlin) -> one-click launch on device via fScrcpy
 * 2. `AndroidManifest.xml` `<intent-filter>` containing `<data android:scheme=.../>` -> one-click DeepLink launch
 */
class ActivityAndDeepLinkLineMarkerProvider : LineMarkerProvider {

    private val icon: Icon by lazy {
        IconLoader.getIcon("/icons/fscrcpy.svg", ActivityAndDeepLinkLineMarkerProvider::class.java)
    }

    override fun getLineMarkerInfo(element: PsiElement): LineMarkerInfo<*>? {
        // 1. Java Activity class identifier
        if (element is PsiIdentifier) {
            val parentClass = element.parent as? PsiClass ?: return null
            if (parentClass.nameIdentifier === element && isActivityClass(parentClass)) {
                val fqcn = parentClass.qualifiedName ?: return null
                return LineMarkerInfo(
                    element,
                    element.textRange,
                    icon,
                    { "Launch ${parentClass.name} on phone via fScrcpy" },
                    { _, elt -> launchActivityOnPhone(elt.project, fqcn) },
                    GutterIconRenderer.Alignment.LEFT,
                    { "Launch Activity via fScrcpy" },
                )
            }
        }

        // 2. Kotlin Activity class name token (zero hard dependency on Kotlin plugin JARs)
        val parentClsName = element.parent?.javaClass?.name ?: ""
        if (parentClsName.endsWith(".KtClass") && element.node?.elementType?.toString() == "IDENTIFIER") {
            val ktParent = element.parent
            val fqName = extractKotlinFqName(ktParent)
            val superText = ktParent.text.substringBefore('{')
            if (fqName != null && (superText.contains("Activity") || fqName.endsWith("Activity"))) {
                return LineMarkerInfo(
                    element,
                    element.textRange,
                    icon,
                    { "Launch ${fqName.substringAfterLast('.')} on phone via fScrcpy" },
                    { _, elt -> launchActivityOnPhone(elt.project, fqName) },
                    GutterIconRenderer.Alignment.LEFT,
                    { "Launch Activity via fScrcpy" },
                )
            }
        }

        // 3. AndroidManifest.xml `<data android:scheme="..."/>`
        if (element is XmlTag && element.name == "data") {
            val fileName = element.containingFile?.name ?: return null
            if (fileName != "AndroidManifest.xml") return null
            val scheme = element.getAttributeValue("android:scheme") ?: return null
            if (scheme.isBlank()) return null

            val filterTag = element.parentTag
            val uri = resolveManifestDeepLink(element, filterTag) ?: return null
            val anchor = element.firstChild ?: element
            return LineMarkerInfo(
                anchor,
                anchor.textRange,
                icon,
                { "Dispatch DeepLink '$uri' to phone via fScrcpy" },
                { _, elt -> dispatchDeepLinkWithOptionalPrompt(elt.project, uri) },
                GutterIconRenderer.Alignment.LEFT,
                { "Dispatch DeepLink via fScrcpy" },
            )
        }

        return null
    }

    private fun isActivityClass(cls: PsiClass): Boolean {
        if (cls.isInterface || cls.isEnum || cls.isAnnotationType) return false
        var cur: PsiClass? = cls
        var depth = 0
        while (cur != null && depth < 8) {
            val qn = cur.qualifiedName ?: ""
            if (qn == "android.app.Activity" ||
                qn == "androidx.appcompat.app.AppCompatActivity" ||
                qn == "androidx.activity.ComponentActivity" ||
                qn == "androidx.fragment.app.FragmentActivity" ||
                qn.endsWith("Activity")
            ) {
                return true
            }
            cur = cur.superClass
            depth++
        }
        return false
    }

    private fun extractKotlinFqName(ktClass: PsiElement): String? {
        return try {
            val fqNameObj = ktClass.javaClass.methods.firstOrNull { it.name == "getFqName" }?.invoke(ktClass)
            fqNameObj?.toString()?.takeIf { it.contains('.') }
        } catch (_: Throwable) {
            null
        }
    }

    companion object {
        fun resolveManifestDeepLink(dataTag: XmlTag, filterTag: XmlTag?): String? {
            val scheme = dataTag.getAttributeValue("android:scheme")?.trim() ?: return null
            var host = dataTag.getAttributeValue("android:host")?.trim()
            var port = dataTag.getAttributeValue("android:port")?.trim()
            var path = dataTag.getAttributeValue("android:path")?.trim()
                ?: dataTag.getAttributeValue("android:pathPrefix")?.trim()
                ?: dataTag.getAttributeValue("android:pathPattern")?.trim()

            if (filterTag != null) {
                for (sibling in filterTag.findSubTags("data")) {
                    if (host.isNullOrBlank()) host = sibling.getAttributeValue("android:host")?.trim()
                    if (port.isNullOrBlank()) port = sibling.getAttributeValue("android:port")?.trim()
                    if (path.isNullOrBlank()) {
                        path = sibling.getAttributeValue("android:path")?.trim()
                            ?: sibling.getAttributeValue("android:pathPrefix")?.trim()
                            ?: sibling.getAttributeValue("android:pathPattern")?.trim()
                    }
                }
            }
            return BridgeProtocol.composeDeepLinkUri(scheme, host, port, path)
        }

        fun launchActivityOnPhone(project: Project, activityFqcn: String) {
            val basePath = project.basePath
            val pkg = if (basePath != null) {
                ProjectContextCollector.discoverApplicationIds(File(basePath)).firstOrNull()
            } else {
                null
            } ?: activityFqcn.substringBeforeLast('.')

            val params = linkedMapOf<String, Any?>(
                "packageName" to pkg,
                "activityName" to activityFqcn,
                "bringMirrorToFront" to true,
            )
            TargetDeviceResolver.resolvePreferredSerial(project)?.let { params["serial"] = it }
            FScrcpyBridgeService.getInstance()
                .sendCommandAsync("fscrcpy.launchActivity", params)
                .whenComplete { _, err ->
                    if (err != null) {
                        FScrcpyBridgeService.notify(
                            project,
                            "fScrcpy Launch Failed",
                            err.cause?.message ?: err.message ?: err.toString(),
                            NotificationType.ERROR,
                        )
                    } else {
                        FScrcpyBridgeService.notify(
                            project,
                            "fScrcpy",
                            "Launched $activityFqcn on connected device.",
                        )
                    }
                }
        }

        fun dispatchDeepLinkWithOptionalPrompt(project: Project, uriTemplate: String) {
            val finalUri = if (uriTemplate.contains("{")) {
                Messages.showInputDialog(
                    project,
                    "Fill placeholder parameters and dispatch to phone via fScrcpy:",
                    "fScrcpy DeepLink Launcher",
                    null,
                    uriTemplate,
                    null,
                )?.trim() ?: return
            } else {
                uriTemplate
            }
            if (finalUri.isBlank()) return

            val params = linkedMapOf<String, Any?>(
                "uri" to finalUri,
                "bringMirrorToFront" to true,
            )
            TargetDeviceResolver.resolvePreferredSerial(project)?.let { params["serial"] = it }
            FScrcpyBridgeService.getInstance()
                .sendCommandAsync("fscrcpy.openDeepLink", params)
                .whenComplete { _, err ->
                    if (err != null) {
                        FScrcpyBridgeService.notify(
                            project,
                            "fScrcpy DeepLink Failed",
                            err.cause?.message ?: err.message ?: err.toString(),
                            NotificationType.ERROR,
                        )
                    } else {
                        FScrcpyBridgeService.notify(
                            project,
                            "fScrcpy",
                            "Dispatched DeepLink: $finalUri",
                        )
                    }
                }
        }
    }
}

/**
 * Editor right-click context action: launches the Activity class, Manifest DeepLink,
 * or URI string literal under the cursor directly on the phone via fScrcpy.
 */
class LaunchFromEditorAction : AnAction() {

    private val uriRegex = Regex("""[a-zA-Z][a-zA-Z0-9+.-]*://[^\s"'<>)]+""")

    override fun actionPerformed(e: AnActionEvent) {
        val project = e.project ?: return
        val editor = e.getData(CommonDataKeys.EDITOR) ?: return
        val psiFile = e.getData(CommonDataKeys.PSI_FILE) ?: return

        val selectedText = editor.selectionModel.selectedText?.trim()
        if (!selectedText.isNullOrBlank() && uriRegex.matches(selectedText)) {
            ActivityAndDeepLinkLineMarkerProvider.dispatchDeepLinkWithOptionalPrompt(project, selectedText)
            return
        }

        val offset = editor.caretModel.offset
        val element = psiFile.findElementAt(offset)

        // 1. Inside AndroidManifest.xml `<intent-filter>` or `<data>`
        val xmlTag = PsiTreeUtil.getParentOfType(element, XmlTag::class.java, false)
        if (xmlTag != null && psiFile.name == "AndroidManifest.xml") {
            val dataTag = if (xmlTag.name == "data") xmlTag else xmlTag.findFirstSubTag("data")
            if (dataTag != null) {
                val uri = ActivityAndDeepLinkLineMarkerProvider.resolveManifestDeepLink(
                    dataTag,
                    dataTag.parentTag,
                )
                if (uri != null) {
                    ActivityAndDeepLinkLineMarkerProvider.dispatchDeepLinkWithOptionalPrompt(project, uri)
                    return
                }
            }
        }

        // 2. URI literal on current line (e.g. DeepLink annotation / route constant)
        val doc = editor.document
        val lineNum = doc.getLineNumber(offset)
        val lineText = doc.text.substring(doc.getLineStartOffset(lineNum), doc.getLineEndOffset(lineNum))
        val uriMatch = uriRegex.find(lineText)
        if (uriMatch != null) {
            ActivityAndDeepLinkLineMarkerProvider.dispatchDeepLinkWithOptionalPrompt(project, uriMatch.value)
            return
        }

        // 3. Java Activity class
        val psiClass = PsiTreeUtil.getParentOfType(element, PsiClass::class.java, false)
        if (psiClass?.qualifiedName != null) {
            ActivityAndDeepLinkLineMarkerProvider.launchActivityOnPhone(project, psiClass.qualifiedName!!)
            return
        }

        // 4. Fallback: prompt manual DeepLink URI
        val manual = Messages.showInputDialog(
            project,
            "Enter a DeepLink URI to open on the connected phone via fScrcpy:",
            "Launch DeepLink via fScrcpy",
            null,
            "",
            null,
        )?.trim()
        if (!manual.isNullOrBlank()) {
            ActivityAndDeepLinkLineMarkerProvider.dispatchDeepLinkWithOptionalPrompt(project, manual)
        }
    }
}
