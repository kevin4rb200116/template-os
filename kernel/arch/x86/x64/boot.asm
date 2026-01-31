bits 32

extern info
extern panic
extern debug_init

extern check_blmagic
extern check_cpuid
extern check_long_mode
extern _init
extern main

section .note.GNU-stack
section .text
  ; The kernel entry point.
  global _start
  _start:
    section .bss
      ; Reserve a stack for the initial thread.
      .stack resb 16384
      .mb_magic resd 1
      .mb_addr resq 1
    section .text

    ; Initialize the stack pointer.
    lea esp, [.stack+16384]

    ; Reset EFLAGS.
    push dword 0x00
    popf

    ; eax and ebx contain information that the boot loader has passed to us
    ; Store the magic value.
    mov [.mb_magic],eax
    ; Store the pointer to the Multiboot information structure.
    mov [.mb_addr],ebx

    cli

    call debug_init

    mov edi,[.mb_magic]
    call check_blmagic
    cmp eax,0x1
    jne .die

    call check_cpuid
    cmp eax,0x1
    jne .die

    call check_long_mode
    cmp eax,0x1
    jne .die

    ; enable PAE and PSE
    mov eax, cr4
    or eax, (CR4_PAE + CR4_PSE)
    mov cr4, eax

    ; enable long mode and the NX bit
    mov ecx, MSR_EFER
    rdmsr
    or eax, (EFER_LM + EFER_NX)
    wrmsr

    ; set cr3 to a pointer to pml4
    mov eax, .boot_pml4
    mov cr3, eax

    ; enable paging
    mov eax, cr0
    or eax, CR0_PAGING
    mov cr0, eax

    cli
    lgdt [.gdtr]
    mov ax, 0x10
    mov ss, ax
    mov ax, 0x0
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax

    jmp 0x08:.long

    .die:
      call panic

  bits 64
  .long:
    ; set up the new stack (multiboot2 spec says the stack pointer could be
    ; anything - even pointing to invalid memory)
    mov rbp,0 ; terminate stack traces here
    lea rsp,qword [_start.stack+16384]

    ; clear the RFLAGS register
    push 0x0
    popf

    ; Call the global constructors.
    call _init

    ; Transfer control to the main kernel.
    mov edi,[_start.mb_magic]
    mov esi,[_start.mb_addr]
    call main

  .long.die:
    ; Hang if kernel_main unexpectedly returns.
    cli

    hlt
    jmp .long.die

section .paging align=4096
  ; MSR numbers
  MSR_EFER equ 0xC0000080

  ; EFER bitmasks
  EFER_LM equ 0x100
  EFER_NX equ 0x800

  ; CR0 bitmasks
  CR0_PAGING equ 0x80000000

  ; CR4 bitmasks
  CR4_PAE equ 0x20
  CR4_PSE equ 0x10

  ; page flag bitmasks
  PG_PRESENT  equ 0x1
  PG_WRITABLE equ 0x2
  PG_USER     equ 0x4
  PG_BIG      equ 0x80
  PG_NO_EXEC  equ 0x8000000000000000

  ; page and table size constants
  LOG_TABLE_SIZE equ 9
  LOG_PAGE_SIZE  equ 12
  PAGE_SIZE  equ (1 << LOG_PAGE_SIZE)
  TABLE_SIZE equ (1 << LOG_TABLE_SIZE)

  global _start.boot_pml4
  _start.boot_pml4:
    dq (_start.boot_pml3l + PG_PRESENT + PG_WRITABLE)
    times (TABLE_SIZE - 4) dq 0
    dq (_start.identity_pml3 + PG_PRESENT + PG_WRITABLE)
    dq (_start.boot_pml4 + PG_PRESENT + PG_WRITABLE + PG_NO_EXEC)
    dq (_start.boot_pml3h + PG_PRESENT + PG_WRITABLE)

  _start.boot_pml3l:
    dq (_start.boot_pml2 + PG_PRESENT + PG_WRITABLE)
    dq 0
    times (TABLE_SIZE - 2) dq 0

  _start.boot_pml3h:
    times (TABLE_SIZE - 2) dq 0
    dq (_start.boot_pml2 + PG_PRESENT + PG_WRITABLE)
    dq 0

  _start.boot_pml2:
    dq (0x0 + PG_PRESENT + PG_WRITABLE + PG_BIG)
    times (TABLE_SIZE - 1) dq 0

  _start.identity_pml3:
    times (TABLE_SIZE - 5) dq 0
    dq (_start.pmm_stack_pml2 + PG_PRESENT + PG_WRITABLE)
    dq (_start.identity_pml2a + PG_PRESENT + PG_WRITABLE)
    dq (_start.identity_pml2b + PG_PRESENT + PG_WRITABLE)
    dq (_start.identity_pml2c + PG_PRESENT + PG_WRITABLE)
    dq (_start.identity_pml2d + PG_PRESENT + PG_WRITABLE)

  _start.pmm_stack_pml2:
    times (TABLE_SIZE - 1) dq 0
    dq (_start.pmm_stack_pml1 + PG_PRESENT + PG_WRITABLE)

  _start.pmm_stack_pml1:
    times TABLE_SIZE dq 0

  _start.identity_pml2a:
    %assign pg 0
    %rep TABLE_SIZE
      dq (pg + PG_PRESENT + PG_WRITABLE + PG_BIG + PG_NO_EXEC)
      %assign pg pg+PAGE_SIZE*TABLE_SIZE
    %endrep

  _start.identity_pml2b:
    %rep TABLE_SIZE
      dq (pg + PG_PRESENT + PG_WRITABLE + PG_BIG + PG_NO_EXEC)
      %assign pg pg+PAGE_SIZE*TABLE_SIZE
    %endrep

  _start.identity_pml2c:
    %rep TABLE_SIZE
      dq (pg + PG_PRESENT + PG_WRITABLE + PG_BIG + PG_NO_EXEC)
      %assign pg pg+PAGE_SIZE*TABLE_SIZE
    %endrep

  _start.identity_pml2d:
    %rep TABLE_SIZE
      dq (pg + PG_PRESENT + PG_WRITABLE + PG_BIG + PG_NO_EXEC)
      %assign pg pg+PAGE_SIZE*TABLE_SIZE
    %endrep

  ; the global descriptor table
  _start.gdt:
    .null:
      dw 0xFFFF    ; limit
      dw 0x0000    ; base
      db 00000000b ; base
      db 10011000b ; access
      db 10101111b ; flags
      db 00000000b ; base

    .code:
      dw 0xFFFF    ; limit
      dw 0x0000    ; base
      db 00000000b ; base
      db 10011000b ; access
      db 10101111b ; flags
      db 00000000b ; base

    .data:
      dw 0xFFFF    ; limit
      dw 0x0000    ; base
      db 00000000b ; base
      db 10010010b ; access
      db 11001111b ; flags
      db 00000000b ; base

    .padding:
      dw 0x0000    ; limit
      dw 0x0000    ; base
      db 00000000b ; base
      db 00000000b ; access
      db 00000000b ; flags
      db 00000000b ; base

  _start.gdtr:
    dw _start.gdt.padding - _start.gdt - 1
    dq _start.gdt
