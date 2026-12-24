# Build status and verified constraints

Last reviewed: 2026-12-24

## Confirmed from upstream source

Source: [teamturnersolutions/CapivaOS-android_device_pc_x86_64](https://github.com/teamturnersolutions/CapivaOS-android_device_pc_x86_64/tree/lineage-24.0), branch `lineage-24.0`.

- The README identifies the project as LineageOS 24.0 / Android 17 for x86_64 PCs.
- The README says the live ISO boots to the desktop in QEMU/KVM and identifies `virtio-vga-gl` as a checked graphics path.
- The README's status table says the installer is present but Android had not yet been booted after installation. This project therefore treats installed-disk boot as unverified.
- `iso/run_vm.sh` is a Bash script for Linux/QEMU/KVM and uses KVM-specific acceleration. It is not a Windows launcher and does not bundle QEMU.
- `iso/build_iso.py` expects an already-built Android system image and kernel, Secure Boot signing material, shim, and Linux host utilities such as GRUB tools, xorriso, mtools, dosfstools, and cpio. It assembles an ISO; it is not a self-contained Android source build.
- The upstream README says its default edition includes microG. That is an upstream OS composition choice and must be reviewed/documented; it is not an APK payload that this Windows packaging project should add.
- The upstream README describes an optional vendor-provided Remote Desktop APK that is not pushed to the public repository. Any build configuration used here must explicitly exclude that optional payload if the clean build contract requires it.

## Not yet verified in this project

- Reproducible full Android build in GitHub Actions.
- A bootable installed qcow2/raw disk derived from the upstream project.
- Windows QEMU + WHPX boot.
- QEMU TCG boot of the final disk.
- Intel UHD 620 graphics compatibility.
- Audio, networking, USB, clipboard, and display behavior on Windows.
- Final Setup.exe size and installation behavior.

## Host constraints for initial testing

The first target PC has an Intel Core i5-8265U, Intel UHD 620, and 8 GB installed RAM. Start with a 2-vCPU / 4-GiB guest profile. This leaves limited memory for Windows and QEMU, so a lower-memory profile may be needed. Actual performance must be measured.

WHPX is the intended Windows acceleration path, but it must be detected and tested on the target machine. TCG is the compatibility fallback and may be substantially slower.

## Decision log

| Decision | Reason |
|---|---|
| Keep upstream source separate and pinned | Avoid silently modifying or claiming ownership of upstream work |
| Do not add or sideload demo/user APKs | Matches the clean Android image requirement |
| Treat live ISO and installed disk as separate validation targets | Upstream explicitly reports different status for these paths |
| Start with WHPX plus TCG fallback | Windows-native acceleration with a compatibility route |
| Start with conservative 2D graphics | Do not make unverified VirGL support a boot requirement |
| Do not promise one-file installer size yet | QEMU, firmware, and Android image sizes have not been measured |
