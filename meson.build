project('template_kernel', 'c',
  version : '0.1',
  default_options : ['warning_level=3'])

ARCH = get_option('ARCH')
BITS = get_option('BITS')
CCFLAGS = get_option('CCFLAGS')+[
  '-nostdlib',
  '-nostdinc',
  '-nostartfiles',
  '-static',
  '-mtune=generic',
  '-fno-pic',
  '-ffreestanding',
  '-fno-exceptions',
  '-fno-builtin',
  '-fno-stack-protector',
  '-mno-red-zone',
  '-mno-sse',
  '-mno-sse2',
  '-mno-sse3',
  '-mno-3dnow',
  '-mno-mmx']
LDFLAGS = ['-Wl,-z,now', '-Wl,-z,max-page-size=0x1000']
ASFLAGS = ['-Ox', '-g']

if ARCH == 'x86'
  if BITS == 'x64'
    CCFLAGS += ['-mcmodel=kernel','-m64', '-march=x86-64']
    ASFLAGS += ['-felf64']
    LDFLAGS = CCFLAGS+LDFLAGS+['-Wl,-m,elf_x86_64']

    QEMU = find_program('qemu-system-x86_64')
    QEMU_FLAGS = [
      '-m', '8G',
      '-M', 'q35',
      '-smp', 'cores=4',
      '-cpu', 'qemu64,-hypervisor,kvm=off',
      '-accel', 'kvm']
  else
    CCFLAGS += ['-m32', '-march=i686']
    ASFLAGS += ['-felf32']
    LDFLAGS += CCFLAGS+LDFLAGS+['-Wl,-m,elf_i386']

    QEMU = find_program('qemu-system-i386')
    QEMU_FLAGS = [
      '-m', '8G',
      '-M', 'q35',
      '-smp', 'cores=4',
      '-cpu', 'qemu32,-hypervisor,kvm=off',
      '-accel', 'kvm']
  endif
endif

AS = find_program('nasm')

find_program('dd')
find_program('parted',
  '/sbin/parted',
  '/usr/sbin/parted',
  '/usr/local/sbin/parted')
find_program('grub-mknetdir',
  '/bin/grub-mknetdir',
  '/usr/bin/grub-mknetdir',
  '/usr/local/bin/grub-mknetdir')
find_program('grub-mkimage',
  '/bin/grub-mkimage',
  '/usr/bin/grub-mkimage',
  '/usr/local/bin/grub-mkimage')
find_program('mke2fs',
  '/sbin/mke2fs',
  '/usr/sbin/mke2fs',
  '/usr/local/sbin/mke2fs')
find_program('fuse2fs',
  '/bin/fuse2fs',
  '/usr/bin/fuse2fs',
  '/usr/local/bin/fuse2fs')
find_program('grub-bios-setup',
  '/lib/grub/i386-pc/grub-bios-setup',
  '/usr/lib/grub/i386-pc/grub-bios-setup',
  '/usr/local/lib/grub/i386-pc/grub-bios-setup')

GFILE = find_program('grub-file',
  '/bin/grub-file',
  '/usr/bin/grub-file',
  '/usr/local/bin/grub-file')

mksysimage_cmd = ['bash',
  '@SOURCE_ROOT@/mksysimage.sh',
  '--image',   '@OUTPUT@',
  '--sysroot', '@PRIVATE_DIR@',
  '--kernel',  '@INPUT0@',
  '--config',  '@INPUT1@']

subdir('kernel')

sysimage = custom_target(
  'system.img',
  input: [
    kernel,
    'grub.cfg'],
  output: 'system.img',
  command: mksysimage_cmd)

test(
  'multiboot2 header',
  GFILE,
  args: ['--is-x86-multiboot2',kernel.full_path()],
  depends: kernel)

test(
  'system image',
  QEMU,
  args: QEMU_FLAGS+[
    '-drive', 'file='+sysimage.full_path()+',format=raw',
    '-display','curses'],
  depends: sysimage)

