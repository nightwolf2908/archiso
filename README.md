# coronarch

A custom Arch Linux ISO with an installer that sets up a complete GNOME desktop: packages, dotfiles, shortcuts and services. It is built with [archiso](https://wiki.archlinux.org/title/Archiso) from the official `releng` profile, so it also works as a rescue USB.

> [!WARNING]
> `coronarch-install` **erases the entire disk you select**. There is no dual-boot or manual partitioning support. Back up your data and try it in a virtual machine first.

## What you get

- GNOME on Wayland, with fish as the default shell
- Ghostty with the Starship prompt and JetBrainsMono Nerd Font
- `linux-zen` as the default kernel and `linux` as a fallback
- systemd-boot, an ext4 root, a 1 GB EFI partition and zram swap
- Docker, Podman, libvirt/QEMU, Nix and other development tools
- CPU microcode and graphics packages chosen for the detected hardware

Defaults to change if they don't suit you: Mexican Spanish (`es_MX.UTF-8`), Latin American keyboard and the `America/Monterrey` time zone. The installer's prompts are in Spanish.

## Requirements

- **To build:** Arch Linux, the `archiso` package, root access and several GB of free disk space
- **To install:** an x86_64 computer with UEFI, Secure Boot disabled, a disk of at least 40 GB and an internet connection (packages are downloaded during installation)

## Build the ISO

```bash
sudo pacman -S --needed archiso base-devel git go rust alsa-lib
./compilar-binarios.sh
sudo mkarchiso -v -r -w work -o out perfil
```

`compilar-binarios.sh` builds the latest version of six terminal programs and places them in the profile; the installer puts them in each new user's `~/.local/bin`. Run it as your normal user. It is optional: without it, the ISO simply won't include them. If you already use `rustup`, leave `rust` out of the first command.

| Command | Program |
|---|---|
| `cotorra` | [WhatsApp client](https://github.com/nightwolf2908/cotorra) |
| `deepseek` | [DeepSeek coding agent](https://github.com/nightwolf2908/deepseek-cli) (needs your own API key) |
| `pass` | [TermVault password manager](https://github.com/nightwolf2908/password-manager) |
| `yt2mp3` | [YouTube audio and video downloader](https://github.com/nightwolf2908/yt2mp3-cli) |
| `ms` | [Music player](https://github.com/nightwolf2908/music-ms-binary) |
| `fe` | [File explorer](https://github.com/nightwolf2908/fe-binary) |

The ISO is written to `out/`. `-r` deletes the temporary `work/` directory when the build finishes. If a previous build left a `work/` directory behind, remove it before rebuilding, or your changes may not be picked up:

```bash
findmnt -l | grep archiso/work   # must print nothing; if it does not, reboot first
sudo rm -rf work
```

(Adjust `archiso/work` if you cloned the project into a directory with another name.)

## Test it in QEMU

```bash
sudo pacman -S --needed qemu-desktop edk2-ovmf
mkdir -p vm
qemu-img create -f qcow2 vm/disk.qcow2 60G
cp /usr/share/edk2/x64/OVMF_VARS.4m.fd vm/vars.fd

qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 4G -vga virtio \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
  -drive if=pflash,format=raw,file=vm/vars.fd \
  -drive file=vm/disk.qcow2,if=virtio \
  -cdrom out/coronarch-YYYY.MM.DD-x86_64.iso
```

Replace the ISO name with yours. After installing, power off and run the same command without `-cdrom` to boot the installed system.

## Install

1. Write the ISO to a USB drive. **This erases the USB drive.** Find its name with `lsblk` and use the whole disk (`/dev/sdX`), not a partition (`/dev/sdX1`):

   ```bash
   sudo dd if=out/coronarch-YYYY.MM.DD-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
   ```

2. Boot from it in UEFI mode.
3. Connect to the internet. Ethernet works automatically; for Wi-Fi, run `iwctl station wlan0 connect YOUR_NETWORK`.
4. Run `coronarch-install`. It asks for a disk, username, hostname and password. Nothing is erased until you type the confirmation, for example `BORRAR sda`.
5. Reboot and remove the USB drive.
6. In the new desktop, run `coronarch-aur` as your normal user to install Google Chrome, yay and appimagetool from the AUR.

The root account is locked; use `sudo` for administration.

If the installation fails, the script prints the line and command that failed. To retry, run `umount -R /mnt` and then `coronarch-install`.

## Customize it

Files under `perfil/airootfs/` are copied to the root of the live system: `perfil/airootfs/etc/motd` becomes `/etc/motd`. Rebuild the ISO after any change.

### The installed system

Paths are relative to `perfil/airootfs/`.

| To change | Edit |
|---|---|
| Installed packages | `usr/share/coronarch/paquetes.txt` (one per line, official repositories only) |
| AUR packages | `usr/local/bin/coronarch-aur` |
| Time zone, language, console keyboard, minimum disk size | `ZONA`, `IDIOMA`, `TECLADO` and `MIN_GB` at the top of `usr/local/bin/coronarch-install` |
| Enabled services | `SERVICIOS` in `usr/local/bin/coronarch-install` |
| Programs in `~/.local/bin` | `compilar-binarios.sh`, in the project root |
| Terminal look | `usr/share/coronarch/skel/.config/ghostty/` and `starship.toml` next to it |
| Dotfiles | `usr/share/coronarch/skel/` (copied to each new user's home) |
| GNOME theme, shortcuts, desktop keyboard layout | `usr/share/coronarch/dconf/00-coronarch` |
| Partitions and filesystem | `preparar_disco` in `usr/local/bin/coronarch-install` |
| CPU and graphics packages | `paquetes_hardware` in the same script |
| Kernels and boot options | `instalar_arranque` in the same script |

Some settings depend on each other:

- If you remove a package, also remove its service from `SERVICIOS`; enabling a missing service stops the installation. Removing Docker or libvirt also means removing its group from the `useradd` line.
- If you change kernels, update both `paquetes.txt` and `instalar_arranque`.
- If you change the keyboard, update both `TECLADO` (console) and the dconf file (desktop).

To export your own GNOME settings, run `dconf dump /` and copy only the parts you want.

### The live ISO

Paths are relative to `perfil/`.

| To change | Edit |
|---|---|
| ISO name, compression, file permissions | `profiledef.sh` |
| Packages available in the live system | `packages.x86_64` |
| Live console keyboard | `airootfs/etc/vconsole.conf` |
| Welcome message | `airootfs/etc/motd` |
| UEFI boot menu | `efiboot/` |
| BIOS boot menu | `syslinux/` |

New scripts must be listed in `file_permissions` in `profiledef.sh` to be executable. The live system can boot in BIOS mode, but the installer requires UEFI.

**Never put passwords, SSH keys or tokens in the profile.** Anyone with the ISO can read them.
