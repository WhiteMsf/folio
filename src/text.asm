; SPDX-License-Identifier: MIT
bits 64
default rel

; Portable text boundary helpers.
; No WinAPI symbols or platform-specific data are referenced here.

section .text
global utf8_to_utf16
global utf16_to_utf8

; RAX = UTF-16 code-unit count, or -1 on invalid UTF-8/capacity failure.
; RCX = UTF-8 bytes, RDX = byte count, R8 = UTF-16 output, R9 = capacity.
utf8_to_utf16:
    push r12
    push r13
    push r14
    push r15
    mov r12, rcx
    mov r13, rdx
    mov r14, r8
    mov r15, r9
    xor eax, eax

.next:
    test r13, r13
    jz .done
    movzx ecx, byte [r12]
    cmp ecx, 80h
    jb .ascii
    cmp ecx, 0c2h
    jb .error
    cmp ecx, 0e0h
    jb .two
    cmp ecx, 0f0h
    jb .three
    cmp ecx, 0f5h
    jae .error
    cmp r13, 4
    jb .error
    movzx r8d, byte [r12+1]
    movzx r9d, byte [r12+2]
    movzx edx, byte [r12+3]
    mov r10d, r8d
    and r10d, 0c0h
    cmp r10d, 80h
    jne .error
    mov r10d, r9d
    and r10d, 0c0h
    cmp r10d, 80h
    jne .error
    and edx, 0c0h
    cmp edx, 80h
    jne .error
    movzx edx, byte [r12+3]
    cmp ecx, 0f0h
    jne .four_not_f0
    cmp r8d, 90h
    jb .error
.four_not_f0:
    cmp ecx, 0f4h
    jne .four_valid_range
    cmp r8d, 8fh
    ja .error
.four_valid_range:
    cmp r15, 2
    jb .error
    and ecx, 7
    shl ecx, 18
    and r8d, 3fh
    shl r8d, 12
    or ecx, r8d
    and r9d, 3fh
    shl r9d, 6
    or ecx, r9d
    and edx, 3fh
    or ecx, edx
    sub ecx, 10000h
    mov edx, ecx
    shr edx, 10
    add edx, 0d800h
    mov [r14], dx
    and ecx, 3ffh
    add ecx, 0dc00h
    mov [r14+2], cx
    add r12, 4
    sub r13, 4
    add r14, 4
    sub r15, 2
    add rax, 2
    jmp .next

.three:
    cmp r13, 3
    jb .error
    movzx r8d, byte [r12+1]
    movzx r9d, byte [r12+2]
    mov edx, r8d
    and edx, 0c0h
    cmp edx, 80h
    jne .error
    mov edx, r9d
    and edx, 0c0h
    cmp edx, 80h
    jne .error
    cmp ecx, 0e0h
    jne .three_not_e0
    cmp r8d, 0a0h
    jb .error
.three_not_e0:
    cmp ecx, 0edh
    jne .three_valid
    cmp r8d, 0a0h
    jae .error
.three_valid:
    cmp r15, 1
    jb .error
    and ecx, 0fh
    shl ecx, 12
    and r8d, 3fh
    shl r8d, 6
    or ecx, r8d
    and r9d, 3fh
    or ecx, r9d
    mov [r14], cx
    add r12, 3
    sub r13, 3
    add r14, 2
    dec r15
    inc rax
    jmp .next

.two:
    cmp r13, 2
    jb .error
    movzx r8d, byte [r12+1]
    mov edx, r8d
    and edx, 0c0h
    cmp edx, 80h
    jne .error
    cmp r15, 1
    jb .error
    and ecx, 1fh
    shl ecx, 6
    and r8d, 3fh
    or ecx, r8d
    mov [r14], cx
    add r12, 2
    sub r13, 2
    add r14, 2
    dec r15
    inc rax
    jmp .next

.ascii:
    cmp r15, 1
    jb .error
    mov [r14], cx
    inc r12
    dec r13
    add r14, 2
    dec r15
    inc rax
    jmp .next

.error:
    pop r15
    pop r14
    pop r13
    pop r12
    mov rax, -1
    ret

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    ret

; RAX = UTF-8 byte count, or -1 on invalid UTF-16/capacity failure.
; RCX = UTF-16 code units, RDX = unit count, R8 = UTF-8 output, R9 = capacity.
utf16_to_utf8:
    push r12
    push r13
    push r14
    push r15
    mov r12, rcx
    mov r13, rdx
    mov r14, r8
    mov r15, r9
    xor eax, eax

.u_next:
    test r13, r13
    jz .u_done
    movzx ecx, word [r12]
    cmp ecx, 0d800h
    jb .u_bmp
    cmp ecx, 0dbffh
    jbe .u_high
    cmp ecx, 0e000h
    jb .u_error

.u_bmp:
    cmp ecx, 80h
    jb .u_one
    cmp ecx, 800h
    jb .u_two
    cmp r15, 3
    jb .u_error
    mov edx, ecx
    shr edx, 12
    or dl, 0e0h
    mov [r14], dl
    mov edx, ecx
    shr edx, 6
    and dl, 3fh
    or dl, 80h
    mov [r14+1], dl
    mov edx, ecx
    and dl, 3fh
    or dl, 80h
    mov [r14+2], dl
    add r12, 2
    dec r13
    add r14, 3
    sub r15, 3
    add rax, 3
    jmp .u_next

.u_two:
    cmp r15, 2
    jb .u_error
    mov edx, ecx
    shr edx, 6
    or dl, 0c0h
    mov [r14], dl
    mov edx, ecx
    and dl, 3fh
    or dl, 80h
    mov [r14+1], dl
    add r12, 2
    dec r13
    add r14, 2
    sub r15, 2
    add rax, 2
    jmp .u_next

.u_one:
    cmp r15, 1
    jb .u_error
    mov [r14], cl
    add r12, 2
    dec r13
    inc r14
    dec r15
    inc rax
    jmp .u_next

.u_high:
    cmp r13, 2
    jb .u_error
    movzx edx, word [r12+2]
    cmp edx, 0dc00h
    jb .u_error
    cmp edx, 0dfffh
    ja .u_error
    cmp r15, 4
    jb .u_error
    sub ecx, 0d800h
    shl ecx, 10
    sub edx, 0dc00h
    add ecx, edx
    add ecx, 10000h
    mov edx, ecx
    shr edx, 18
    or dl, 0f0h
    mov [r14], dl
    mov edx, ecx
    shr edx, 12
    and dl, 3fh
    or dl, 80h
    mov [r14+1], dl
    mov edx, ecx
    shr edx, 6
    and dl, 3fh
    or dl, 80h
    mov [r14+2], dl
    mov edx, ecx
    and dl, 3fh
    or dl, 80h
    mov [r14+3], dl
    add r12, 4
    sub r13, 2
    add r14, 4
    sub r15, 4
    add rax, 4
    jmp .u_next

.u_error:
    pop r15
    pop r14
    pop r13
    pop r12
    mov rax, -1
    ret

.u_done:
    pop r15
    pop r14
    pop r13
    pop r12
    ret
