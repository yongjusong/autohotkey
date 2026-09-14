; =========================================================
; File: work-notepad-hotkeys.ahk
; Version: v1.7
; Description: CapsLock-based navigation and work-note shortcuts.
; Note: AutoHotkey v1.1.33+ Unicode.
;       Source code is ASCII-only to avoid encoding issues.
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

+CapsLock::
ToggleCapsLock()
return

*CapsLock::
return

*CapsLock Up::
return


#If GetKeyState("CapsLock", "P")


; ---------------------------------------------------------
; Vim-style navigation
; ---------------------------------------------------------

*h::
SendNavigationKey("Left")
return

*j::
SendNavigationKey("Down")
return

*k::
SendNavigationKey("Up")
return

*l::
SendNavigationKey("Right")
return

*i::
SendNavigationKey("PgUp")
return

*u::
SendNavigationKey("PgDn")
return


; ---------------------------------------------------------
; Separator
; ---------------------------------------------------------

a::
SendNavigationKey("End")
PasteText(MakeSeparator())
return


; ---------------------------------------------------------
; Date
; ---------------------------------------------------------

d::
PasteText(GetKoreanDateStamp())
return


; ---------------------------------------------------------
; Task markers
; ---------------------------------------------------------

q::
marker := Chr(0x25A0)
PasteText(marker)
return

w::
marker := Chr(0x25A1)
PasteText(marker)
return

e::
marker := Chr(0x2714)
PasteText(marker)
return


#If


; =========================================================
; 2. Korean-aware Ctrl+Arrow navigation
; =========================================================

#If WinActive("ahk_exe notepad.exe ahk_class Notepad")

$^Right::
if (!MoveToNextWord_Notepad())
{
    SendInput, {Blind}{Right}
}
return

$^Left::
if (!MoveToPrevWord_Notepad())
{
    SendInput, {Blind}{Left}
}
return

#If


; =========================================================
; CapsLock helper
; =========================================================

ToggleCapsLock()
{
    if (GetKeyState("CapsLock", "T"))
    {
        SetCapsLockState, Off
    }
    else
    {
        SetCapsLockState, On
    }
}


; =========================================================
; Navigation helper
; =========================================================

SendNavigationKey(keyName)
{
    SendInput, % "{Blind}{" . keyName . "}"
}


; =========================================================
; Date helper
; =========================================================

GetKoreanDateStamp()
{
    now := A_Now

    FormatTime, currentDate, %now%, yyyy-MM-dd
    FormatTime, weekdayIndex, %now%, WDay

    weekdayIndex += 0

    ; Korean weekday characters are generated with Unicode code points.
    if (weekdayIndex = 1)
        weekday := Chr(0xC77C)
    else if (weekdayIndex = 2)
        weekday := Chr(0xC6D4)
    else if (weekdayIndex = 3)
        weekday := Chr(0xD654)
    else if (weekdayIndex = 4)
        weekday := Chr(0xC218)
    else if (weekdayIndex = 5)
        weekday := Chr(0xBAA9)
    else if (weekdayIndex = 6)
        weekday := Chr(0xAE08)
    else if (weekdayIndex = 7)
        weekday := Chr(0xD1A0)
    else
        return currentDate

    return currentDate . " (" . weekday . ")"
}


; =========================================================
; Unicode paste helper
; =========================================================

PasteText(text)
{
    Critical, On

    clipSaved := ClipboardAll

    Clipboard := ""
    Clipboard := text

    ClipWait, 1, 1

    if (ErrorLevel)
    {
        Clipboard := clipSaved
        VarSetCapacity(clipSaved, 0)

        Critical, Off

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

MakeSeparator()
{
    static separator := ""

    if (separator = "")
    {
        Loop, 30
        {
            separator .= Chr(0x2500)
        }
    }

    return separator
}


; =========================================================
; Notepad Edit control helpers
; =========================================================

GetNotepadEditHwnd()
{
    WinGet, hWnd, ID, A

    if (!hWnd)
    {
        return 0
    }

    ControlGet, hEdit, Hwnd,, Edit1, ahk_id %hWnd%

    if (ErrorLevel || !hEdit)
    {
        return 0
    }

    return hEdit
}


GetEditText(hEdit, ByRef text)
{
    ControlGetText, text,, ahk_id %hEdit%
    return !ErrorLevel
}


GetEditSelection(hEdit, ByRef selStart, ByRef selEnd)
{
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


SetEditCaret(hEdit, position)
{
    static EM_SETSEL := 0x00B1

    DllCall("User32\SendMessageW"
        , "Ptr", hEdit
        , "UInt", EM_SETSEL
        , "Ptr", position
        , "Ptr", position
        , "Ptr")
}


; =========================================================
; IME helper
; =========================================================

CompleteIMEComposition(hEdit)
{
    static GCS_COMPSTR := 0x0008
    static NI_COMPOSITIONSTR := 0x0015
    static CPS_COMPLETE := 0x0001

    if (!hEdit)
    {
        return 0
    }

    hIMC := DllCall("Imm32\ImmGetContext"
        , "Ptr", hEdit
        , "Ptr")

    if (!hIMC)
    {
        return 1
    }

    compLength := DllCall("Imm32\ImmGetCompositionStringW"
        , "Ptr", hIMC
        , "UInt", GCS_COMPSTR
        , "Ptr", 0
        , "UInt", 0
        , "Int")

    if (compLength > 0)
    {
        DllCall("Imm32\ImmNotifyIME"
            , "Ptr", hIMC
            , "UInt", NI_COMPOSITIONSTR
            , "UInt", CPS_COMPLETE
            , "UInt", 0)

        Sleep, 10
    }

    DllCall("Imm32\ImmReleaseContext"
        , "Ptr", hEdit
        , "Ptr", hIMC)

    return 1
}


; =========================================================
; Word character helper
; =========================================================

IsWordChar(ch)
{
    if (ch = "")
    {
        return 0
    }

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


; =========================================================
; Move to next word
; =========================================================

MoveToNextWord_Notepad()
{
    hEdit := GetNotepadEditHwnd()

    if (!hEdit)
    {
        return 0
    }

    CompleteIMEComposition(hEdit)

    if (!GetEditText(hEdit, text))
    {
        return 0
    }

    if (!GetEditSelection(hEdit, selStart, selEnd))
    {
        return 0
    }

    textLength := StrLen(text)
    position := selEnd

    if (position < 0)
    {
        position := 0
    }
    else if (position > textLength)
    {
        position := textLength
    }

    while (position < textLength
        && IsWordChar(SubStr(text, position + 1, 1)))
    {
        position++
    }

    while (position < textLength
        && !IsWordChar(SubStr(text, position + 1, 1)))
    {
        position++
    }

    SetEditCaret(hEdit, position)

    return 1
}


; =========================================================
; Move to previous word
; =========================================================

MoveToPrevWord_Notepad()
{
    hEdit := GetNotepadEditHwnd()

    if (!hEdit)
    {
        return 0
    }

    CompleteIMEComposition(hEdit)

    if (!GetEditText(hEdit, text))
    {
        return 0
    }

    if (!GetEditSelection(hEdit, selStart, selEnd))
    {
        return 0
    }

    textLength := StrLen(text)
    position := selStart

    if (position < 0)
    {
        position := 0
    }
    else if (position > textLength)
    {
        position := textLength
    }

    while (position > 0
        && !IsWordChar(SubStr(text, position, 1)))
    {
        position--
    }

    while (position > 0
        && IsWordChar(SubStr(text, position, 1)))
    {
        position--
    }

    SetEditCaret(hEdit, position)

    return 1
}