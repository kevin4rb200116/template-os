
; How many bytes from the start of the file we search for the header.  */
MULTIBOOT_HEADER_ALIGN equ 8

; The magic field should contain this.  */
MULTIBOOT2_HEADER_MAGIC equ 0xe85250d6

; This should be in %eax.  */
MULTIBOOT2_BOOTLOADER_MAGIC equ 0x36d76289

; Alignment of multiboot modules.  */
MULTIBOOT_MOD_ALIGN equ 0x00001000

; Alignment of the multiboot info structure.  */
MULTIBOOT_INFO_ALIGN equ 0x00000008

; Flags set in the 'flags' member of the multiboot header.  */

MULTIBOOT_TAG_ALIGN                 equ 8
MULTIBOOT_TAG_TYPE_END              equ 0
MULTIBOOT_TAG_TYPE_CMDLINE          equ 1
MULTIBOOT_TAG_TYPE_BOOT_LOADER_NAME equ 2
MULTIBOOT_TAG_TYPE_MODULE           equ 3
MULTIBOOT_TAG_TYPE_BASIC_MEMINFO    equ 4
MULTIBOOT_TAG_TYPE_BOOTDEV          equ 5
MULTIBOOT_TAG_TYPE_MMAP             equ 6
MULTIBOOT_TAG_TYPE_VBE              equ 7
MULTIBOOT_TAG_TYPE_FRAMEBUFFER      equ 8
MULTIBOOT_TAG_TYPE_ELF_SECTIONS     equ 9
MULTIBOOT_TAG_TYPE_APM              equ 10
MULTIBOOT_TAG_TYPE_EFI32            equ 11
MULTIBOOT_TAG_TYPE_EFI64            equ 12
MULTIBOOT_TAG_TYPE_SMBIOS           equ 13
MULTIBOOT_TAG_TYPE_ACPI_OLD         equ 14
MULTIBOOT_TAG_TYPE_ACPI_NEW         equ 15
MULTIBOOT_TAG_TYPE_NETWORK          equ 16
MULTIBOOT_TAG_TYPE_EFI_MMAP         equ 17
MULTIBOOT_TAG_TYPE_EFI_BS           equ 18
MULTIBOOT_TAG_TYPE_EFI32_IH         equ 19
MULTIBOOT_TAG_TYPE_EFI64_IH         equ 20
MULTIBOOT_TAG_TYPE_LOAD_BASE_ADDR   equ 21

MULTIBOOT_HEADER_TAG_END                 equ 0
MULTIBOOT_HEADER_TAG_INFORMATION_REQUEST equ 1
MULTIBOOT_HEADER_TAG_ADDRESS             equ 2
MULTIBOOT_HEADER_TAG_ENTRY_ADDRESS       equ 3
MULTIBOOT_HEADER_TAG_CONSOLE_FLAGS       equ 4
MULTIBOOT_HEADER_TAG_FRAMEBUFFER         equ 5
MULTIBOOT_HEADER_TAG_MODULE_ALIGN        equ 6
MULTIBOOT_HEADER_TAG_EFI_BS              equ 7
MULTIBOOT_HEADER_TAG_ENTRY_ADDRESS_EFI32 equ 8
MULTIBOOT_HEADER_TAG_ENTRY_ADDRESS_EFI64 equ 9
MULTIBOOT_HEADER_TAG_RELOCATABLE         equ 10

MULTIBOOT_ARCHITECTURE_I386   equ 0
MULTIBOOT_ARCHITECTURE_MIPS32 equ 4
MULTIBOOT_HEADER_TAG_OPTIONAL equ 1

MULTIBOOT_LOAD_PREFERENCE_NONE equ 0
MULTIBOOT_LOAD_PREFERENCE_LOW  equ 1
MULTIBOOT_LOAD_PREFERENCE_HIGH equ 2

MULTIBOOT_CONSOLE_FLAGS_CONSOLE_REQUIRED  equ 1
MULTIBOOT_CONSOLE_FLAGS_EGA_TEXT_SUPPORTED equ 2

extern kernel_begin
extern kernel_end
extern bss_end
extern _init
extern main
extern panic

bits 32

section .note.GNU-stack
section .multiboot align=MULTIBOOT_HEADER_ALIGN

global start,_start
start:
_start:
  jmp boot_entry

align MULTIBOOT_HEADER_ALIGN
; Declare a header as in the Multiboot Standard.
header:
  .magic         dd MULTIBOOT2_HEADER_MAGIC
  .architecture  dd MULTIBOOT_ARCHITECTURE_I386
  .header_length dd (header.end - header)
  .checksum      dd -(MULTIBOOT2_HEADER_MAGIC + MULTIBOOT_ARCHITECTURE_I386 + (header.end - header))

  align MULTIBOOT_TAG_ALIGN
  header.info_tag:
    .type     dw MULTIBOOT_HEADER_TAG_INFORMATION_REQUEST
    .flags    dw 0
    .size     dd (header.address_tag - header.info_tag)
    .request0 dd MULTIBOOT_TAG_TYPE_BASIC_MEMINFO
    .request1 dd MULTIBOOT_TAG_TYPE_MMAP
 
  align MULTIBOOT_TAG_ALIGN
  header.address_tag:
    .type          dw MULTIBOOT_HEADER_TAG_ADDRESS
    .flags         dw MULTIBOOT_HEADER_TAG_OPTIONAL
    .size          dd (header.entry_address - header.address_tag)
    .header_addr   dd header
    .load_addr     dd kernel_begin
    .load_end_addr dd kernel_end
    .bss_end_addr  dd bss_end

  align MULTIBOOT_TAG_ALIGN
  header.entry_address:
    .type       dw MULTIBOOT_HEADER_TAG_ENTRY_ADDRESS
    .flags      dw MULTIBOOT_HEADER_TAG_OPTIONAL
    .size       dd (header.terminator_tag - header.entry_address)
    .entry_addr dd _start

  align MULTIBOOT_TAG_ALIGN
  header.framebuffer_tag:
    .type dw MULTIBOOT_HEADER_TAG_FRAMEBUFFER
    .flags dw 0
    .size dd (header.terminator_tag - header.framebuffer_tag)
    .width dd 800
    .height dd 600
    .depth dd 32

  align MULTIBOOT_TAG_ALIGN
  header.terminator_tag:
    .type  dw MULTIBOOT_HEADER_TAG_END
    .flags dw 0x00
    .size  dd 8

header.end:
  dd 0x00
  dd 0x00

section .text
boot_entry:
  ; Reserve a stack for the initial thread.
  section .bss
    .stack resb 16384
    .mb_magic resd 1
    .mb_addr resd 1
  section .text

  ; Initialize the stack pointer.  
  lea esp, [.stack+16384]

  ; Reset EFLAGS.
  push dword 0x00
  popf

  ; Store the magic value.
  mov [.mb_magic],eax
  ; Store the pointer to the Multiboot information structure.
  mov [.mb_addr],ebx

  ; Call the global constructors.
  ; call _init

  ; Transfer control to the main kernel.
  mov ebx,[.mb_addr]
  push ebx
  mov eax,[.mb_magic]
  push eax
  call main

  ; Hang if kernel_main unexpectedly returns.
  call panic

