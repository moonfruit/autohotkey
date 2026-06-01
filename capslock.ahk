SetCapsLockState "AlwaysOff"

; 通过 Moonlight 串流时，macOS「短按 CapsLock 切输入法」会把短按重放成
; 两次 CapsLock 事件，导致 Windows 端连发两次 Ctrl+Space（英→中→英 闪回）。
; 这里做去抖：距上次触发不足 250ms 的重复事件直接忽略。
lastFire := 0

CapsLock:: {
    global lastFire
    if (A_TickCount - lastFire > 250) {
        Send "^{Space}"
        lastFire := A_TickCount
    }
}
