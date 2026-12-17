#!/usr/bin/env python3
"""Idempotently patch the host grub-mkconfig scripts for a seamless Lumen boot.

1. /etc/grub.d/10_linux:
   Suppress the two terminal "Loading Linux ..." / "Loading initial ramdisk ..."
   echo lines. GRUB's gfxterm still takes over after the menu exits, but with
   no text output it shows the clean Lumen loading backdrop configured via
   `background_image` instead of a scrolling terminal.
2. /etc/grub.d/40_custom:
   Add a top-level `insmod gfxterm_background` + `background_image` for
   /usr/share/grub/themes/lumen/loading.jpg (generated from the Plymouth static
   splash so the GRUB -> kernel -> Plymouth handoff is visually continuous).
"""
from pathlib import Path

ECHO_LINE = "\techo\t'$(echo \"$message\" | grub_quote)'"


def patch_10_linux() -> None:
    path = Path("/etc/grub.d/10_linux")
    if not path.exists():
        print("patch-grub: /etc/grub.d/10_linux not found, skipping")
        return
    text = path.read_text()
    before = text
    if ECHO_LINE in text:
        text = text.replace(ECHO_LINE, "\t#")
    # Repair the earlier experimental ':' no-op replacement (GRUB has no ':'
    # command and prints a script error on screen).
    text = text.replace("\n\t:\n", "\n\t#\n")
    if text != before:
        path.write_text(text)
        print("patch-grub: suppressed GRUB loading echo lines in 10_linux")
    else:
        print("patch-grub: 10_linux already clean")
    old_submenu = "| grub_quote)' \\$menuentry_id_option 'gnulinux-advanced"
    new_submenu = "| grub_quote)' --class submenu \\$menuentry_id_option 'gnulinux-advanced"
    if old_submenu in text:
        text = text.replace(old_submenu, new_submenu)
        print("patch-grub: gave the Advanced options submenu its Lumen icon class")
    path.write_text(text)


def patch_30_uefi_firmware() -> None:
    path = Path("/etc/grub.d/30_uefi-firmware")
    if not path.exists():
        return
    text = path.read_text()
    old = "menuentry '$LABEL' \\$menuentry_id_option 'uefi-firmware'"
    new = "menuentry '$LABEL' --class uefi-firmware \\$menuentry_id_option 'uefi-firmware'"
    if old in text:
        path.write_text(text.replace(old, new))
        print("patch-grub: gave the UEFI Firmware Settings entry its Lumen icon class")


def patch_40_custom() -> None:
    marker = "# Lumen seamless loading backdrop"
    path = Path("/etc/grub.d/40_custom")
    if path.exists():
        text = path.read_text()
    else:
        text = "#!/bin/sh\nexec tail -n +3 $0\n"
    if marker in text:
        print("patch-grub: 40_custom already has loading backdrop")
        return
    block = (
        f"\n{marker} (shown after selecting an entry before the kernel handoff)\n"
        "insmod gfxterm_background\n"
        "background_image ($root)/usr/share/grub/themes/lumen/loading.jpg\n"
    )
    path.write_text(text.rstrip() + "\n" + block)
    print("patch-grub: added loading backdrop to 40_custom")


if __name__ == "__main__":
    patch_10_linux()
    patch_30_uefi_firmware()
    patch_40_custom()
