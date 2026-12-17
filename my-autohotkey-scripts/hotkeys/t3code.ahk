; Drive T3 Code's own voice input (Ctrl-Shift-D) from the mouse Forward button, submit with mouse Back, and start a new line with middle click.
; T3 Code toggles recording on a quick press of the shortcut, records while it is held, and transcribes into the composer itself.
#HotIf WinActive("ahk_exe T3 Code \(Beta\)\.exe")
XButton2:: T3CodeHoldVoiceInput() ; A quick click toggles voice input and a longer hold records until release. Do not allow passthrough so T3 Code does not navigate forward.
XButton1:: Send("{Enter}") ; Submit. Pressed while talking, T3 Code sends once transcription finishes. Do not allow passthrough so T3 Code does not navigate back.
MButton:: Send("+{Enter}") ; Start a new line in the composer without submitting, so multi-line messages need no keyboard.
#HotIf

; Hold T3 Code's Ctrl-Shift-D voice input shortcut down for as long as the mouse Forward button is held.
T3CodeHoldVoiceInput() {
    Send("{Ctrl down}{Shift down}{d down}")
    try {
        KeyWait("XButton2")
    } finally {
        Send("{d up}{Shift up}{Ctrl up}")
    }
}
