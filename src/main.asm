bits 64
default rel

%define CS_HREDRAW              0002h
%define CS_VREDRAW              0001h
%define WS_CHILD                40000000h
%define WS_VISIBLE              10000000h
%define WS_VSCROLL              00200000h
%define WS_HSCROLL              00100000h
%define WS_TABSTOP              00010000h
%define WS_OVERLAPPEDWINDOW     00cf0000h
%define WS_EX_CLIENTEDGE        00000200h
%define ES_MULTILINE            0004h
%define ES_AUTOVSCROLL          0040h
%define ES_AUTOHSCROLL          0080h
%define ES_NOHIDESEL            0100h
%define SW_SHOWNORMAL           1
%define WM_CREATE               0001h
%define WM_DESTROY              0002h
%define WM_SIZE                 0005h
%define WM_CLOSE                0010h
%define WM_COMMAND              0111h
%define EN_CHANGE               0300h
%define MF_STRING               0000h
%define IDM_NEW                 1001
%define IDM_OPEN                1002
%define IDM_SAVE                1003
%define IDM_SAVE_AS             1004
%define IDM_EXIT                1005
%define IDC_EDIT                2001
%define MB_YESNO                0004h
%define MB_ICONWARNING          0030h
%define IDYES                   6

extern ExitProcess
extern GetModuleHandleW
extern GetLastError
extern RegisterClassExW
extern LoadCursorW
extern CreateMenu
extern AppendMenuW
extern CreateWindowExW
extern ShowWindow
extern UpdateWindow
extern GetMessageW
extern TranslateMessage
extern DispatchMessageW
extern DefWindowProcW
extern SetWindowTextW
extern MoveWindow
extern SetFocus
extern DestroyWindow
extern PostQuitMessage
extern MessageBoxW

section .data
class_name      dw 'M','S','F','N','o','t','e','p','a','d',0
edit_class      dw 'E','D','I','T',0
window_title    dw 'M','S','F',' ','N','o','t','e','p','a','d',0
title_clean     dw 'M','S','F',' ','N','o','t','e','p','a','d',0
title_dirty     dw '*','M','S','F',' ','N','o','t','e','p','a','d',0
empty_text      dw 0
new_label       dw '&','N','e','w',0
open_label      dw '&','O','p','e','n',0
save_label      dw '&','S','a','v','e',0
save_as_label   dw 'S','a','v','e',' ','&','A','s',0
exit_label      dw 'E','&','x','i','t',0
confirm_text    dw 'U','n','s','a','v','e','d',' ','c','h','a','n','g','e','s',' ','w','i','l','l',' ','b','e',' ','l','o','s','t','.',0
error_caption   dw 'M','S','F',' ','N','o','t','e','p','a','d',0

section .bss
align 8
wndclass        resb 80
h_instance      resq 1
h_main          resq 1
h_edit          resq 1
dirty           resd 1

section .text
global Start

Start:
    sub rsp, 88h
    xor ecx, ecx
    call GetModuleHandleW
    mov r12, rax
    mov [h_instance], rax

    mov dword [wndclass], 80
    mov dword [wndclass+4], CS_HREDRAW | CS_VREDRAW
    lea rax, [rel WndProc]
    mov [wndclass+8], rax
    mov qword [wndclass+24], r12
    mov qword [wndclass+48], 6
    lea rax, [rel class_name]
    mov [wndclass+64], rax
    xor ecx, ecx
    mov edx, 32512
    call LoadCursorW
    mov [wndclass+40], rax
    lea rcx, [rel wndclass]
    call RegisterClassExW
    test ax, ax
    jz .exit_register_fail

    call CreateMenu
    mov r13, rax
    mov rcx, r13
    xor edx, edx
    mov r8d, IDM_NEW
    lea r9, [rel new_label]
    call AppendMenuW
    mov rcx, r13
    xor edx, edx
    mov r8d, IDM_OPEN
    lea r9, [rel open_label]
    call AppendMenuW
    mov rcx, r13
    xor edx, edx
    mov r8d, IDM_SAVE
    lea r9, [rel save_label]
    call AppendMenuW
    mov rcx, r13
    xor edx, edx
    mov r8d, IDM_SAVE_AS
    lea r9, [rel save_as_label]
    call AppendMenuW
    mov rcx, r13
    xor edx, edx
    mov r8d, IDM_EXIT
    lea r9, [rel exit_label]
    call AppendMenuW

    xor ecx, ecx
    lea rdx, [rel class_name]
    lea r8, [rel window_title]
    mov r9d, WS_OVERLAPPEDWINDOW | WS_VISIBLE
    mov qword [rsp+20h], 100
    mov qword [rsp+28h], 100
    mov qword [rsp+30h], 900
    mov qword [rsp+38h], 650
    xor eax, eax
    mov [rsp+40h], rax
    mov [rsp+48h], r13
    mov [rsp+50h], r12
    mov [rsp+58h], rax
    call CreateWindowExW
    test rax, rax
    jz .exit_create_fail
    mov [h_main], rax
    mov rcx, rax
    mov edx, SW_SHOWNORMAL
    call ShowWindow
    mov rcx, [h_main]
    call UpdateWindow

    lea r12, [rsp+20h]
.message_loop:
    mov rcx, r12
    xor edx, edx
    xor r8d, r8d
    xor r9d, r9d
    call GetMessageW
    cmp eax, -1
    je .exit_message_fail
    test eax, eax
    jz .exit
    mov rcx, r12
    call TranslateMessage
    mov rcx, r12
    call DispatchMessageW
    jmp .message_loop

.exit:
    xor ecx, ecx
    call ExitProcess
.exit_register_fail:
    mov ecx, 2
    call ExitProcess
.exit_create_fail:
    call GetLastError
    mov ecx, eax
    call ExitProcess
.exit_message_fail:
    mov ecx, 4
    call ExitProcess

WndProc:
    sub rsp, 0a8h
    mov [rsp+80h], rcx
    mov [rsp+88h], rdx
    mov [rsp+90h], r8
    mov [rsp+98h], r9
    mov [h_main], rcx
    cmp edx, WM_CREATE
    je .create
    cmp edx, WM_SIZE
    je .size
    cmp edx, WM_COMMAND
    je .command
    cmp edx, WM_CLOSE
    je .close
    cmp edx, WM_DESTROY
    je .destroy
    jmp .default

.create:
    mov rcx, WS_EX_CLIENTEDGE
    lea rdx, [rel edit_class]
    lea r8, [rel empty_text]
    mov r9d, WS_CHILD | WS_VISIBLE | WS_VSCROLL | WS_HSCROLL | WS_TABSTOP | ES_MULTILINE | ES_AUTOVSCROLL | ES_AUTOHSCROLL | ES_NOHIDESEL
    mov qword [rsp+20h], 0
    mov qword [rsp+28h], 0
    mov qword [rsp+30h], 0
    mov qword [rsp+38h], 0
    mov rax, [rsp+80h]
    mov [rsp+40h], rax
    mov qword [rsp+48h], IDC_EDIT
    mov rax, [h_instance]
    mov [rsp+50h], rax
    mov qword [rsp+58h], 0
    call CreateWindowExW
    mov [h_edit], rax
    mov rcx, rax
    call SetFocus
    xor eax, eax
    jmp .return

.size:
    mov r10, [rsp+98h]
    mov rcx, [h_edit]
    xor edx, edx
    mov r8d, r10d
    and r8d, 0ffffh
    mov r9d, r10d
    shr r9d, 16
    mov qword [rsp+20h], 1
    call MoveWindow
    xor eax, eax
    jmp .return

.command:
    mov r10, [rsp+90h]
    mov eax, r10d
    and eax, 0ffffh
    cmp eax, IDC_EDIT
    jne .command_menu
    mov eax, r10d
    shr eax, 16
    cmp eax, EN_CHANGE
    jne .command_done
    mov dword [dirty], 1
    call UpdateTitle
    jmp .command_done

.command_menu:
    cmp eax, IDM_NEW
    je .new_document
    cmp eax, IDM_EXIT
    je .close
.command_done:
    xor eax, eax
    jmp .return

.new_document:
    call ConfirmDiscard
    test eax, eax
    jz .command_done
    mov rcx, [h_edit]
    lea rdx, [rel empty_text]
    call SetWindowTextW
    mov dword [dirty], 0
    call UpdateTitle
    jmp .command_done

.close:
    call ConfirmDiscard
    test eax, eax
    jz .command_done
    mov rcx, [rsp+80h]
    call DestroyWindow
    xor eax, eax
    jmp .return

.destroy:
    xor ecx, ecx
    call PostQuitMessage
    xor eax, eax
    jmp .return

.default:
    mov rcx, [rsp+80h]
    mov rdx, [rsp+88h]
    mov r8, [rsp+90h]
    mov r9, [rsp+98h]
    call DefWindowProcW

.return:
    add rsp, 0a8h
    ret

ConfirmDiscard:
    cmp dword [dirty], 0
    je .yes
    sub rsp, 28h
    mov rcx, [h_main]
    lea rdx, [rel confirm_text]
    lea r8, [rel error_caption]
    mov r9d, MB_YESNO | MB_ICONWARNING
    call MessageBoxW
    add rsp, 28h
    cmp eax, IDYES
    jne .no
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

UpdateTitle:
    sub rsp, 28h
    mov rcx, [h_main]
    cmp dword [dirty], 0
    jne .dirty_title
    lea rdx, [rel title_clean]
    jmp .set
.dirty_title:
    lea rdx, [rel title_dirty]
.set:
    call SetWindowTextW
    add rsp, 28h
    ret
