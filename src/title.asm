; SPDX-License-Identifier: MIT
bits 64
default rel

; BuildTitle is deliberately independent of WinAPI.
; RCX = UTF-16 path, EDX = nonzero when dirty, R8 = output buffer,
; R9D = output capacity in UTF-16 code units including the NUL.
; Returns the title length excluding the NUL, or -1 when the buffer is small.
global BuildTitle

section .rdata
title_prefix dw 'F','o','l','i','o',' ','-',' '

section .text
BuildTitle:
    push rsi
    push rdi
    push r11

    mov rsi, rcx
    xor r10d, r10d
.find_name:
    mov ax, [rsi]
    test ax, ax
    jz .name_found
    cmp ax, 005ch
    je .separator
    cmp ax, 002fh
    je .separator
    add rsi, 2
    jmp .find_name
.separator:
    lea r10, [rsi+2]
    add rsi, 2
    jmp .find_name
.name_found:
    test r10, r10
    jnz .have_basename
    mov r10, rcx

.have_basename:
    mov rsi, r10
    xor r11d, r11d
.count_name:
    mov ax, [rsi]
    test ax, ax
    jz .count_done
    inc r11d
    add rsi, 2
    jmp .count_name

.count_done:
    mov eax, r11d
    add eax, 8
    test edx, edx
    jz .length_ready
    inc eax
.length_ready:
    inc eax                         ; terminating UTF-16 NUL
    cmp eax, r9d
    ja .too_small

    mov rdi, r8
    test edx, edx
    jz .copy_prefix
    mov ax, '*'
    stosw
.copy_prefix:
    lea rsi, [rel title_prefix]
    mov ecx, 8
    rep movsw
    mov rsi, r10
    mov ecx, r11d
    rep movsw
    xor eax, eax
    stosw

    mov eax, r11d
    add eax, 8
    test edx, edx
    jz .return
    inc eax
.return:
    pop r11
    pop rdi
    pop rsi
    ret

.too_small:
    mov rax, -1
    pop r11
    pop rdi
    pop rsi
    ret
