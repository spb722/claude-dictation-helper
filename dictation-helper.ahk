#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent

; ------------------------------------------------------------------
; Dictation helper: speak through Claude Code, paste anywhere.
;
;   Ctrl+Alt+D      Press while the Claude dictation terminal is the
;                   active window, to register it (once per start).
;   Ctrl+Alt+Space  1st press: start recording.
;                   2nd press: stop; the text is pasted into the box
;                   you were in when you started.
;   Ctrl+Alt+R      Reset, if the helper gets out of step.
; ------------------------------------------------------------------

dictWin := 0       ; the Claude Code dictation terminal window
targetWin := 0     ; the window you were typing in
recording := false

A_IconTip := "Claude dictation helper"
Notify("Dictation helper running. Click the Claude dictation window and press Ctrl+Alt+D.", 5000)

^!d:: {
    global dictWin, recording
    ReleaseKeys("d")
    dictWin := WinExist("A")
    recording := false
    ToolTip(, , , 2)
    Notify("Dictation window set: " WinGetTitle("ahk_id " dictWin))
}

^!r:: {
    global recording
    ReleaseKeys("r")
    recording := false
    ToolTip(, , , 2)
    Notify("Dictation helper reset.")
}

^!Space:: {
    global dictWin, targetWin, recording
    ReleaseKeys("Space")

    if !dictWin || !WinExist("ahk_id " dictWin) {
        Notify("Click the Claude dictation window and press Ctrl+Alt+D first.", 4000)
        return
    }

    if !recording {
        ; ---- START ----
        targetWin := WinExist("A")
        if !ActivateWin(dictWin) {
            Notify("Could not bring the dictation window forward.")
            return
        }
        ; Clear the input line first: after a message is blocked, Claude Code
        ; puts the text back in the input, and tap mode only starts when it is empty.
        ; Ctrl+E = go to end of line, Ctrl+U = delete to start of line.
        Send "^e"
        Sleep 50
        Send "^u^u^u"
        Sleep 150
        Send "{Space}"                      ; tap mode: starts recording
        recording := true
        ToolTip("Recording... press Ctrl+Alt+Space to stop", , , 2)
        return
    }

    ; ---- STOP ----
    recording := false
    ToolTip(, , , 2)
    A_Clipboard := ""                       ; empty it so the new text can be detected
    if !ActivateWin(dictWin) {
        Notify("Could not bring the dictation window forward.")
        return
    }
    Send "{Space}"                          ; tap mode: stops and sends
    Notify("Transcribing...", 20000)

    if !ClipWait(20) {
        Notify("No text arrived. Under 3 words is not sent automatically: press Enter in the dictation window.", 5000)
        return
    }

    if !targetWin || targetWin = dictWin || !WinExist("ahk_id " targetWin) {
        Notify("Copied to clipboard.")
        return
    }
    if ActivateWin(targetWin) {
        Send "^v"
        Notify("Pasted.", 1000)
    } else {
        Notify("Copied to clipboard - press Ctrl+V to paste.", 4000)
    }
}

; Wait until the hotkey's keys are released so they don't mix with what we send
ReleaseKeys(key) {
    KeyWait key
    KeyWait "Ctrl"
    KeyWait "Alt"
}

ActivateWin(hwnd) {
    try {
        WinActivate "ahk_id " hwnd
        if !WinWaitActive("ahk_id " hwnd, , 2)
            return false
    } catch {
        return false
    }
    Sleep 150
    return true
}

; Small message near the mouse pointer that disappears by itself
Notify(msg, ms := 2500) {
    ToolTip msg
    SetTimer HideTip, -ms      ; re-arming the same timer keeps only the latest one
}

HideTip() {
    ToolTip
}
