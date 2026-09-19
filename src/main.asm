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
%define WS_BORDER               00800000h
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
%define IDC_PROMPT_PATH         3001
%define IDC_PROMPT_OK           3002
%define IDC_PROMPT_CANCEL       3003
%define WS_POPUP_CAPTION        10c80000h
%define GENERIC_READ            80000000h
%define GENERIC_WRITE           40000000h
%define FILE_SHARE_READ         00000001h
%define FILE_SHARE_WRITE        00000002h
%define OPEN_EXISTING           3
%define CREATE_ALWAYS           2
%define FILE_ATTRIBUTE_NORMAL   80h
%define MOVEFILE_REPLACE_EXISTING 1
%define MOVEFILE_WRITE_THROUGH  8
%define MB_OK                   0
%define MB_ICONERROR            10h
%define MB_YESNO                0004h
%define MB_ICONWARNING          0030h
%define IDYES                   6

extern ExitProcess
extern GetModuleHandleW
extern GetLastError
extern GetProcessHeap
extern HeapAlloc
extern HeapFree
extern CreateFileW
extern GetFileSizeEx
extern ReadFile
extern WriteFile
extern FlushFileBuffers
extern CloseHandle
extern MoveFileExW
extern DeleteFileW
extern GetTempFileNameW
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
extern EnableWindow
extern GetClientRect
extern GetWindowTextLengthW
extern GetWindowTextW
extern utf8_to_utf16
extern utf16_to_utf8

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
prompt_class    dw 'M','S','F','P','a','t','h',0
button_class    dw 'B','U','T','T','O','N',0
open_prompt     dw 'O','p','e','n',' ','f','i','l','e',0
save_prompt     dw 'S','a','v','e',' ','f','i','l','e',0
ok_label        dw 'O','K',0
cancel_label    dw 'C','a','n','c','e','l',0
temp_prefix     dw 'M','S','F',0
title_prefix    dw 'M','S','F',' ','N','o','t','e','p','a','d',' ','-',' ',0
operation_error dw 'T','h','e',' ','f','i','l','e',' ','o','p','e','r','a','t','i','o','n',' ','f','a','i','l','e','d','.',0
invalid_utf8    dw 'T','h','e',' ','f','i','l','e',' ','i','s',' ','n','o','t',' ','v','a','l','i','d',' ','U','T','F','-','8','.',0

section .bss
align 8
wndclass        resb 80
h_instance      resq 1
h_main          resq 1
h_edit          resq 1
dirty           resd 1
h_prompt        resq 1
h_prompt_edit   resq 1
prompt_mode     resd 1
prompt_active   resd 1
prompt_result   resd 1
file_size       resq 1
bytes_done      resd 1
current_path    resw 1024
previous_path   resw 1024
path_buffer     resw 1024
temp_directory  resw 1024
temp_path       resw 1024
title_buffer    resw 1100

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
    lea rax, [rel PromptProc]
    mov [wndclass+8], rax
    lea rax, [rel prompt_class]
    mov [wndclass+64], rax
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
    mov rcx, [h_edit]
    test rcx, rcx
    jz .message_loop_setup
    call SetFocus
.message_loop_setup:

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
    test rax, rax
    jz .create_return
    ; WM_SIZE may have run before h_edit was published. Apply the initial
    ; client rectangle explicitly after CreateWindowExW returns.
    mov rcx, [rsp+80h]
    lea rdx, [rsp+60h]
    call GetClientRect
    test eax, eax
    jz .focus_edit
    mov rcx, [h_edit]
    xor edx, edx
    xor r8d, r8d
    mov r9d, [rsp+68h]
    mov eax, [rsp+6ch]
    mov [rsp+20h], eax
    mov qword [rsp+28h], 1
    call MoveWindow
.focus_edit:
    mov rcx, [h_edit]
    call SetFocus
.create_return:
    xor eax, eax
    jmp .return

.size:
    ; MoveWindow has six parameters: hWnd, X, Y, width, height, repaint.
    mov r10, [rsp+98h]
    mov rcx, [h_edit]
    xor edx, edx
    xor r8d, r8d
    mov r9d, r10d
    and r9d, 0ffffh
    mov eax, r10d
    shr eax, 16
    mov [rsp+20h], eax
    mov qword [rsp+28h], 1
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
    cmp eax, IDM_OPEN
    je .open_document
    cmp eax, IDM_SAVE
    je .save_document
    cmp eax, IDM_SAVE_AS
    je .save_as_document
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
    mov word [current_path], 0
    mov dword [dirty], 0
    call UpdateTitle
    jmp .command_done

.open_document:
    call ConfirmDiscard
    test eax, eax
    jz .command_done
    mov ecx, 1
    call ShowPathPrompt
    jmp .command_done

.save_document:
    cmp word [current_path], 0
    jne .save_existing
    mov ecx, 2
    call ShowPathPrompt
    jmp .command_done
.save_existing:
    call SavePath
    test eax, eax
    jz .command_done
    mov dword [dirty], 0
    call UpdateTitle
    jmp .command_done

.save_as_document:
    mov ecx, 2
    call ShowPathPrompt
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
    push rsi
    push rdi
    sub rsp, 28h
    mov rcx, [h_main]
    cmp word [current_path], 0
    je .simple_title
    lea rdi, [rel title_buffer]
    cmp dword [dirty], 0
    je .copy_prefix
    mov ax, '*'
    stosw
.copy_prefix:
    lea rsi, [rel title_prefix]
.prefix_loop:
    lodsw
    stosw
    test ax, ax
    jnz .prefix_loop
    dec rdi
    lea rsi, [rel current_path]
    xor r10d, r10d
.find_name:
    mov ax, [rsi]
    test ax, ax
    jz .name_found
    cmp ax, '\\'
    je .slash_found
    cmp ax, '/'
    je .slash_found
    add rsi, 2
    jmp .find_name
.slash_found:
    lea r10, [rsi+2]
    add rsi, 2
    jmp .find_name
.name_found:
    test r10, r10
    jz .use_full_path
    mov rsi, r10
.use_full_path:
.name_loop:
    lodsw
    stosw
    test ax, ax
    jnz .name_loop
    lea rdx, [rel title_buffer]
    call SetWindowTextW
    jmp .title_done
.simple_title:
    cmp dword [dirty], 0
    jne .dirty_simple
    lea rdx, [rel title_clean]
    jmp .set_simple
.dirty_simple:
    lea rdx, [rel title_dirty]
.set_simple:
    call SetWindowTextW
.title_done:
    add rsp, 28h
    pop rdi
    pop rsi
    ret

; RCX = 1 for open, 2 for save-as. Completion continues asynchronously.
ShowPathPrompt:
    mov [prompt_mode], ecx
    mov dword [prompt_active], 1
    mov dword [prompt_result], 0
    mov word [path_buffer], 0
    ; Entry from WndProc is 8 mod 16. Reserve 68h so API calls see 0 mod 16.
    ; The 20h shadow space occupies [rsp..rsp+1fh]; CreateWindowExW's
    ; stack arguments occupy [rsp+20h..rsp+58h]. No MSG is stored here.
    sub rsp, 68h
    mov rcx, [h_main]
    xor edx, edx
    call EnableWindow
    cmp dword [prompt_mode], 1
    jne .save_title
    lea r8, [rel open_prompt]
    jmp .create_prompt
.save_title:
    lea r8, [rel save_prompt]
.create_prompt:
    mov rcx, 0
    lea rdx, [rel prompt_class]
    mov r9d, WS_POPUP_CAPTION
    mov qword [rsp+20h], 200
    mov qword [rsp+28h], 200
    mov qword [rsp+30h], 540
    mov qword [rsp+38h], 130
    mov rax, [h_main]
    mov [rsp+40h], rax
    mov qword [rsp+48h], 0
    mov rax, [h_instance]
    mov [rsp+50h], rax
    mov qword [rsp+58h], 0
    call CreateWindowExW
    mov [h_prompt], rax
    test rax, rax
    jz .prompt_failed
    mov rcx, rax
    mov edx, 1
    call ShowWindow
    mov rcx, [h_prompt_edit]
    call SetFocus
    xor eax, eax
    add rsp, 68h
    ret
.prompt_failed:
    mov dword [prompt_active], 0
    mov rcx, [h_main]
    mov edx, 1
    call EnableWindow
    xor eax, eax
    add rsp, 68h
    ret

; Prompt window callback. It owns one path edit and two buttons.
; Entry RSP is 8 mod 16; sub 0a8h makes API-call RSP 0 mod 16.
; The saved callback arguments occupy [rsp+80h..rsp+9fh], inside the frame;
; no MSG is allocated in this callback.
PromptProc:
    sub rsp, 0a8h
    mov [rsp+80h], rcx
    mov [rsp+88h], rdx
    mov [rsp+90h], r8
    mov [rsp+98h], r9
    cmp edx, WM_CREATE
    je .prompt_create
    cmp edx, WM_COMMAND
    je .prompt_command
    cmp edx, WM_CLOSE
    je .prompt_cancel
    jmp .prompt_default
.prompt_create:
    mov rcx, 0
    lea rdx, [rel edit_class]
    lea r8, [rel empty_text]
    mov r9d, WS_CHILD | WS_VISIBLE | WS_BORDER | WS_TABSTOP | ES_AUTOHSCROLL
    mov qword [rsp+20h], 10
    mov qword [rsp+28h], 10
    mov qword [rsp+30h], 500
    mov qword [rsp+38h], 24
    mov rax, [rsp+80h]
    mov [rsp+40h], rax
    mov qword [rsp+48h], IDC_PROMPT_PATH
    mov rax, [h_instance]
    mov [rsp+50h], rax
    mov qword [rsp+58h], 0
    call CreateWindowExW
    mov [h_prompt_edit], rax
    mov rcx, [rsp+80h]
    call SetFocus
    mov rcx, 0
    lea rdx, [rel button_class]
    lea r8, [rel ok_label]
    mov r9d, WS_CHILD | WS_VISIBLE | WS_TABSTOP
    mov qword [rsp+20h], 330
    mov qword [rsp+28h], 50
    mov qword [rsp+30h], 75
    mov qword [rsp+38h], 28
    mov rax, [rsp+80h]
    mov [rsp+40h], rax
    mov qword [rsp+48h], IDC_PROMPT_OK
    mov rax, [h_instance]
    mov [rsp+50h], rax
    mov qword [rsp+58h], 0
    call CreateWindowExW
    mov rcx, 0
    lea rdx, [rel button_class]
    lea r8, [rel cancel_label]
    mov r9d, WS_CHILD | WS_VISIBLE | WS_TABSTOP
    mov qword [rsp+20h], 420
    mov qword [rsp+28h], 50
    mov qword [rsp+30h], 75
    mov qword [rsp+38h], 28
    mov rax, [rsp+80h]
    mov [rsp+40h], rax
    mov qword [rsp+48h], IDC_PROMPT_CANCEL
    mov rax, [h_instance]
    mov [rsp+50h], rax
    mov qword [rsp+58h], 0
    call CreateWindowExW
    xor eax, eax
    jmp .prompt_return
.prompt_command:
    mov r10, [rsp+90h]
    mov eax, r10d
    and eax, 0ffffh
    cmp eax, IDC_PROMPT_OK
    je .prompt_accept
    cmp eax, IDC_PROMPT_CANCEL
    je .prompt_cancel
    jmp .prompt_return
.prompt_accept:
    mov word [path_buffer], 0
    mov rcx, [h_prompt_edit]
    lea rdx, [rel path_buffer]
    mov r8d, 1024
    call GetWindowTextW
    cmp word [path_buffer], 0
    je .prompt_return
    mov dword [prompt_result], 1
    mov dword [prompt_active], 0
    mov rcx, [h_prompt]
    call DestroyWindow
    call CompletePrompt
    xor eax, eax
    jmp .prompt_return
.prompt_cancel:
    mov dword [prompt_result], 0
    mov dword [prompt_active], 0
    mov rcx, [h_prompt]
    test rcx, rcx
    jz .prompt_cancel_reenable
    call DestroyWindow
.prompt_cancel_reenable:
    call ReenableMain
    xor eax, eax
    jmp .prompt_return
.prompt_default:
    mov rcx, [rsp+80h]
    mov rdx, [rsp+88h]
    mov r8, [rsp+90h]
    mov r9, [rsp+98h]
    call DefWindowProcW
    jmp .prompt_return
.prompt_return:
    add rsp, 0a8h
    ret

ReenableMain:
    sub rsp, 28h
    mov rcx, [h_main]
    mov edx, 1
    call EnableWindow
    mov rcx, [h_edit]
    call SetFocus
    add rsp, 28h
    ret

CompletePrompt:
    ; Called from PromptProc with RSP=8 mod 16. Keep nested WinAPI calls aligned.
    sub rsp, 8
    call ReenableMain
    cmp dword [prompt_mode], 1
    jne .complete_save
    call OpenPath
    test eax, eax
    jz .complete_done
    mov dword [dirty], 0
    call UpdateTitle
    jmp .complete_done
.complete_save:
    call PreserveCurrentPath
    call CopyPath
    call SavePath
    test eax, eax
    jnz .save_prompt_success
    call RestorePreviousPath
    call UpdateTitle
    jmp .complete_done
.save_prompt_success:
    mov dword [dirty], 0
    call UpdateTitle
.complete_done:
    add rsp, 8
    ret

ReportError:
    sub rsp, 28h
    mov rcx, [h_main]
    lea rdx, [rel operation_error]
    lea r8, [rel error_caption]
    mov r9d, MB_OK | MB_ICONERROR
    call MessageBoxW
    add rsp, 28h
    ret

ReportInvalidUtf8:
    sub rsp, 28h
    mov rcx, [h_main]
    lea rdx, [rel invalid_utf8]
    lea r8, [rel error_caption]
    mov r9d, MB_OK | MB_ICONERROR
    call MessageBoxW
    add rsp, 28h
    ret

CopyPath:
    push rsi
    push rdi
    lea rsi, [rel path_buffer]
    lea rdi, [rel current_path]
.copy_path_loop:
    mov ax, [rsi]
    mov [rdi], ax
    add rsi, 2
    add rdi, 2
    test ax, ax
    jnz .copy_path_loop
    pop rdi
    pop rsi
    ret

PreserveCurrentPath:
    push rsi
    push rdi
    lea rsi, [rel current_path]
    lea rdi, [rel previous_path]
.preserve_path_loop:
    mov ax, [rsi]
    mov [rdi], ax
    add rsi, 2
    add rdi, 2
    test ax, ax
    jnz .preserve_path_loop
    pop rdi
    pop rsi
    ret

RestorePreviousPath:
    push rsi
    push rdi
    lea rsi, [rel previous_path]
    lea rdi, [rel current_path]
.restore_path_loop:
    mov ax, [rsi]
    mov [rdi], ax
    add rsi, 2
    add rdi, 2
    test ax, ax
    jnz .restore_path_loop
    pop rdi
    pop rsi
    ret

; Create a unique temporary file in the destination directory.
MakeTempPath:
    push rsi
    push rdi
    sub rsp, 8
    lea rsi, [rel current_path]
    xor r10, r10
    xor r11d, r11d
.scan_path:
    mov ax, [rsi]
    test ax, ax
    jz .scan_done
    inc r11d
    cmp r11d, 900
    ja .temp_fail
    cmp ax, '\\'
    je .remember_slash
    cmp ax, '/'
    je .remember_slash
    add rsi, 2
    jmp .scan_path
.remember_slash:
    lea r10, [rsi]
    add rsi, 2
    jmp .scan_path
.scan_done:
    lea rdi, [rel temp_directory]
    test r10, r10
    jnz .copy_directory
    mov ax, '.'
    stosw
    xor eax, eax
    stosw
    jmp .get_temp
.copy_directory:
    lea rsi, [rel current_path]
.dir_loop:
    mov ax, [rsi]
    mov [rdi], ax
    add rsi, 2
    add rdi, 2
    cmp rsi, r10
    jbe .dir_loop
    xor eax, eax
    mov [rdi], ax
.get_temp:
    lea rcx, [rel temp_directory]
    lea rdx, [rel temp_prefix]
    xor r8d, r8d
    lea r9, [rel temp_path]
    call GetTempFileNameW
    test eax, eax
    jz .temp_fail
    mov eax, 1
    add rsp, 8
    pop rdi
    pop rsi
    ret
.temp_fail:
    xor eax, eax
    add rsp, 8
    pop rdi
    pop rsi
    ret

; Open the path_buffer as UTF-8 and replace the edit content on success.
; R12-R15 hold the file handle, heap, byte buffer, and UTF-16 buffer and are
; preserved across the function boundary.
OpenPath:
    push r12
    push r13
    push r14
    push r15
    sub rsp, 88h
    lea rcx, [rel path_buffer]
    mov edx, GENERIC_READ
    mov r8d, FILE_SHARE_READ | FILE_SHARE_WRITE
    xor r9d, r9d
    mov qword [rsp+20h], OPEN_EXISTING
    mov qword [rsp+28h], FILE_ATTRIBUTE_NORMAL
    mov qword [rsp+30h], 0
    call CreateFileW
    mov r12, rax
    cmp rax, -1
    je .open_error
    mov rcx, r12
    lea rdx, [rel file_size]
    call GetFileSizeEx
    test eax, eax
    jz .open_close_error
    cmp qword [file_size], 04000000h
    ja .open_close_error
    mov r13, [file_size]
    test r13, r13
    jz .open_empty
    call GetProcessHeap
    mov r15, rax
    mov rcx, r15
    xor edx, edx
    mov r8, r13
    inc r8
    call HeapAlloc
    mov r14, rax
    test rax, rax
    jz .open_close_error
    mov rcx, r12
    mov rdx, r14
    mov r8d, r13d
    lea r9, [rel bytes_done]
    mov qword [rsp+20h], 0
    call ReadFile
    test eax, eax
    jz .open_free_bytes
    mov eax, [bytes_done]
    cmp rax, r13
    jne .open_free_bytes
    mov rcx, r12
    call CloseHandle
    xor r12d, r12d
    mov rcx, r15
    xor edx, edx
    mov r8, r13
    shl r8, 1
    add r8, 2
    call HeapAlloc
    mov r12, rax
    test rax, rax
    jz .open_free_bytes_nohandle
    mov rcx, r14
    mov rdx, r13
    mov r8, r12
    mov r9, r13
    inc r9
    call utf8_to_utf16
    cmp rax, -1
    je .open_invalid_utf8
    mov word [r12+rax*2], 0
    mov rcx, [h_edit]
    mov rdx, r12
    call SetWindowTextW
    call CopyPath
    mov dword [dirty], 0
    mov rcx, r15
    xor edx, edx
    mov r8, r12
    call HeapFree
    mov rcx, r15
    xor edx, edx
    mov r8, r14
    call HeapFree
    mov eax, 1
    add rsp, 88h
    pop r15
    pop r14
    pop r13
    pop r12
    ret
.open_empty:
    mov rcx, r12
    call CloseHandle
    mov rcx, [h_edit]
    lea rdx, [rel empty_text]
    call SetWindowTextW
    call CopyPath
    mov dword [dirty], 0
    mov eax, 1
    add rsp, 88h
    pop r15
    pop r14
    pop r13
    pop r12
    ret
.open_invalid_utf8:
    mov rcx, r15
    xor edx, edx
    mov r8, r12
    call HeapFree
    mov rcx, r15
    xor edx, edx
    mov r8, r14
    call HeapFree
    call ReportInvalidUtf8
    xor eax, eax
    add rsp, 88h
    pop r15
    pop r14
    pop r13
    pop r12
    ret
.open_free_bytes_nohandle:
    mov rcx, r15
    xor edx, edx
    mov r8, r14
    call HeapFree
    call ReportError
    xor eax, eax
    add rsp, 88h
    pop r15
    pop r14
    pop r13
    pop r12
    ret
.open_free_bytes:
    mov rcx, r15
    xor edx, edx
    mov r8, r14
    call HeapFree
.open_close_error:
    mov rcx, r12
    call CloseHandle
.open_error:
    call ReportError
    xor eax, eax
    add rsp, 88h
    pop r15
    pop r14
    pop r13
    pop r12
    ret

; Encode the edit control, write a same-directory temporary, then replace.
; Four nonvolatile pushes plus sub 88h leave RSP aligned for every API call.
SavePath:
    push r12
    push r13
    push r14
    push r15
    sub rsp, 88h
    mov dword [rsp+78h], 0
    mov rcx, [h_edit]
    call GetWindowTextLengthW
    mov r13d, eax
    cmp r13d, 01000000h
    ja .save_error
    call GetProcessHeap
    mov r12, rax
    mov rcx, r12
    xor edx, edx
    mov r8d, r13d
    inc r8d
    shl r8, 1
    call HeapAlloc
    mov r14, rax
    test rax, rax
    jz .save_error
    mov rcx, [h_edit]
    mov rdx, r14
    mov r8d, r13d
    inc r8d
    call GetWindowTextW
    mov rcx, r12
    xor edx, edx
    mov r8, r13
    shl r8, 2
    inc r8
    call HeapAlloc
    mov r15, rax
    test rax, rax
    jz .save_free_wide
    mov rcx, r14
    mov rdx, r13
    mov r8, r15
    mov r9, r13
    shl r9, 2
    inc r9
    call utf16_to_utf8
    cmp rax, -1
    je .save_free_both
    mov [rsp+70h], rax
    mov byte [r15+rax], 0
    call MakeTempPath
    test eax, eax
    jz .save_free_both
    mov dword [rsp+78h], 1
    lea rcx, [rel temp_path]
    mov edx, GENERIC_WRITE
    xor r8d, r8d
    xor r9d, r9d
    mov qword [rsp+20h], CREATE_ALWAYS
    mov qword [rsp+28h], FILE_ATTRIBUTE_NORMAL
    mov qword [rsp+30h], 0
    call CreateFileW
    mov r13, rax
    cmp rax, -1
    je .save_cleanup_temp
    mov rcx, r13
    mov rdx, r15
    mov r8d, [rsp+70h]
    lea r9, [rel bytes_done]
    mov qword [rsp+20h], 0
    call WriteFile
    test eax, eax
    jz .save_close_temp_error
    mov eax, [bytes_done]
    cmp rax, [rsp+70h]
    jne .save_close_temp_error
    mov rcx, r13
    call FlushFileBuffers
    test eax, eax
    jz .save_close_temp_error
    mov rcx, r13
    call CloseHandle
    test eax, eax
    jz .save_cleanup_temp
    mov r13d, MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH
    lea rcx, [rel temp_path]
    lea rdx, [rel current_path]
    mov r8d, r13d
    call MoveFileExW
    test eax, eax
    jz .save_cleanup_temp
    mov rcx, r12
    xor edx, edx
    mov r8, r14
    call HeapFree
    mov rcx, r12
    xor edx, edx
    mov r8, r15
    call HeapFree
    xor eax, eax
    mov [rsp+78h], eax
    mov eax, 1
    add rsp, 88h
    pop r15
    pop r14
    pop r13
    pop r12
    ret
.save_close_temp_error:
    mov rcx, r13
    call CloseHandle
.save_cleanup_temp:
    cmp dword [rsp+78h], 0
    je .save_free_both
    lea rcx, [rel temp_path]
    call DeleteFileW
.save_free_both:
    mov rcx, r12
    xor edx, edx
    mov r8, r15
    call HeapFree
.save_free_wide:
    mov rcx, r12
    xor edx, edx
    mov r8, r14
    call HeapFree
.save_error:
    call ReportError
    xor eax, eax
    add rsp, 88h
    pop r15
    pop r14
    pop r13
    pop r12
    ret
