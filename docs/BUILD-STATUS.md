# Build status and verified constraints

Last reviewed: 2026-12-24

## Confirmed from upstream source

Source: [teamturnersolutions/CapivaOS-android_device_pc_x86_64](https://github.com/teamturnersolutions/CapivaOS-android_device_pc_x86_64/tree/lineage-24.0), branch `lineage-24.0`.

- The README identifies the project as LineageOS 24.0 / Android 17 for x86_64 PCs.
- The README says the live ISO boots to the desktop in QEMU/KVM and identifies `virtio-vga-gl` as a checked graphics path.
- The README's status table says the installer is present but Android had not yet been booted after installation. This project therefore treats installed-disk boot as unverified.
- `iso/run_vm.sh` is a Bash script for Linux/QEMU/KVM and uses KVM-specific acceleration. It is not a Windows launcher and does not bundle QEMU.
- `iso/build_iso.py` expects an already-built Android system image and kernel, Secure Boot signing material, shim, and Linux host utilities such as GRUB tools, xorriso, mtools, dosfstools, and cpio. It assembles an ISO; it is not a self-contained Android source build.
- The upstream Android device-tree repository has no GitHub Release containing the ISO. However, the upstream maintainer publishes prebuilt ISO files on SourceForge. The package workflow pins `lineage-pc-combined-20261223-0927.iso` (listed at 2.9 GB on 2026-12-24) and downloads its matching `.sha256` file for verification. SourceForge README says this is now a single ISO and Google Apps are an add-on from the System Update app.
- The upstream `PcInstaller` project says it runs inside the live ISO and installs Android into a folder on an existing partition. Its native installer copies the kernel, initrd and system image, then writes EFI/GRUB boot files and a boot entry. It does not provide a prebuilt QEMU qcow2 disk. This project must build and validate that disk preparation step rather than assume the live ISO itself is the final product.
- The upstream README says microG is included by default. Source inspection confirms the manifest includes `vendor/partner_gms`, and `lineage_pc_x86_64.mk` inherits `vendor/partner_gms/products/gms.mk` whenever that directory exists and `WITH_GMS != true`. To produce the requested clean image, the build pipeline must remove the `vendor/partner_gms` project and its microG remote from the local manifest before `repo sync`.
- The upstream README describes an optional vendor-provided Remote Desktop APK in a local-only `vendor/capivapp` folder. That folder is not part of the public local manifest; the build pipeline must verify it is absent and must not populate it.
- Android requires its own system applications. The clean-image rule means no extra/demo/user APK payloads, not an impossible APK-free Android operating system.

## Not yet verified in this project

- Reproducible full Android build in GitHub Actions.
- A bootable installed qcow2/raw disk derived from the upstream project.
- Windows QEMU + WHPX boot on the user's physical PC. The Actions Windows runner tests QEMU TCG, not WHPX.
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


## Prebuilt package inputs (pinned 2026-12-24)

- Android ISO: `lineage-pc-combined-20261223-0927.iso`, published by the CapivaOS maintainer on SourceForge. The matching SHA-256 file is downloaded and verified during packaging. The ISO is redistributed unchanged; this repository does not add APKs or sideload anything.
- QEMU for Windows: `qemu-w64-setup-20261218.exe`, QEMU 11.2.0, SHA-512 `ce9e978ccf715a9cb987c7097ce7e99eb60567af771672eb215895943e89e3e0fa86dafa21394cd4dcfcb9b3f796515c43daa3dd1bef8983917bcc0466a6d2c8`.
- Disk layout script: upstream `iso/make_test_disk.sh`, pinned to commit `aff48c7c67903c94ac1825a40315770196fd0561`.
- GitHub Actions workflow: `.github/workflows/package-prebuilt.yml`, Windows 2022 packaging runner plus Linux disk-preparation runner.
- Validation boundary: Windows QEMU binary smoke test and a 90-second headless live-ISO boot attempt. This is not equivalent to a visible desktop boot test or a WHPX test on the user's laptop.
