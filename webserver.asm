default rel

struc sockaddr_in
    .sin_family resw 1
    .sin_port   resw 1
    .sin_addr   resd 1
    .sin_zero   resb 8
endstruc

section .data
    ; Syscall Numbers
    sys_read    equ 0
    sys_write   equ 1
    sys_close   equ 3
    sys_socket  equ 41
    sys_bind    equ 49
    sys_accept  equ 43
    sys_listen  equ 50
    sys_exit    equ 60

    ; Socket Arguments
    AF_INET     equ 2
    SOCKSTREAM  equ 1
    INADDR_ANY  equ 0

    ; Listen Arguments
    SOMAXCONN equ 128

    response db 'HTTP/1.0 200 OK', 13, 10, 13, 10
    response_len equ $-response

    srv_addr:
        istruc sockaddr_in
            at sockaddr_in.sin_family, dw 2        ; AF_INET
            at sockaddr_in.sin_port,   dw 0x901F   ; Port 80
            at sockaddr_in.sin_addr,   dd 0        ; INADDR_ANY (0.0.0.0)
            at sockaddr_in.sin_zero,   dq 0
        iend
section .bss
sockfd:    resq 1
newsockfd: resq 1
read_buff: resb 1024

section .text
global _start

_start:
  ; socket(AF_INET, SOCKSTREAM, 0)
    mov rax, sys_socket
    mov rdi, AF_INET
    mov rsi, SOCKSTREAM
    mov rdx, INADDR_ANY
    syscall

    cmp rax, 0
    jl exit_err

    ; store the FD
    mov [sockfd], rax

  ; bind(fd, struct sockaddr, addrlen)
    mov rax, sys_bind
    mov rdi, [sockfd]
    lea rsi, [srv_addr]
    mov rdx, sockaddr_in_size
    syscall

    cmp rax, 0
    jl exit_err

    ; listen(fd, backlog)
    mov rax, sys_listen
    mov rdi, [sockfd]
    mov rsi, SOMAXCONN
    syscall

    cmp rax, 0
    jl exit_err

    jmp loop

loop:
    ; accept(sockfd, struct sockaddr *addr, socklen_t *addrlen)
    mov rax, sys_accept
    mov rdi, [sockfd]
    mov rsi, 0
    mov rdx, 0
    syscall

    cmp rax, 0
    jl exit_err

    ; store FD
    mov [newsockfd], rax

    ; read()
    mov rax, sys_read
    mov rdi, [newsockfd]
    lea rsi, [read_buff]
    mov rdx, 1024
    syscall

    ; write(fd, buff[count], count)
    mov rax, sys_write
    mov rdi, [newsockfd]
    lea rsi, [response]
    mov rdx, response_len
    syscall

    cmp rax, 0
    jl exit_err

    ; close()
    mov rax, sys_close
    mov rdi, [newsockfd]
    syscall

    jmp loop

exit:
    mov rax, sys_exit
    mov rdi, 0
    syscall

exit_err:
    mov rax, sys_exit
    mov rdi, 1
    syscall
