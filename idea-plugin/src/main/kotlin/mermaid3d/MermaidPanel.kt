package mermaid3d

import com.google.gson.Gson
import com.intellij.ide.ui.LafManagerListener
import com.intellij.openapi.Disposable
import com.intellij.openapi.application.ApplicationManager
import com.intellij.openapi.editor.Editor
import com.intellij.openapi.editor.event.CaretEvent
import com.intellij.openapi.editor.event.CaretListener
import com.intellij.openapi.editor.event.DocumentEvent
import com.intellij.openapi.editor.event.DocumentListener
import com.intellij.openapi.fileChooser.FileChooserFactory
import com.intellij.openapi.fileChooser.FileSaverDescriptor
import com.intellij.openapi.fileEditor.FileDocumentManager
import com.intellij.openapi.fileEditor.FileEditorManager
import com.intellij.openapi.fileEditor.FileEditorManagerEvent
import com.intellij.openapi.fileEditor.FileEditorManagerListener
import com.intellij.openapi.project.Project
import com.intellij.openapi.util.Disposer
import com.intellij.ui.JBColor
import com.intellij.ui.jcef.JBCefBrowser
import com.intellij.ui.jcef.JBCefBrowserBase
import com.intellij.ui.jcef.JBCefJSQuery
import com.intellij.util.Alarm
import org.cef.browser.CefBrowser
import org.cef.browser.CefFrame
import org.cef.handler.CefLoadHandlerAdapter
import java.util.Base64
import javax.swing.JComponent

/**
 * The diagram view of one project: an embedded browser that runs the
 * diagram page and follows the selected editor.
 *
 * The page does the parsing and drawing. This class sends it the diagram
 * text of the current file and the IDE theme, and saves the PNG images
 * that the page exports.
 */
class MermaidPanel(private val project: Project, parent: Disposable) : Disposable {
    private val browser = JBCefBrowser()
    private val saveQuery = JBCefJSQuery.create(browser as JBCefBrowserBase)
    private val alarm = Alarm(Alarm.ThreadToUse.SWING_THREAD, this)
    private val gson = Gson()

    /** Editor whose document and caret are followed, with its listeners. */
    private var watched: Editor? = null
    private var watchScope: Disposable? = null

    /** Text that the page shows now. */
    private var shown: String? = null

    /** True when the next update shows another file, so the camera resets. */
    private var freshPending = true

    val component: JComponent get() = browser.component

    init {
        Disposer.register(parent, this)
        Disposer.register(this, browser)
        Disposer.register(this, saveQuery)
        saveQuery.addHandler { payload ->
            savePng(payload)
            null
        }
        browser.jbCefClient.addLoadHandler(object : CefLoadHandlerAdapter() {
            override fun onLoadEnd(cefBrowser: CefBrowser, frame: CefFrame, httpStatusCode: Int) {
                if (frame.isMain) onPageLoaded()
            }
        }, browser.cefBrowser)
        browser.loadHTML(MermaidPage.html())

        project.messageBus.connect(this).subscribe(
            FileEditorManagerListener.FILE_EDITOR_MANAGER,
            object : FileEditorManagerListener {
                override fun selectionChanged(event: FileEditorManagerEvent) {
                    watch(FileEditorManager.getInstance(project).selectedTextEditor)
                }
            },
        )
        ApplicationManager.getApplication().messageBus.connect(this)
            .subscribe(LafManagerListener.TOPIC, LafManagerListener { sendTheme() })
        watch(FileEditorManager.getInstance(project).selectedTextEditor)
    }

    private fun onPageLoaded() {
        // The page calls this function instead of starting a browser download.
        val send = saveQuery.inject("fileName + '\\n' + dataUrl")
        browser.cefBrowser.executeJavaScript(
            "window.mermaid3dSave = function (fileName, dataUrl) { $send };",
            browser.cefBrowser.url,
            0,
        )
        sendTheme()
        ApplicationManager.getApplication().invokeLater({
            shown = null
            freshPending = true
            sendSource()
        }, project.disposed)
    }

    /** Runs [script] in the page as soon as the page has started. */
    private fun runWhenReady(script: String) {
        browser.cefBrowser.executeJavaScript(
            "(function wait() { if (window.mermaid3d) { $script } else { setTimeout(wait, 50); } })();",
            browser.cefBrowser.url,
            0,
        )
    }

    private fun sendTheme() {
        runWhenReady("window.mermaid3d.setTheme(${!JBColor.isBright()});")
    }

    /** Follows [editor]; files that cannot hold a diagram keep the last diagram on screen. */
    private fun watch(editor: Editor?) {
        val extension = editor?.let { FileDocumentManager.getInstance().getFile(it.document)?.extension }
        if (editor == null || editor === watched || !MermaidSource.isSupported(extension)) return
        watchScope?.let { Disposer.dispose(it) }
        val scope = Disposer.newDisposable(this, "3D Mermaid editor listeners")
        editor.document.addDocumentListener(object : DocumentListener {
            override fun documentChanged(event: DocumentEvent) = scheduleUpdate()
        }, scope)
        editor.caretModel.addCaretListener(object : CaretListener {
            override fun caretPositionChanged(event: CaretEvent) = scheduleUpdate()
        }, scope)
        watched = editor
        watchScope = scope
        freshPending = true
        scheduleUpdate()
    }

    /** Waits for a pause in typing before the diagram is sent. */
    private fun scheduleUpdate() {
        alarm.cancelAllRequests()
        alarm.addRequest({ sendSource() }, UPDATE_DELAY_MS)
    }

    private fun sendSource() {
        val editor = watched?.takeUnless { it.isDisposed } ?: return
        val extension = FileDocumentManager.getInstance().getFile(editor.document)?.extension
        val text = MermaidSource.select(editor.document.text, extension, editor.caretModel.offset) ?: return
        if (text == shown) return
        runWhenReady("window.mermaid3d.setSource(${gson.toJson(text)}, $freshPending);")
        shown = text
        freshPending = false
    }

    /** Saves an exported image. [payload] is the file name, a line break and a PNG data URL. */
    private fun savePng(payload: String) {
        val fileName = payload.substringBefore('\n')
        val bytes = Base64.getDecoder().decode(payload.substringAfter('\n').substringAfter(','))
        ApplicationManager.getApplication().invokeLater({
            val descriptor = FileSaverDescriptor("Save Diagram as PNG", "", "png")
            val target = FileChooserFactory.getInstance().createSaveFileDialog(descriptor, project).save(fileName)
            if (target != null) {
                target.file.writeBytes(bytes)
                // Makes the new file visible in the Project view.
                target.getVirtualFile(true)
            }
        }, project.disposed)
    }

    override fun dispose() {
        watched = null
        watchScope = null
    }

    private companion object {
        const val UPDATE_DELAY_MS = 200
    }
}
