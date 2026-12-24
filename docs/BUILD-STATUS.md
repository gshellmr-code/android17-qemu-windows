# Build status and verified constraints

Last reviewed: 2026-12-24

## Confirmed from upstream source

Source: [teamturnersolutions/CapivaOS-android_device_pc_x86_64](https://github.com/teamturnersolutions/CapivaOS-android_device_pc_x86_64/tree/lineage-24.0), branch `lineage-24.0`.

- The README identifies the project as LineageOS 24.0 / Android 17 for x86_64 PCs.
- The README says the live ISO boots to the desktop in QEMU/KVM and identifies `virtio-vga-gl` as a checked graphics path.
- The README's status table says the installer is present but Android had not yet been booted after installation. This project therefore treats installed-disk boot as unverified.
- `iso/run_vm.sh` is a Bash script for Linux/QEMU/KVM and uses KVM-specific acceleration. It is not a Windows launcher and does not bundle QEMU.
- `iso/build_iso.py` expects an already-built Android system image and kernel, Secure Boot signing material, shim, and Linux host utilities such as GRUB tools, xorriso, mtools, dosfstools, and cpio. It assembles an ISO; it is not a self-contained Android source build.
- The upstream repository currently exposes no GitHub Releases and no GitHub Actions workflow runs, so there is no published prebuilt ISO artifact to consume directly.
- The upstream `PcInstaller` project says it runs inside the live ISO and installs Android into a folder on an existing partition. Its native installer copies the kernel, initrd and system image, then writes EFI/GRUB boot files and a boot entry. It does not provide a prebuilt QEMU qcow2 disk. This project must build and validate that disk preparation step rather than assume the live ISO itself is the final product.
- The upstream README says microG is included by default. Source inspection confirms the manifest includes `vendor/partner_gms`, and `lineage_pc_x86_64.mk` inherits `vendor/partner_gms/products/gms.mk` whenever that directory exists and `WITH_GMS != true`. To produce the requested clean image, the build pipeline must remove the `vendor/partner_gms` project and its microG remote from the local manifest before `repo sync`.
- The upstream README describes an optional vendor-provided Remote Desktop APK in a local-only `vendor/capivapp` folder. That folder is not part of the public local manifest; the build pipeline must verify it is absent and must not populate it.
- Android requires its own system applications. The clean-image rule means no extra/demo/user APK payloads, not an impossible APK-free Android operating system.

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
