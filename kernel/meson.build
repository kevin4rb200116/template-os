
as_cmd = [AS, ASFLAGS, '-o', '@OUTPUT@', '@INPUT@']

arch_objs = [
  custom_target(
    'crti.asm.o',
    input: 'arch'/ARCH/BITS/'crti.asm',
    output: 'crti.asm.o',
    command: as_cmd),
  custom_target(
    'crtn.asm.o',
    input: 'arch'/ARCH/BITS/'crtn.asm',
    output: 'crtn.asm.o',
    command: as_cmd),
  custom_target(
    'boothdr.asm.o',
    input: 'arch'/ARCH/BITS/'boothdr.asm',
    output: 'boothdr.asm.o',
    command: as_cmd)]

ldscript = custom_target(
  'kernel.lds',
  input: 'arch'/ARCH/BITS/'kernel.lds',
  output: 'kernel.lds',
  command: ['ln', '@INPUT@', '@OUTPUT@'])

arch = static_library('arch', arch_objs)

kernel = executable(
  'kernel.elf',
  ['kernel'/'main.c'],
  include_directories: ['include'],
  link_with: [arch],
  c_args: CCFLAGS,
  link_args: LDFLAGS+('-Wl,-T,'+ldscript.full_path()),
  link_depends: [ldscript],
  pie: true,
  install : true)

