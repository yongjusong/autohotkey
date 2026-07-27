; =========================================================
; File: work-notepad-hotkeys.ahk
; Version: v1.2
; Description: CapsLock-based navigation and work-note shortcuts.
; Note: AutoHotkey v1, Windows 10 Notepad, Unicode build recommended.
; =========================================================

#UseHook
SendMode, Input
SetWorkingDir, %A_ScriptDir%

; =========================================================
; 1. CapsLock hold mode
; =========================================================

*CapsLock::sgn := 1
*CapsLock Up::sgn := 0

#If sgn

; ---------------------------------------------------------
; Vim-style navigation
; ---------------------------------------------------------

h::Key("Left")
j::Key("Down")
k::Key("Up")
l::Key("Right")
i::Key("PgUp")
u::Key("PgDn")

; ---------------------------------------------------------
; Insert separator: CapsLock + A
; ---------------------------------------------------------

a::
    SendInput, {End}
    PasteText("`r`n`r`n" . MakeSeparator(48) . "`r`n`r`n")
return

; ---------------------------------------------------------
; Insert date: CapsLock + D
; Format: yyyy-MM-dd (Korean weekday)
; ---------------------------------------------------------

d::
    FormatTime, CurrentDate,, yyyy-MM-dd
    FormatTime, Weekday,, ddd

    if (Weekday = "Mon")
        Weekday := "월"
    else if (Weekday = "Tue")
        Weekday := "화"
    else if (Weekday = "Wed")
        Weekday := "수"
    else if (Weekday = "Thu")
        Weekday := "목"
    else if (Weekday = "Fri")
        Weekday := "금"
    else if (Weekday = "Sat")
        Weekday := "토"
    else if (Weekday = "Sun")
        Weekday := "일"

    PasteText(CurrentDate . " (" . Weekday . ")`r`n")
return

; ---------------------------------------------------------
; Task status markers
; Q: Priority task
; W: Normal task
; E: Completed task
; ---------------------------------------------------------

q::PasteText("■")
w::PasteText("□")
e::PasteText("✓")

#If

; =========================================================
; Send a navigation key
; =========================================================

Key(key) {
    SendInput, {Blind}{%key%}
}

; =========================================================
; Toggle the actual CapsLock state: Shift + CapsLock
; =========================================================

Shift & CapsLock::
    GetKeyState, cstate, CapsLock, T

    if (cstate = "U")
        SetCapsLockState, On
    else
        SetCapsLockState, Off
return

; =========================================================
; Paste Unicode text while preserving the clipboard
; =========================================================

PasteText(text) {
    ClipSaved := ClipboardAll

    Clipboard := ""
    Clipboard := text
    ClipWait, 0.5

    if (ErrorLevel) {
        Clipboard := ClipSaved
        VarSetCapacity(ClipSaved, 0)

        ; Fallback when clipboard access temporarily fails.
        SendRaw, %text%
        return 0
    }

    SendInput, ^v
    Sleep, 30

    Clipboard := ClipSaved
    VarSetCapacity(ClipSaved, 0)

    return 1
}

; =========================================================
; Create a fixed-length separator
; =========================================================

MakeSeparator(len := 48) {
    separator := ""

    Loop, %len%
        separator .= Chr(0x2550)

    return separator
}

; =========================================================
; 2. Korean-aware word navigation for Notepad
; =========================================================

#IfWinActive ahk_exe notepad.exe

^Right::
    if (!MoveToNextWord_Notepad())
        SendInput, ^{Right}
return

^Left::
    if (!MoveToPrevWord_Notepad())
        SendInput, ^{Left}
return

#IfWinActive

; =========================================================
; Notepad helper functions
; =========================================================

GetNotepadEditHwnd() {
    WinGet, hWnd, ID, A
    ControlGet, hEdit, Hwnd,, Edit1, ahk_id %hWnd%

    return hEdit
}

IsWordChar(ch) {
    return RegExMatch(ch, "[\x{AC00}-\x{D7A3}A-Za-z0-9_]")
}

MoveToNextWord_Notepad() {
    hEdit := GetNotepadEditHwnd()

    if (!hEdit)
        return 0

    EM_GETSEL       := 0x00B0
    EM_SETSEL       := 0x00B1
    EM_LINEINDEX    := 0x00BB
    EM_GETLINE      := 0x00C4
    EM_LINELENGTH   := 0x00C1
    EM_LINEFROMCHAR := 0x00C9

    VarSetCapacity(selStart, 4, 0)
    VarSetCapacity(selEnd, 4, 0)

    DllCall("SendMessage", "ptr", hEdit, "uint", EM_GETSEL, "ptr", &selStart, "ptr", &selEnd)

    pos := NumGet(selEnd, 0, "UInt")

    line := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINEFROMCHAR, "ptr", pos, "ptr", 0)
    lineStart := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINEINDEX, "ptr", line, "ptr", 0)
    lineLen := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINELENGTH, "ptr", pos, "ptr", 0)

    if (lineStart < 0 || lineLen < 0)
        return 0

    VarSetCapacity(buf, (lineLen + 1) * 2, 0)
    NumPut(lineLen, buf, 0, "UShort")

    DllCall("SendMessage", "ptr", hEdit, "uint", EM_GETLINE, "ptr", line, "ptr", &buf)

    text := StrGet(&buf, lineLen, "UTF-16")
    idx := pos - lineStart

    if (idx >= lineLen) {
        SendInput, {End}{Right}
        return 1
    }

    ch := SubStr(text, idx + 1, 1)

    if (IsWordChar(ch)) {
        while (idx < lineLen && IsWordChar(SubStr(text, idx + 1, 1)))
            idx++
    }

    while (idx < lineLen && !IsWordChar(SubStr(text, idx + 1, 1)))
        idx++

    newPos := lineStart + idx

    DllCall("SendMessage", "ptr", hEdit, "uint", EM_SETSEL, "ptr", newPos, "ptr", newPos)

    return 1
}

MoveToPrevWord_Notepad() {
    hEdit := GetNotepadEditHwnd()

    if (!hEdit)
        return 0

    EM_GETSEL       := 0x00B0
    EM_SETSEL       := 0x00B1
    EM_LINEINDEX    := 0x00BB
    EM_GETLINE      := 0x00C4
    EM_LINELENGTH   := 0x00C1
    EM_LINEFROMCHAR := 0x00C9

    VarSetCapacity(selStart, 4, 0)
    VarSetCapacity(selEnd, 4, 0)

    DllCall("SendMessage", "ptr", hEdit, "uint", EM_GETSEL, "ptr", &selStart, "ptr", &selEnd)

    pos := NumGet(selStart, 0, "UInt")

    line := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINEFROMCHAR, "ptr", pos, "ptr", 0)
    lineStart := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINEINDEX, "ptr", line, "ptr", 0)
    lineLen := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINELENGTH, "ptr", pos, "ptr", 0)

    if (lineStart < 0 || lineLen < 0)
        return 0

    VarSetCapacity(buf, (lineLen + 1) * 2, 0)
    NumPut(lineLen, buf, 0, "UShort")

    DllCall("SendMessage", "ptr", hEdit, "uint", EM_GETLINE, "ptr", line, "ptr", &buf)

    text := StrGet(&buf, lineLen, "UTF-16")
    idx := pos - lineStart

    if (idx <= 0) {
        SendInput, {Home}{Left}
        return 1
    }

    while (idx > 0 && !IsWordChar(SubStr(text, idx, 1)))
        idx--

    while (idx > 0 && IsWordChar(SubStr(text, idx, 1)))
        idx--

    newPos := lineStart + idx

    if (idx < lineLen && IsWordChar(SubStr(text, idx + 1, 1)))
        newPos++

    DllCall("SendMessage", "ptr", hEdit, "uint", EM_SETSEL, "ptr", newPos, "ptr", newPos)

    return 1
}