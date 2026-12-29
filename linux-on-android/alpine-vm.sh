#!/usr/bin/env bash
#
# Install and run Alpine Linux in a QEMU x86_64 virtual machine.
# Made for Termux on Android (no root needed); also runs on ordinary Linux.
# SPDX-License-Identifier: MIT

set -euo pipefail

readonly PINNED_VERSION=3.25.1
readonly PINNED_SHA256=898a1dbca84095f8d154feb34c190d2e7d0c158057bf4013b41b666212d57352
readonly MIRROR=https://dl-cdn.alpinelinux.org/alpine

die() {
    printf 'alpine-vm: error: %s\n' "$*" >&2
    exit 1
}

info() {
    printf 'alpine-vm: %s\n' "$*"
}

usage() {
    cat <<USAGE
Usage: bash alpine-vm.sh COMMAND

Commands:
  install       download Alpine Linux, create the disk and boot the installer
  start         boot the installed system with its console in this terminal
  ssh [ARG...]  log in as root over SSH; arguments are passed to ssh
  help          show this text

Settings (environment variables, current value in brackets):
  ALPINE_VM_DIR       directory for all VM files [$vm_dir]
  ALPINE_VM_RAM       memory in MiB [$ram]
  ALPINE_VM_CPUS      number of virtual CPUs [$cpus]
  ALPINE_VM_DISK      disk size, used by install only [$disk_size]
  ALPINE_VM_SSH_PORT  SSH port on 127.0.0.1 [$ssh_port]
  ALPINE_VM_VERSION   Alpine release, used by install only [$version]
  ALPINE_VM_SHA256    expected checksum of the ISO of that release
USAGE
}

need() {
    local tool
    for tool in "$@"; do
        command -v "$tool" >/dev/null 2>&1 ||
            die "'$tool' not found; see the prerequisites in the README"
    done
}

check_number() { # NAME VALUE MIN MAX
    if ! [[ $2 =~ ^[1-9][0-9]{0,6}$ ]] || (($2 < $3 || $2 > $4)); then
        die "$1 must be a whole number from $3 to $4, got '$2'"
    fi
}

load_settings() {
    vm_dir=${ALPINE_VM_DIR:-$HOME/alpine-vm}
    ram=${ALPINE_VM_RAM:-1024}
    cpus=${ALPINE_VM_CPUS:-1}
    disk_size=${ALPINE_VM_DISK:-8G}
    ssh_port=${ALPINE_VM_SSH_PORT:-2222}
    version=${ALPINE_VM_VERSION:-$PINNED_VERSION}

    iso_name=alpine-virt-$version-x86_64.iso
    release_url=$MIRROR/v${version%.*}/releases/x86_64
    iso=$vm_dir/$iso_name
    disk=$vm_dir/disk.qcow2
    answers=$vm_dir/answers.img
    ssh_key=$vm_dir/id_ed25519
    known_hosts=$vm_dir/known_hosts
}

check_settings() {
    [[ $vm_dir == /* ]] || die "ALPINE_VM_DIR must be an absolute path, got '$vm_dir'"
    check_number ALPINE_VM_RAM "$ram" 256 1048576
    check_number ALPINE_VM_CPUS "$cpus" 1 64
    check_number ALPINE_VM_SSH_PORT "$ssh_port" 1024 65535
    [[ $disk_size =~ ^[1-9][0-9]*[MG]$ ]] ||
        die "ALPINE_VM_DISK must look like 8G or 4096M, got '$disk_size'"
    [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
        die "ALPINE_VM_VERSION must look like $PINNED_VERSION, got '$version'"
}

fetch() { # URL OUTPUT
    curl --fail --location --proto '=https' --output "$2" "$1" ||
        die "download failed: $1"
}

# Print the checksum the ISO must have: the caller's, the one pinned above,
# or, for any other release, the one published next to the ISO.
expected_sha256() {
    local sum
    if [[ -n ${ALPINE_VM_SHA256:-} ]]; then
        sum=$ALPINE_VM_SHA256
    elif [[ $version == "$PINNED_VERSION" ]]; then
        sum=$PINNED_SHA256
    else
        fetch "$release_url/$iso_name.sha256" "$iso.sha256"
        read -r sum _ <"$iso.sha256" || true
    fi
    [[ $sum =~ ^[0-9a-f]{64}$ ]] || die "not a SHA-256 checksum: '$sum'"
    printf '%s\n' "$sum"
}

has_sha256() { # FILE CHECKSUM
    local actual
    actual=$(sha256sum <"$1")
    [[ ${actual%% *} == "$2" ]]
}

get_iso() {
    local sum
    sum=$(expected_sha256)
    if [[ -f $iso ]] && has_sha256 "$iso" "$sum"; then
        info "using the ISO already in $vm_dir"
        return
    fi
    info "downloading $iso_name"
    fetch "$release_url/$iso_name" "$iso.part"
    if ! has_sha256 "$iso.part" "$sum"; then
        rm -f -- "$iso.part"
        die "SHA-256 mismatch for $iso_name; the download was deleted"
    fi
    mv -- "$iso.part" "$iso"
    info "SHA-256 checksum is correct"
}

# The installer reads its answers straight from a small read-only disk, so the
# file is filled up with newlines to whole 512-byte sectors.
write_answers() {
    local key_type key_data size
    read -r key_type key_data _ <"$ssh_key.pub"
    cat >"$answers" <<ANSWERS
KEYMAPOPTS=none
HOSTNAMEOPTS=alpine-vm
DEVDOPTS=mdev
INTERFACESOPTS="auto lo
iface lo inet loopback

auto eth0
iface eth0 inet dhcp
"
TIMEZONEOPTS=UTC
PROXYOPTS=none
NTPOPTS=chrony
APKREPOSOPTS="$MIRROR/v${version%.*}/main $MIRROR/v${version%.*}/community"
USEROPTS=none
SSHDOPTS=openssh
ROOTSSHKEY="$key_type $key_data"
DISKOPTS="-m sys /dev/vda"
export ERASE_DISKS=/dev/vda
ANSWERS
    size=$(wc -c <"$answers")
    printf '%*s' "$(((512 - size % 512) % 512))" '' | tr ' ' '\n' >>"$answers"
}

# Fill qemu_args with the options shared by install and start.
build_qemu_args() {
    local accel=tcg
    if [[ $(uname -m) == x86_64 && -r /dev/kvm && -w /dev/kvm ]]; then
        accel=kvm
    fi
    qemu_args=(
        -accel "$accel"
        -cpu max
        -smp "$cpus"
        -m "$ram"
        -display none
        -serial mon:stdio
        -device virtio-rng-pci
        -netdev "user,id=net0,hostfwd=tcp:127.0.0.1:$ssh_port-:22"
        -device "virtio-net-pci,netdev=net0"
        # QEMU wants a literal comma inside an option value to be doubled.
        -drive "file=${disk//,/,,},format=qcow2,if=virtio"
    )
}

cmd_install() {
    need qemu-system-x86_64 qemu-img curl sha256sum ssh-keygen
    [[ ! -e $disk ]] ||
        die "$disk already exists; delete it first if you want to reinstall"

    mkdir -p -- "$vm_dir"
    get_iso
    if [[ ! -f $ssh_key ]]; then
        ssh-keygen -q -t ed25519 -N '' -C alpine-vm -f "$ssh_key"
    fi
    rm -f -- "$known_hosts"
    write_answers
    qemu-img create -q -f qcow2 "$disk" "$disk_size"

    cat <<'STEPS'

The Alpine installer is booting. This can take several minutes.

  1. Log in as root (the live system asks for no password).
  2. Run:  setup-alpine -f /dev/vdb
  3. Choose a strong root password when asked.
  4. When the installation is complete, run:  reboot

The reboot ends this command. Ctrl-A X stops the VM at any time.

STEPS
    build_qemu_args
    qemu-system-x86_64 "${qemu_args[@]}" \
        -drive "file=${answers//,/,,},format=raw,if=virtio,readonly=on" \
        -cdrom "$iso" -boot d -no-reboot
    info "the VM has stopped; if the installation was complete, use 'start' next"
}

cmd_start() {
    need qemu-system-x86_64
    [[ -f $disk ]] || die "no disk at $disk; run 'install' first"
    build_qemu_args
    info "booting; stop the VM with 'poweroff' inside it, or Ctrl-A X in an emergency"
    exec qemu-system-x86_64 "${qemu_args[@]}"
}

cmd_ssh() {
    need ssh
    [[ -f $ssh_key ]] || die "no SSH key at $ssh_key; run 'install' first"
    exec ssh -p "$ssh_port" -i "$ssh_key" \
        -o IdentitiesOnly=yes \
        -o StrictHostKeyChecking=accept-new \
        -o "UserKnownHostsFile=\"$known_hosts\"" \
        root@127.0.0.1 "$@"
}

main() {
    local command=${1:-help}
    (($# == 0)) || shift

    umask 077
    load_settings
    case $command in
        help | -h | --help)
            usage
            return
            ;;
        ssh) ;;
        install | start)
            (($# == 0)) || die "'$command' takes no arguments; use the environment variables"
            ;;
        *)
            usage >&2
            die "unknown command '$command'"
            ;;
    esac
    check_settings
    "cmd_$command" "$@"
}

main "$@"
