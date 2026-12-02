.386
.model flat, stdcall
option casemap:none

includelib kernel32.lib

GetStdHandle PROTO :DWORD
WriteConsoleA PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
ReadConsoleA PROTO :DWORD, :DWORD, :DWORD, :DWORD, :DWORD
GetTickCount PROTO
ExitProcess PROTO :DWORD

STD_INPUT_HANDLE  EQU -10
STD_OUTPUT_HANDLE EQU -11

.data
    hIn          DWORD ?
    hOut         DWORD ?
    writtenCnt   DWORD ?
    readCnt      DWORD ?

    inputBuf     BYTE 32 DUP(0)
    outNumBuf    BYTE 16 DUP(0)

    answerNum    DWORD ?         ; 1~100 랜덤 정답
    maxChance    DWORD 10        ; 최대 기회 10번
    tryCount     DWORD 0         ; 시도한 횟수

    strBanner    BYTE "===============================", 13, 10
                 BYTE "   UP & DOWN GAME (1 ~ 100)   ", 13, 10
                 BYTE "===============================", 13, 10, 0
    strLeft      BYTE "Left tries : ", 0
    strPrompt    BYTE "Guess (1~100): ", 0
    strUp        BYTE ">> UP! ", 13, 10, 0
    strDown      BYTE ">> DOWN! ", 13, 10, 0
    strClear     BYTE 13, 10, ">>!! Win !! ", 13, 10, 0
    strFail      BYTE 13, 10, ">> GAME OVER! Answer was ", 0
    strCrlf      BYTE 13, 10, 0

.code
main PROC
    ; 표준 입출력 핸들 초기화
    push STD_OUTPUT_HANDLE
    call GetStdHandle
    mov hOut, eax

    push STD_INPUT_HANDLE
    call GetStdHandle
    mov hIn, eax

    ; 1~100 랜덤 정답 생성
    call MakeRandomAnswer
    mov answerNum, eax

    ; 시작 화면 출력
    mov eax, OFFSET strBanner
    call PutText

NextTurn:
    ; 기회가 남아 있는지 검사 (tryCount >= maxChance 이면 종료)
    mov eax, tryCount
    cmp eax, maxChance
    jae GameOver

    ; 남은 기회 출력
    mov eax, OFFSET strLeft
    call PutText

    mov eax, maxChance
    sub eax, tryCount
    call PutNumber

    mov eax, OFFSET strCrlf
    call PutText

    ; 사용자 입력 받기 (EAX = 입력한 숫자)
    inc tryCount
    mov eax, OFFSET strPrompt
    call PutText
    call GetNumber

    ; 입력값(EAX)과 정답(answerNum) 비교
    cmp eax, answerNum
    je GameClear
    jl SayUp
    jmp SayDown

SayUp:
    mov eax, OFFSET strUp
    call PutText
    jmp NextTurn

SayDown:
    mov eax, OFFSET strDown
    call PutText
    jmp NextTurn

GameClear:
    mov eax, OFFSET strClear
    call PutText
    jmp ExitProgram

GameOver:
    mov eax, OFFSET strFail
    call PutText

    mov eax, answerNum
    call PutNumber

    mov eax, OFFSET strCrlf
    call PutText

ExitProgram:
    push 0
    call ExitProcess
main ENDP

; ------------------------------------------------
; 1 ~ 100 사이 난수 생성 -> EAX 반환
; ------------------------------------------------
MakeRandomAnswer PROC
    push ebx
    push ecx
    push edx

    call GetTickCount
    imul eax, eax, 1103515245
    add eax, 12345

    xor edx, edx
    mov ecx, 100
    div ecx          ; EDX = 0 ~ 99

    inc edx          ; EDX = 1 ~ 100
    mov eax, edx

    pop edx
    pop ecx
    pop ebx
    ret
MakeRandomAnswer ENDP

; ------------------------------------------------
; EAX가 가리키는 널 종료 문자열 출력
; ------------------------------------------------
PutText PROC
    push ebx
    push ecx
    push edx
    push esi

    mov esi, eax
    xor ecx, ecx
@@Scan:
    cmp BYTE PTR [esi + ecx], 0
    je @@Send
    inc ecx
    jmp @@Scan

@@Send:
    push 0
    push OFFSET writtenCnt
    push ecx
    push esi
    push hOut
    call WriteConsoleA

    pop esi
    pop edx
    pop ecx
    pop ebx
    ret
PutText ENDP

; ------------------------------------------------
; EAX의 양의 정수를 10진수 문자열로 출력
; ------------------------------------------------
PutNumber PROC
    push eax
    push ebx
    push ecx
    push edx
    push edi

    mov edi, OFFSET outNumBuf + 15
    mov BYTE PTR [edi], 0
    mov ebx, 10

    cmp eax, 0
    jne @@LoopDiv
    dec edi
    mov BYTE PTR [edi], '0'
    jmp @@Print

@@LoopDiv:
    cmp eax, 0
    je @@Print
    xor edx, edx
    div ebx
    add dl, '0'
    dec edi
    mov [edi], dl
    jmp @@LoopDiv

@@Print:
    mov eax, edi
    call PutText

    pop edi
    pop edx
    pop ecx
    pop ebx
    pop eax
    ret
PutNumber ENDP

; ------------------------------------------------
; 콘솔에서 정수 하나 입력 -> EAX 반환
; ------------------------------------------------
GetNumber PROC
    push ebx
    push ecx
    push edx
    push esi

    push 0
    push OFFSET readCnt
    push 30
    push OFFSET inputBuf
    push hIn
    call ReadConsoleA

    mov esi, OFFSET inputBuf
    xor eax, eax

@@FindDigit:
    mov bl, [esi]
    cmp bl, 0
    je @@Finish
    cmp bl, '0'
    jb @@Skip
    cmp bl, '9'
    ja @@Skip
    jmp @@ReadDigits
@@Skip:
    inc esi
    jmp @@FindDigit

@@ReadDigits:
    mov bl, [esi]
    cmp bl, '0'
    jb @@Finish
    cmp bl, '9'
    ja @@Finish

    sub bl, '0'
    movzx edx, bl
    imul eax, eax, 10
    add eax, edx

    inc esi
    jmp @@ReadDigits

@@Finish:
    pop esi
    pop edx
    pop ecx
    pop ebx
    ret
GetNumber ENDP

END main    