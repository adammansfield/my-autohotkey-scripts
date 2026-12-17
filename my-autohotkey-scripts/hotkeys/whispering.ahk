; # Whispering Configuration
; **General:**
;   - Transcription output:
;     - [x] Copy transcript to clipboard (enabled)
;     - [ ] Paste transcript at cursor (disabled)
;     - [ ] Press Enter after pasting transcript (disabled)
;   - Auto Delete Recordings:
;     - Auto Delete Recordings: Keep limited Number
;     - Maxmum Recordings: 100
;     - [x] Launch on Startup (enabled)
; **Recording:**
;   - Mode: Manual
;   - Recording Method: CPAL
;   - Recording Device: Microphone
; **Transcription:**
;   - Transcription Service: Groq
;   - Groq Model: whisper-large-v3-turbo (or latest turbo version)
;   - [x] Compress audio before transcription (enabled) (install: `winget install Gyan.FFmpeg`)
;     - Compression Presets: Recommended
; **Global Shortcuts:**
;   - Push to talk: Ctrl+Space
;   - Toggle Recording: Ctrl+Shift+Space
; **Sound:**
;   - Disable all sounds
; **API Keys:**
;   - Configure Groq API Key
; **Windows Settings / Notifications / Whispering:**
;   - [ ] On (disabled)

global T3CodeWinTitle := "ahk_exe T3 Code \(Beta\)\.exe" ; Match by exe: window titles are "<project> / <thread>" without the app name.
global WhisperingWinTitle := "ahk_exe whispering.exe"
global WhisperingT3CodeBusy := false ; True while a T3 Code handler is recording or waiting for its transcript.

; In AHK, ^Space and ~^Space are technically different hotkeys, so the passthrough
; version must be explicitly disabled while T3 Code or Whispering is active or both handlers can run.
#HotIf WinActive(T3CodeWinTitle)
^Space:: WhisperingRunExclusiveForT3Code(WhisperingHandleCtrlSpacePushToTalkForT3Code) ; Do not allow hotkey passthrough as releasing Ctrl-Space in T3Code does nothing so Whispering cannot know when push-to-talk stops.
XButton2:: WhisperingRunExclusiveForT3Code(WhisperingHandleMouseForwardToggleTalkForT3Code) ; Do not allow passthrough so T3 Code does not navigate forward.
XButton1:: WhisperingRunExclusiveForT3Code(WhisperingHandleMouseBackHoldToTalkForT3Code) ; Do not allow passthrough so T3 Code does not navigate back.
#HotIf !WinActive(T3CodeWinTitle) && !WinActive(WhisperingWinTitle)
~^Space:: WhisperingHandleCtrlSpacePushToTalk() ; Allow hotkey passthrough (~) for Whispering to detect hotkey.
#HotIf
~^+Space:: WhisperingHandleCtrlShiftSpaceToggleTalk() ; Allow hotkey passthrough (~) for Whispering to detect hotkey.

; Enhance the Whispering Toggle hotkey by adding tooltip, error sounds, and reliable pasting.
; Whispering can properly detect Ctrl+Shift+Space press and release in most programs, but in some programs it cannot paste.
; The audio cues in Whispering are also delayed so show a tooltip once listening, and beep only on errors.
; Assumes Whispering has: Ctrl-Shift-Space as Toggle recording, Copy transcript to clipboard, and `disabled Paste transcript at cursor`
WhisperingHandleCtrlShiftSpaceToggleTalk() {
    if (!WinExist(WhisperingWinTitle)) {
        Tooltip("ERROR: Whispering is not running so start it and try again.")
        WhisperingErrorBeep()
        Sleep(2000)
        Tooltip()
        return
    }

    recordingStartTick := A_TickCount ; Whispering starts recording when it sees this Ctrl-Shift-Space press.

    ; Wait for Ctrl-Shift-Space to release to detect when it in pressed again.
    KeyWait("Ctrl")
    KeyWait("Shift")
    KeyWait("Space")

    A_Clipboard := "" ; Clear clipboard so we can use ClipWait to wait for data to appear.
    Sleep(250) ; Wait for Whispering to be ready; the Listening tooltip is the cue to start talking.

    ToolTip("Listening... (Ctrl+Shift+Shift to stop) [whispering.ahk]")
    KeyWait("Ctrl", "D")
    KeyWait("Shift", "D")
    KeyWait("Space", "D")

    WhisperingPasteTranscript(recordingStartTick, "[whispering.ahk]") ; Do not send enter for toggle to talk (review the transcript before sending)
}

; Use the mouse Forward button as a Whispering Toggle hotkey in T3 Code, with the same tooltip, error sound, and reliable pasting.
; Whispering cannot see the mouse button, so send its Ctrl-Shift-Space Toggle recording shortcut to start and stop recording.
; Assumes Whispering has: Ctrl-Shift-Space as Toggle recording, Copy transcript to clipboard, and `disabled Paste transcript at cursor`
WhisperingHandleMouseForwardToggleTalkForT3Code() {
    if (!WinExist(WhisperingWinTitle)) {
        Tooltip("ERROR: Whispering is not running so start it and try again.")
        WhisperingErrorBeep()
        Sleep(2000)
        Tooltip()
        return
    }

    windowId := WinExist("A")
    recordingStartTick := A_TickCount
    Send("^+{Space}") ; Start recording. The ~^+Space hotkey ignores this because the script sent it.

    ; Wait for the Forward button to release to detect when it is pressed again.
    KeyWait("XButton2")

    ; Wait for Whispering to be ready; the Listening tooltip is the cue to start talking.
    ; Use a timed wait instead of Sleep so a quick second press still stops recording.
    if (!KeyWait("XButton2", "D T0.25")) {
        ToolTip("Listening... (Mouse Forward to stop) [whispering.ahk:t3code]")
        KeyWait("XButton2", "D")
    }

    A_Clipboard := "" ; Clear clipboard just before stopping so ClipWait cannot pick up anything copied while recording.
    Send("^+{Space}") ; Stop recording

    WhisperingPasteTranscript(recordingStartTick, "[whispering.ahk:t3code]", windowId) ; Do not send enter for toggle to talk (review the transcript before sending)
}

; Use the mouse Back button as push-to-talk in T3 Code, with the same tooltip, error sound, and reliable pasting.
; Whispering cannot see the mouse button, so send its Ctrl-Shift-Space Toggle recording shortcut on press and again on release.
; Assumes Whispering has: Ctrl-Shift-Space as Toggle recording, Copy transcript to clipboard, and `disabled Paste transcript at cursor`
WhisperingHandleMouseBackHoldToTalkForT3Code() {
    if (!WinExist(WhisperingWinTitle)) {
        Tooltip("ERROR: Whispering is not running so start it and try again.")
        WhisperingErrorBeep()
        Sleep(2000)
        KeyWait("XButton1")
        Tooltip()
        return
    }

    windowId := WinExist("A")
    recordingStartTick := A_TickCount
    Send("^+{Space}") ; Start recording. The ~^+Space hotkey ignores this because the script sent it.

    ; Wait for Whispering to be ready; the Listening tooltip is the cue to start talking.
    ; Use a timed wait instead of Sleep so a quick release still stops recording straight away.
    if (!KeyWait("XButton1", "T0.25")) {
        ToolTip("Listening... (Release Mouse Back to stop) [whispering.ahk:t3code]")
        KeyWait("XButton1")
    }

    A_Clipboard := "" ; Clear clipboard just before stopping so ClipWait cannot pick up anything copied while recording.
    Send("^+{Space}") ; Stop recording

    WhisperingPasteTranscript(recordingStartTick, "[whispering.ahk:t3code]", windowId) ; Do not send enter for push-to-talk (review the transcript before sending)
}

; Enhance the Whispering Push-to-talk hotkey by adding tooltip, error sounds, and reliable pasting.
; Whispering can properly detect Ctrl+Space press and release in most programs, but in some programs it cannot paste.
; The audio cues in Whispering are also delayed so show a tooltip once listening, and beep only on errors.
; Assumes Whispering has: Ctrl-Space as Push-to-talk, Copy transcript to clipboard, and `disabled Paste transcript at cursor`
WhisperingHandleCtrlSpacePushToTalk() {
    if (!WinExist(WhisperingWinTitle)) {
        Tooltip("ERROR: Whispering is not running so start it and try again.")
        WhisperingErrorBeep()
        Sleep(2000)
        KeyWait("Ctrl")
        KeyWait("Space")
        Tooltip()
        return
    }

    recordingStartTick := A_TickCount ; Whispering starts recording when it sees this Ctrl-Space press.
    A_Clipboard := "" ; Clear clipboard so we can use ClipWait to wait for data to appear.
    Sleep(250) ; Wait for Whispering to be ready; the Listening tooltip is the cue to start talking.

    ToolTip("Listening... (Release Ctrl+Space to stop) [whispering.ahk]")
    KeyWait("Ctrl")
    KeyWait("Space")

    WhisperingPasteTranscript(recordingStartTick, "[whispering.ahk]") ; Do not send enter for push-to-talk (use push-to-talk as an in-line editor)
}

; Handle the entire push-to-talk start, stop, and pasting of the transcription into T3 Code for Whispering.
; Whispering cannot properly detect Ctrl+Space release in T3 Code, so it cannot know when push-to-talk stops.
; Whispering also cannot paste the transcription into T3 Code.
; The audio cues in Whispering are also delayed so show a tooltip once listening, and beep only on errors.
; Assumes Whispering has: Ctrl-Shift-Space as Toggle recording, Copy transcript to clipboard, and `disabled Paste transcript at cursor`
WhisperingHandleCtrlSpacePushToTalkForT3Code() {
    if (!WinExist(WhisperingWinTitle)) {
        Tooltip("ERROR: Whispering is not running so start it and try again.")
        WhisperingErrorBeep()
        Sleep(2000)
        KeyWait("Ctrl")
        KeyWait("Space")
        Tooltip()
        return
    }

    windowId := WinExist("A") ; Return to this T3 Code window rather than any T3 Code window.

    ; Cannot Send Ctrl-Up Space-Up to T3Code (or to Whispering by ControlSend) so must activate Whispering to send it.
    ; In case the Whispering window is on top of T3 Code, make it transparent.
    WinSetTransparent(20, WhisperingWinTitle)
    try {
        WinActivate(WhisperingWinTitle)
        recordingStartTick := A_TickCount
        Send("{Ctrl Down}{Space Down}") ; Send Ctrl-Space down to the Whispering window

        A_Clipboard := "" ; Clear clipboard so we can use ClipWait to wait for data to appear.
        Sleep(250) ; Wait for Whispering to be ready; the Listening tooltip is the cue to start talking.

        ToolTip("Listening... (Release Ctrl+Space to stop) [whispering.ahk:t3code]")
        KeyWait("Ctrl")
        KeyWait("Space")

        ToolTip("Transcribing... [whispering.ahk:t3code]")
        try WinActivate(windowId) ; If the window has closed, WhisperingPasteTranscript leaves the transcript on the clipboard.
    } finally {
        WinSetTransparent(255, WhisperingWinTitle)
        WinMoveBottom(WhisperingWinTitle)
    }

    WhisperingPasteTranscript(recordingStartTick, "[whispering.ahk:t3code]", windowId) ; Do not send enter for push-to-talk (use push-to-talk as an in-line editor)
}

; Run a T3 Code Whispering handler unless another one is still recording or waiting for its transcript.
; #MaxThreadsPerHotkey only stops the same hotkey from overlapping; a different hotkey would interrupt the
; running handler and send extra start or stop shortcuts, so Whispering would no longer be recording when expected.
WhisperingRunExclusiveForT3Code(handler) {
    global WhisperingT3CodeBusy
    if (WhisperingT3CodeBusy) {
        return
    }

    WhisperingT3CodeBusy := true
    try {
        handler()
    } finally {
        WhisperingT3CodeBusy := false
    }
}

; Wait for Whispering to copy the transcript to the clipboard, then paste it.
; Call it as soon as recording stops. The caller must clear the clipboard before recording stops so ClipWait can detect the transcript.
; RecordingStartTick is the A_TickCount when recording started, so the wait grows with the recording length.
; Label identifies the handler in tooltips, for example "[whispering.ahk:t3code]".
; WindowId, when given, is the window recording started in; the transcript is only pasted if that window is still active.
WhisperingPasteTranscript(recordingStartTick, label, windowId := 0) {
    ; Allow 5s plus a quarter of the recording length for compression, upload, and transcription.
    ; ClipWait returns as soon as the transcript arrives, so this only limits how long a failure takes to report.
    recordingSeconds := (A_TickCount - recordingStartTick) / 1000
    timeoutSeconds := 5 + Ceil(recordingSeconds / 4)

    ToolTip("Transcribing... " label)
    if (!ClipWait(timeoutSeconds, 0)) {
        ToolTip("ERROR: Timed out after " timeoutSeconds "s waiting for transcript " label)
        WhisperingErrorBeep()
        Sleep(2000)
        ToolTip()
        return
    }

    if (windowId && !WinActive(windowId)) {
        ToolTip("Transcript copied but not pasted because the window changed " label)
        WhisperingErrorBeep()
        Sleep(2000)
        ToolTip()
        return
    }

    ToolTip("Transcribed " label " ")
    Send("^v") ; Whispering `Paste transcript at cursor` does not work in some programs, including T3 Code.
    Sleep(1000)
    ToolTip()
}

; Play a low double beep so an error is noticed, distinct from the silent success path.
; Use SoundBeep because it's much faster than playing audio files.
WhisperingErrorBeep() {
    SoundBeep(220, 120)
    Sleep(60) ; Separate the beeps so they do not merge into one long tone.
    SoundBeep(220, 120)
}
