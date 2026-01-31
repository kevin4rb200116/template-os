#!/usr/bin/env bash

function show_usage() {
  cat << EOF
Usage: ${0}: <options ...>

Options:
  -i, --image   output file
  -s, --sysroot sysroot work directory
  -k, --kernel  multiboot kernel file to boot
  -c, --config  grub.cfg file
EOF
}

while [ -n "${1}" ]; do
  case "${1}" in
    -i|--image)
      IMAGE="${2}"
      shift 2
    ;;
    -s|--sysroot)
      SYSROOT="${2}"
      shift 2
    ;;
    -k|--kernel)
      KERNEL="${2}"
      shift 2
    ;;
    -c|--config)
      GRUB_CFG="${2}"
      shift 2
    ;;
    *)
      show_usage
      exit -1
    ;;
  esac
done

if [    -z "${IMAGE}"   \
     -o -z "${SYSROOT}" \
     -o -z "${KERNEL}"  \
     -o -z "${GRUB_CFG}" ]; then
  show_usage
  exit -1
fi

GRUB_PC="/usr/lib/grub/i386-pc"

if [ ! -d "${SYSROOT}/boot/grub/i386-pc" ]; then
  grub-mknetdir \
    --net-directory "${SYSROOT}" \
  && echo "GRUB Prefix Created" \
  || exit -1

  cp -r --no-preserve=all \
    "${GRUB_PC}/boot_hybrid.img" \
    "${SYSROOT}/boot/grub/i386-pc/boot.img" \
  && echo "GRUB Boot Image Created" \
  || exit -1
fi

grub-mkimage \
  --config    "${GRUB_CFG}" \
  --prefix    "(,msdos1)/boot/grub" \
  --directory "${GRUB_PC}" \
  --output    "${SYSROOT}/boot/grub/i386-pc/core.img" \
  --format    i386-pc \
  biosdisk part_msdos ext2 normal boot configfile multiboot2 \
&& echo "GRUB Core Image Created" \
|| exit -1

cp -r --no-preserve=all "${KERNEL}" "${SYSROOT}/boot/kernel.elf"

if [ ! -f "${IMAGE}" ]; then
  dd if=/dev/null of="${IMAGE}" bs=1 count=0 seek="512MiB"
fi

/sbin/parted -s -a min "${IMAGE}" \
  mklabel msdos \
&& /sbin/parted -s -a min "${IMAGE}" \
  mkpart primary 1048576B 535822336B \
&& /sbin/mke2fs -q -F \
  -b 1024 \
  -T ext4 \
  -E offset="1048576",root_owner="${UID}:${UID}" \
  -d "${SYSROOT}" \
  -L "system" \
  "${IMAGE}" \
  522240 \
&& echo "System Image Created" \
|| exit -1

fuse2fs -o rw,offset="1048576" "${IMAGE}" "${SYSROOT}" \
&& "${GRUB_PC}/grub-bios-setup" \
  -d "${SYSROOT}/boot/grub/i386-pc" "${IMAGE}"

umount -q "${SYSROOT}"

