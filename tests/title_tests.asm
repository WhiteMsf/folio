bits 64
default rel

extern ExitProcess
extern BuildTitle

section .data
relative_path dw 'h','e','l','l','o','.','t','x','t',0
relative_expected dw 'M','S','F',' ','N','o','t','e','p','a','d',' ','-',' ','h','e','l','l','o','.','t','x','t',0

absolute_unicode_path dw 'D',':',005ch,'f','i','x','t','u','r','e','s',005ch,'c','a','f',00e9h,' ',0d83dh,0de00h,'.','t','x','t',0
absolute_unicode_expected dw '*','M','S','F',' ','N','o','t','e','p','a','d',' ','-',' ','c','a','f',00e9h,' ',0d83dh,0de00h,'.','t','x','t',0

slash_path dw 'C',':',002fh,'t','m','p',002fh,'s','l','a','s','h','.','t','x','t',0
slash_expected dw 'M','S','F',' ','N','o','t','e','p','a','d',' ','-',' ','s','l','a','s','h','.','t','x','t',0

section .bss
align 16
title_buffer resw 1100

section .text
global Start
Start:
    sub rsp, 28h

    lea rcx, [relative_path]
    xor edx, edx
    lea r8, [title_buffer]
    mov r9d, 1100
    call BuildTitle
    mov r10d, 11
    cmp eax, 23
    jne .fail
    lea rsi, [title_buffer]
    lea rdi, [relative_expected]
    mov ecx, 24
    repe cmpsw
    jne .fail

    lea rcx, [absolute_unicode_path]
    mov edx, 1
    lea r8, [title_buffer]
    mov r9d, 1100
    call BuildTitle
    mov r10d, 121
    cmp eax, 26
    jne .fail
    mov r10d, 122
    lea rsi, [title_buffer]
    lea rdi, [absolute_unicode_expected]
    mov ecx, 27
    repe cmpsw
    jne .fail

    lea rcx, [slash_path]
    xor edx, edx
    lea r8, [title_buffer]
    mov r9d, 1100
    call BuildTitle
    mov r10d, 131
    cmp eax, 23
    jne .fail
    mov r10d, 132
    lea rsi, [title_buffer]
    lea rdi, [slash_expected]
    mov ecx, 24
    repe cmpsw
    jne .fail

    lea rcx, [absolute_unicode_path]
    xor edx, edx
    lea r8, [title_buffer]
    mov r9d, 25
    call BuildTitle
    mov r10d, 14
    cmp rax, -1
    jne .fail

    xor ecx, ecx
    call ExitProcess

.fail:
    mov ecx, r10d
    call ExitProcess
