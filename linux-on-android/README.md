# Alpine Linux on Android

`alpine-vm.sh` installs [Alpine Linux](https://alpinelinux.org/) into a QEMU x86_64 virtual machine inside [Termux](https://github.com/termux/termux-app). The phone does not have to be rooted. You reach the VM over SSH and can run Docker in it.

## Prerequisites

- A 64-bit Android device (Termux has no x86_64 QEMU package for 32-bit ones) with at least 1 GB of memory to spare
- About 1 GB of free storage to begin with; the virtual disk can grow to 8 GB
- Termux and these packages:

```bash
pkg install qemu-system-x86-64-headless qemu-utils openssh curl
```

The script also runs on ordinary Linux with QEMU, `qemu-img`, `curl` and the OpenSSH client.

## Install

```bash
curl -fLO https://raw.githubusercontent.com/kubenoir/shell-utilities/main/linux-on-android/alpine-vm.sh
bash alpine-vm.sh install
```

The script downloads the ISO over HTTPS, checks its SHA-256 checksum, creates an SSH key and an empty disk, then boots the installer in your terminal. There:

1. Log in as `root`. The live system asks for no password.
2. Run `setup-alpine -f /dev/vdb`.
3. Type a strong root password when asked. It is the only question.
4. When the installation is complete, run `reboot`. This ends the VM and returns you to Termux.

`/dev/vdb` is a small read-only disk that holds the [answer file](https://docs.alpinelinux.org/user-handbook/0.1a/Installing/setup_alpine.html) written by the script: DHCP network, UTC time zone, OpenSSH with your key, and installation on `/dev/vda`, the virtual disk.

If the installation is interrupted, delete `disk.qcow2` from the VM directory and run `install` again.

## Start and stop

```bash
bash alpine-vm.sh start
```

The console of the VM appears in the terminal; log in as `root` with your password. Run `poweroff` in the VM to stop it. Ctrl-A X kills the VM without a clean shutdown.

Android may stop Termux in the background. Running `termux-wake-lock` first makes this less likely.

## SSH

With the VM running, open a second Termux session:

```bash
bash alpine-vm.sh ssh            # interactive shell
bash alpine-vm.sh ssh uname -a   # single command
```

## Docker

Run these in the VM:

```bash
apk add docker
rc-update add docker default
service docker start
docker run --rm hello-world
```

## Configuration

Set these environment variables before the command, for example `ALPINE_VM_SSH_PORT=2200 bash alpine-vm.sh start`. Use the same directory every time, and the same port for `start` and `ssh`.

| Variable | Default | Meaning |
|---|---|---|
| `ALPINE_VM_DIR` | `~/alpine-vm` | Directory for all files of the VM, absolute path |
| `ALPINE_VM_RAM` | `1024` | Memory in MiB |
| `ALPINE_VM_CPUS` | `1` | Number of virtual CPUs |
| `ALPINE_VM_DISK` | `8G` | Disk size, only for `install` |
| `ALPINE_VM_SSH_PORT` | `2222` | SSH port on the device, 1024 or higher |
| `ALPINE_VM_VERSION` | `3.25.1` | Alpine release, only for `install` |
| `ALPINE_VM_SHA256` | | Expected checksum of the ISO, only for `install` |

The checksum of the default release is stored in the script. For any other release the script uses `ALPINE_VM_SHA256`, or if that is empty, the checksum file published next to the ISO.

## Removal

Stop the VM, then delete its directory. This destroys everything in the VM:

```bash
rm -r ~/alpine-vm
```

## Security

- The SSH port listens on `127.0.0.1` only, so it is not reachable from the network. Other apps on the device can connect to it.
- Over SSH, `root` can log in only with the key, not with the password.
- The installer accepts an empty root password. Do not leave it empty, because the console would then let anyone in.
- The private key `id_ed25519` in the VM directory has no passphrase. Keep the directory in Termux's private storage, not on shared storage.
- The checksum file used for other releases comes from the same server as the ISO, so it detects a damaged download but not a compromised server.
- Install updates in the VM regularly with `apk upgrade --update-cache`. Alpine 3.25 is [supported until 1 November 2028](https://alpinelinux.org/releases/).

## Limits

- On a phone QEMU emulates the x86_64 processor in software, so the VM is much slower than the device itself.
- More virtual CPUs do not help on ARM devices: QEMU [runs them in turn on one thread](https://www.qemu.org/docs/master/devel/multi-thread-tcg.html), because ARM has a weaker memory model than x86.
- The VM has no graphical display.

## Sources

- Alpine Linux: [installation](https://wiki.alpinelinux.org/wiki/Installation), [Docker](https://wiki.alpinelinux.org/wiki/Docker), [`setup-alpine` source](https://gitlab.alpinelinux.org/alpine/alpine-conf/-/blob/3.23.0/setup-alpine.in)
- QEMU: [command-line options](https://www.qemu.org/docs/master/system/invocation.html)
- Termux: [QEMU package](https://github.com/termux/termux-packages/tree/master/packages/qemu-system-x86-64-headless)

## License

[MIT](LICENSE)
