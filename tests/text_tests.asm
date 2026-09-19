bits 64
default rel

extern ExitProcess
extern utf8_to_utf16
extern utf16_to_utf8

section .data
ascii_bytes db 'A','B','C'
accent_bytes db 'c','a','f',0c3h,0a9h
smile_bytes db 'A',0f0h,09fh,098h,080h
bad_cont db 0c3h,028h
truncated db 0e2h,082h
utf16_bad dw 0d800h
utf16_ascii dw 'A','B','C'
utf16_accent dw 'c','a','f',00e9h
utf16_smile dw 'A',0d83dh,0de00h

section .bss
align 16
wide_buf resw 32
byte_buf resb 64

section .text
global Start
Start:
    sub rsp, 28h
    mov r10d, 1

    ; ASCII UTF-8 -> UTF-16
    lea rcx, [ascii_bytes]
    mov edx, 3
    lea r8, [wide_buf]
    mov r9d, 32
    call utf8_to_utf16
    cmp rax, 3
    jne .fail
    cmp word [wide_buf], 'A'
    jne .fail
    cmp word [wide_buf+2], 'B'
    jne .fail
    cmp word [wide_buf+4], 'C'
    jne .fail

    ; UTF-16 -> UTF-8 round-trip for ASCII
    lea rcx, [wide_buf]
    mov edx, 3
    lea r8, [byte_buf]
    mov r9d, 64
    call utf16_to_utf8
    cmp rax, 3
    jne .fail
    cmp byte [byte_buf], 'A'
    jne .fail
    cmp byte [byte_buf+1], 'B'
    jne .fail
    cmp byte [byte_buf+2], 'C'
    jne .fail

    ; Two-byte UTF-8 character
    mov r10d, 21
    lea rcx, [accent_bytes]
    mov edx, 5
    lea r8, [wide_buf]
    mov r9d, 32
    call utf8_to_utf16
    cmp rax, 4
    jne .fail
    cmp word [wide_buf+6], 00e9h
    jne .fail
    mov r10d, 22
    lea rcx, [wide_buf]
    mov edx, 4
    lea r8, [byte_buf]
    mov r9d, 64
    call utf16_to_utf8
    cmp rax, 5
    jne .fail
    lea rsi, [accent_bytes]
    lea rdi, [byte_buf]
    mov ecx, 5
    repe cmpsb
    jne .fail

    ; Supplementary-plane character (surrogate pair)
    mov r10d, 3
    lea rcx, [smile_bytes]
    mov edx, 5
    lea r8, [wide_buf]
    mov r9d, 32
    call utf8_to_utf16
    cmp rax, 3
    jne .fail
    cmp word [wide_buf+2], 0d83dh
    jne .fail
    cmp word [wide_buf+4], 0de00h
    jne .fail
    lea rcx, [wide_buf]
    mov edx, 3
    lea r8, [byte_buf]
    mov r9d, 64
    call utf16_to_utf8
    cmp rax, 5
    jne .fail
    lea rsi, [smile_bytes]
    lea rdi, [byte_buf]
    mov ecx, 5
    repe cmpsb
    jne .fail

    ; Invalid UTF-8 sequences
    mov r10d, 4
    lea rcx, [bad_cont]
    mov edx, 2
    lea r8, [wide_buf]
    mov r9d, 32
    call utf8_to_utf16
    cmp rax, -1
    jne .fail
    lea rcx, [truncated]
    mov edx, 2
    lea r8, [wide_buf]
    mov r9d, 32
    call utf8_to_utf16
    cmp rax, -1
    jne .fail

    ; Invalid UTF-16 and capacity failure
    mov r10d, 5
    lea rcx, [utf16_bad]
    mov edx, 1
    lea r8, [byte_buf]
    mov r9d, 64
    call utf16_to_utf8
    cmp rax, -1
    jne .fail
    lea rcx, [accent_bytes]
    mov edx, 5
    lea r8, [wide_buf]
    mov r9d, 3
    call utf8_to_utf16
    cmp rax, -1
    jne .fail

    xor ecx, ecx
    call ExitProcess

.fail:
    mov ecx, r10d
    call ExitProcess
