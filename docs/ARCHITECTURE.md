# Architecture

## Runtime model

The product is a packaged desktop launcher around QEMU. Android is a guest OS image; it is not installed into Windows and does not require a separate hypervisor VM wizard.

```text
Setup.exe
  ├─ Windows application / launcher
  ├─ QEMU for Windows (version and license recorded)
  ├─ UEFI firmware (license and provenance recorded)
  ├─ Android 17 x86_64 bootable virtual disk
  └─ default VM configuration
          |
          v
Windows launcher
  ├─ validates packaged assets
  ├─ checks WHPX availability
  ├─ starts QEMU with WHPX when usable
  ├─ falls back to TCG when acceleration is unavailable
  └─ stores guest data in a persistent user-writable disk
```

The final package should contain all required runtime components. The end user should not need to download an ISO, create a virtual disk, or understand QEMU arguments.

## Image pipeline

1. Pin the Android source repository and branch/commit.
2. Resolve the complete Android source manifest and all external dependencies.
3. Build the x86_64 Android system and kernel in a suitable Linux build environment.
4. Build or assemble a bootable disk using a documented, tested install/boot method.
5. Validate image format, architecture, boot files, and image checksums.
6. Boot-test the exact disk with QEMU software emulation in CI where practical.
7. Publish immutable build artifacts with provenance and checksums.

A full Android source build is resource-intensive. Do not assume a standard GitHub-hosted runner has enough memory, storage, or nested virtualization for a complete build. CI must distinguish source/image validation from an actual accelerated VM boot test.

## Windows runtime

- Primary acceleration candidate: Windows Hypervisor Platform (WHPX).
- Compatibility fallback: QEMU TCG software emulation.
- Initial guest budget: 2 vCPUs and 4096 MiB RAM. These are conservative defaults, not measured performance guarantees.
- Initial graphics path: conservative 2D display. VirGL/3D acceleration is a later capability and must not be required for first boot.
- Firmware: use a redistributable UEFI firmware build with its license and exact version recorded. Never silently assume a host firmware path.
- Storage: a prebuilt bootable base image plus a persistent writable guest disk. The exact overlay/clone strategy must be selected after validating the upstream install layout.

WHPX availability and successful QEMU startup are separate checks. If WHPX is unavailable or QEMU cannot initialize it, the launcher should offer or automatically use TCG rather than failing without explanation.

## Installer

The Windows installer is responsible for deploying the application, QEMU runtime, firmware, and Android image. It must:
- verify bundled asset checksums before first launch;
- install application/runtime files under Program Files;
- keep mutable VM state under the user's writable application-data directory;
- preserve the guest disk during application upgrades;
- provide an uninstall option that clearly distinguishes application files from user Android data;
- expose no APK installation or sideloading step.

The package size will be measured from real artifacts before selecting a distribution strategy. A one-file Setup.exe may be large; do not claim a small installer until measured.

## Release gates

A release cannot be called ready until all of these pass:

1. Android image is reproducibly built or fetched from a pinned, verifiable source.
2. Clean-image policy is checked; no extra/demo APK is added or sideloaded.
3. The prepared disk boots from a clean QEMU invocation.
4. Windows QEMU launches with WHPX on a supported host.
5. TCG fallback launches when WHPX is unavailable.
6. Persistent data survives guest shutdown and relaunch.
7. Installer installs, launches, upgrades without deleting user data, and uninstalls correctly.
8. Package licenses, provenance, and SHA-256 checksums are included.

## Current non-goals

- No Android APK supplied by the user is included.
- No Play Store or other extra APK is promised.
- No claim of 3D GPU acceleration on Intel UHD 620.
- No claim that GitHub-hosted CI can perform WHPX tests; WHPX validation must run on Windows.
