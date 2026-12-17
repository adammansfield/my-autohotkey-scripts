; Drive T3 Code's own voice input (Ctrl-Shift-D) from the mouse side buttons.
; T3 Code toggles recording on a quick press of the shortcut, records while it is held, and transcribes into the composer itself.
#HotIf WinActive("ahk_exe T3 Code \(Beta\)\.exe")
XButton2:: Send("^+d") ; Toggle voice input with a quick press. Do not allow passthrough so T3 Code does not navigate forward.
XButton1:: T3CodeHoldVoiceInput() ; Record while held. Do not allow passthrough so T3 Code does not navigate back.
#HotIf

; Hold T3 Code's Ctrl-Shift-D voice input shortcut down for as long as the mouse Back button is held.
T3CodeHoldVoiceInput() {
    Send("{Ctrl down}{Shift down}{d down}")
    try {
        KeyWait("XButton1")
    } finally {
        Send("{d up}{Shift up}{Ctrl up}")
    }
}
