bits 64
default rel

extern ExitProcess

section .text
global Start
Start:
    sub rsp, 28h
    xor ecx, ecx
    call ExitProcess
    add rsp, 28h
    ret
