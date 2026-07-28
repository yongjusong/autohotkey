; =========================================================
; File: work-notepad-hotkeys.ahk
; Version: v1.4
; Description: CapsLock-based navigation and work-note shortcuts.
; Note: AutoHotkey v1.1.33+ Unicode, Windows 10 classic Notepad.
; =========================================================

#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#UseHook
#InstallKeybdHook

SendMode, Input
SetWorkingDir, %A_ScriptDir%
SetBatchLines, -1

; =========================================================
; 1. CapsLock hold mode
; =========================================================

; Toggle the actual CapsLock state with Shift + CapsLock.
+CapsLock::
    ToggleCapsLock()
return

; Suppress the native CapsLock action.
*CapsLock::return
*CapsLock Up::return

#If GetKeyState("CapsLock", "P")

; ---------------------------------------------------------
; Vim-style navigation
; ---------------------------------------------------------

*h::SendNavigationKey("Left")
*j::SendNavigationKey("Down")
*k::SendNavigationKey("Up")
*l::SendNavigationKey("Right")
*i::SendNavigationKey("PgUp")
*u::SendNavigationKey("PgDn")

; ---------------------------------------------------------
; Insert a separator: CapsLock + A
; The separator is 30 U+2500 BOX DRAWINGS LIGHT HORIZONTAL characters.
; ---------------------------------------------------------

a::
    SendNavigationKey("End")
    PasteText(MakeSeparator())
return

; ---------------------------------------------------------
; Insert a date: CapsLock + D
; Format: yyyy-MM-dd (Korean weekday)
; ---------------------------------------------------------

d::
    PasteText(GetKoreanDateStamp())
return

; ---------------------------------------------------------
; Task status markers
; Q: Priority task
; W: Normal task
; E: Completed task
; ---------------------------------------------------------

q::PasteText("■")
w::PasteText("□")
e::PasteText("✔")

#If

; =========================================================
; 2. Korean-aware word navigation for Windows 10 Notepad
; =========================================================

#If WinActive("ahk_exe notepad.exe ahk_class Notepad")

$^Right::
    if (!MoveToNextWord_Notepad())
        SendInput, ^{Right}
return

$^Left::
    if (!MoveToPrevWord_Notepad())
        SendInput, ^{Left}
return

#If

; =========================================================
; CapsLock helpers
; =========================================================

ToggleCapsLock() {
    if (GetKeyState("CapsLock", "T"))
        SetCapsLockState, Off
    else
        SetCapsLockState, On
}

; =========================================================
; Navigation helper
; =========================================================

SendNavigationKey(keyName) {
    SendInput, % "{Blind}{" . keyName . "}"
}

; =========================================================
; Date helper
; =========================================================

GetKoreanDateStamp() {
    now := A_Now

    FormatTime, currentDate, %now%, yyyy-MM-dd
    FormatTime, weekdayIndex, %now%, WDay

    weekdayNames := ["일", "월", "화", "수", "목", "금", "토"]
    weekdayIndex += 0

    if (weekdayIndex < 1 || weekdayIndex > 7)
        return currentDate

    return currentDate . " (" . weekdayNames[weekdayIndex] . ")"
}

; =========================================================
; Unicode paste helper
; =========================================================

PasteText(text) {
    Critical, On

    clipSaved := ClipboardAll
    Clipboard := ""
    Clipboard := text
    ClipWait, 1, 1

    if (ErrorLevel) {
        Clipboard := clipSaved
        VarSetCapacity(clipSaved, 0)
        Critical, Off

        ; Clipboard fallback for temporary clipboard contention.
        SendInput, % "{Text}" . text
        return 0
    }

    SendInput, ^v
    Sleep, 100

    Clipboard := clipSaved
    VarSetCapacity(clipSaved, 0)

    Critical, Off
    return 1
}

; =========================================================
; Separator helper
; =========================================================

MakeSeparator() {
    static separator := ""

    if (separator = "") {
        Loop, 30
            separator .= Chr(0x2500)
    }

    return separator
}

; =========================================================
; Windows 10 Notepad helpers
; =========================================================

GetNotepadEditHwnd() {
    WinGet, hWnd, ID, A

    if (!hWnd)
        return 0

    ControlGet, hEdit, Hwnd,, Edit1, ahk_id %hWnd%

    if (ErrorLevel || !hEdit)
        return 0

    return hEdit
}

GetEditText(hEdit, ByRef text) {
    ControlGetText, text,, ahk_id %hEdit%
    return !ErrorLevel
}

GetEditSelection(hEdit, ByRef selStart, ByRef selEnd) {
    static EM_GETSEL := 0x00B0

    VarSetCapacity(startBuffer, 4, 0)
    VarSetCapacity(endBuffer, 4, 0)

    DllCall("User32\SendMessageW"
        , "Ptr", hEdit
        , "UInt", EM_GETSEL
        , "Ptr", &startBuffer
        , "Ptr", &endBuffer
        , "Ptr")

    selStart := NumGet(startBuffer, 0, "UInt")
    selEnd := NumGet(endBuffer, 0, "UInt")

    return 1
}

SetEditCaret(hEdit, position) {
    static EM_SETSEL := 0x00B1

    DllCall("User32\SendMessageW"
        , "Ptr", hEdit
        , "UInt", EM_SETSEL
        , "Ptr", position
        , "Ptr", position
        , "Ptr")
}

IsWordChar(ch) {
    if (ch = "")
        return 0

    ; ASCII letters, digits, underscore, Hangul, compatibility Jamo,
    ; extended Jamo, and common CJK ideographs are treated as word characters.
    return RegExMatch(ch
        , "^[A-Za-z0-9_"
        . "\x{1100}-\x{11FF}"
        . "\x{3130}-\x{318F}"
        . "\x{3400}-\x{4DBF}"
        . "\x{4E00}-\x{9FFF}"
        . "\x{A960}-\x{A97F}"
        . "\x{AC00}-\x{D7A3}"
        . "\x{D7B0}-\x{D7FF}]$")
}

MoveToNextWord_Notepad() {
    hEdit := GetNotepadEditHwnd()

    if (!hEdit)
        return 0

    if (!GetEditText(hEdit, text))
        return 0

    if (!GetEditSelection(hEdit, selStart, selEnd))
        return 0

    textLength := StrLen(text)
    position := selEnd

    if (position < 0)
        position := 0
    else if (position > textLength)
        position := textLength

    ; Skip the current word.
    while (position < textLength
        && IsWordChar(SubStr(text, position + 1, 1))) {
        position++
    }

    ; Skip spaces, line breaks, and punctuation up to the next word.
    while (position < textLength
        && !IsWordChar(SubStr(text, position + 1, 1))) {
        position++
    }

    SetEditCaret(hEdit, position)
    return 1
}

MoveToPrevWord_Notepad() {
    hEdit := GetNotepadEditHwnd()

    if (!hEdit)
        return 0

    if (!GetEditText(hEdit, text))
        return 0

    if (!GetEditSelection(hEdit, selStart, selEnd))
        return 0

    textLength := StrLen(text)
    position := selStart

    if (position < 0)
        position := 0
    else if (position > textLength)
        position := textLength

    ; Skip spaces, line breaks, and punctuation to the left.
    while (position > 0
        && !IsWordChar(SubStr(text, position, 1))) {
        position--
    }

    ; Skip the previous word to its first character.
    while (position > 0
        && IsWordChar(SubStr(text, position, 1))) {
        position--
    }

    SetEditCaret(hEdit, position)
    return 1
}
