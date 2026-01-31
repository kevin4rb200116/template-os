
#include "multiboot2.h"

void panic() {
  for(;;);
}

void main(unsigned int magic, unsigned int addr) {
  char* msg = "Greetings Fron the Kernel!\0";
  unsigned short int *vga_mem = (unsigned short int*) 0xB8000;

  // this clean the screen
  for (short index=0; index < 2000; index++) {
    vga_mem[index] = (unsigned short) ((0x7 << 8) | ' ');
  }

  // this puts the message on the screen
  for (short index=0; msg[index] != '\0'; index++) {
    vga_mem[index] = (unsigned short) ((0x7 << 8) | msg[index]);
  }

  for(;;);
}

