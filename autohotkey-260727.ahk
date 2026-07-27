; =========================================================
; AutoHotkey v1 - Final Stable Version
; Windows 11 + Cascadia Mono + IME Safe
; (1) Separator newline: CRLF consistently
; (3) PasteText: ClipWait failure fallback
; =========================================================

#UseHook
SendMode, Input
SetWorkingDir, %A_ScriptDir%

; =========================================================
; 1) CapsLock 모드 (Hold)
; =========================================================
*CapsLock:: sgn := 1
*CapsLock up:: sgn := 0

#If sgn

; -------------------------
; Vim-style 이동
; -------------------------
h::Key("Left")
j::Key("Down")
k::Key("Up")
l::Key("Right")
i::Key("PgUp")
u::Key("PgDn")

; -------------------------
; 굵은 구분선 (CapsLock + A)
; 줄끝 → 줄바꿈(2줄) → ═ 48개 → 줄바꿈(2줄)
; 완전 클립보드 기반 + CRLF 일관화
; -------------------------
a::
    SendInput, {End}
    PasteText("`r`n`r`n" . MakeSeparator(48) . "`r`n`r`n")
return

; -------------------------
; 날짜 입력 (CapsLock + D)
; yyyy-MM-dd (요일) + 자동 줄바꿈
; -------------------------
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

; -------------------------
; 우선순위 태그 (IME Safe)
; -------------------------
q::PasteText("🟥")
w::PasteText("🟦")
e::PasteText("✅")

#If

; =========================================================
; 방향키 전송 함수
; =========================================================
Key(key) {
    SendInput, {Blind}{%key%}
}

; =========================================================
; 실제 CapsLock 토글 (Shift + CapsLock)
; =========================================================
Shift & CapsLock::
GetKeyState, cstate, CapsLock, T
if cstate = U
    SetCapsLockState, On
else
    SetCapsLockState, Off
return

; =========================================================
; 공용: 텍스트를 클립보드로 붙여넣기 (IME 영향 최소)
; (3) ClipWait 실패 대비: fallback로 SendInput 사용
; =========================================================
PasteText(text) {
    ClipSaved := ClipboardAll
    Clipboard := ""
    Clipboard := text

    ClipWait, 0.5
    if (ErrorLevel) {
        ; 클립보드가 바쁠 때 등: 붙여넣기 실패 가능 → fallback
        Clipboard := ClipSaved
        SendInput, %text%
        return
    }

    SendInput, ^v
    Sleep, 30
    Clipboard := ClipSaved
}

; =========================================================
; 구분선 문자열 생성 (═ x len)
; =========================================================
MakeSeparator(len := 48) {
    s := ""
    Loop, %len%
        s .= Chr(0x2550)  ; ═
    return s
}

; =========================================================
; 2) 메모장 전용 Ctrl+Left/Right 한글 단어 이동
; =========================================================
#IfWinActive ahk_exe notepad.exe

^Right::
    if (!MoveToNextWord_Notepad())
        Send, ^{Right}
return

^Left::
    if (!MoveToPrevWord_Notepad())
        Send, ^{Left}
return

#IfWinActive

; =========================================================
; 메모장 헬퍼 함수들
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

    EM_GETSEL := 0x00B0
    VarSetCapacity(selStart, 4, 0), VarSetCapacity(selEnd, 4, 0)
    DllCall("SendMessage", "ptr", hEdit, "uint", EM_GETSEL, "ptr", &selStart, "ptr", &selEnd)
    pos := NumGet(selEnd, 0, "UInt")

    EM_LINEFROMCHAR := 0x00C9
    line := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINEFROMCHAR, "ptr", pos, "ptr", 0)
    EM_LINEINDEX := 0x00BB
    lineStart := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINEINDEX, "ptr", line, "ptr", 0)
    EM_LINELENGTH := 0x00C1
    lineLen := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINELENGTH, "ptr", pos, "ptr", 0)

    EM_GETLINE := 0x00C4
    VarSetCapacity(buf, (lineLen + 1) * 2, 0)
    NumPut(lineLen, buf, 0, "UShort")
    DllCall("SendMessage", "ptr", hEdit, "uint", EM_GETLINE, "ptr", line, "ptr", &buf)
    text := StrGet(&buf, lineLen, "UTF-16")

    idx := pos - lineStart

    if (idx >= lineLen) {
        Send, {End}{Right}
        return 1
    }

    ch := SubStr(text, idx+1, 1)
    if (IsWordChar(ch)) {
        while (idx < lineLen && IsWordChar(SubStr(text, idx+1, 1)))
            idx++
    }

    while (idx < lineLen && !IsWordChar(SubStr(text, idx+1, 1)))
        idx++

    newPos := lineStart + idx
    EM_SETSEL := 0x00B1
    DllCall("SendMessage", "ptr", hEdit, "uint", EM_SETSEL, "ptr", newPos, "ptr", newPos)
    return 1
}

MoveToPrevWord_Notepad() {
    hEdit := GetNotepadEditHwnd()
    if (!hEdit)
        return 0

    EM_GETSEL := 0x00B0
    VarSetCapacity(selStart, 4, 0), VarSetCapacity(selEnd, 4, 0)
    DllCall("SendMessage", "ptr", hEdit, "uint", EM_GETSEL, "ptr", &selStart, "ptr", &selEnd)
    pos := NumGet(selStart, 0, "UInt")

    EM_LINEFROMCHAR := 0x00C9
    line := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINEFROMCHAR, "ptr", pos, "ptr", 0)
    EM_LINEINDEX := 0x00BB
    lineStart := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINEINDEX, "ptr", line, "ptr", 0)
    EM_LINELENGTH := 0x00C1
    lineLen := DllCall("SendMessage", "ptr", hEdit, "uint", EM_LINELENGTH, "ptr", pos, "ptr", 0)

    EM_GETLINE := 0x00C4
    VarSetCapacity(buf, (lineLen + 1) * 2, 0)
    NumPut(lineLen, buf, 0, "UShort")
    DllCall("SendMessage", "ptr", hEdit, "uint", EM_GETLINE, "ptr", line, "ptr", &buf)
    text := StrGet(&buf, lineLen, "UTF-16")

    idx := pos - lineStart

    if (idx <= 0) {
        Send, {Home}{Left}
        return 1
    }

    while (idx > 0 && !IsWordChar(SubStr(text, idx, 1)))
        idx--

    while (idx > 0 && IsWordChar(SubStr(text, idx, 1)))
        idx--

    newPos := lineStart + idx
    if (idx < lineLen && IsWordChar(SubStr(text, idx+1, 1)))
        newPos++

    EM_SETSEL := 0x00B1
    DllCall("SendMessage", "ptr", hEdit, "uint", EM_SETSEL, "ptr", newPos, "ptr", newPos)
    return 1
}