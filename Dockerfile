# syntax=docker/dockerfile:1

FROM debian:trixie-slim

ARG DEBCONF_NOWARNINGS="yes"
ARG DEBIAN_FRONTEND="noninteractive"
ARG DEBCONF_NONINTERACTIVE_SEEN="true"

RUN set -eu && \
    apt update -y && \
    apt upgrade -y && \
    apt --no-install-recommends --no-install-suggests -y install \
        meson \
        qemu-system-x86 \
        nasm \
        grub-common grub-pc-bin \
        e2fsprogs fuse2fs fuse3 \
        parted \
        build-essential && \
    apt clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

WORKDIR /builder

CMD ["/bin/bash"]

