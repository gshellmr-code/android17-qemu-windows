$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$Root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$Work = Join-Path $Root "work"
$Stage = Join-Path $Work "stage"
$Output = Join-Path $Root "output"
$Downloads = Join-Path $Work "downloads"
Remove-Item -Recurse -Force $Work,$Output -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $Stage,$Output,$Downloads | Out-Null
$PreparedDisk = Join-Path $Root "prepared-disk\android17-data.qcow2"
if (-not (Test-Path $PreparedDisk)) { throw "Prepared GPT/EFI/ext4 guest disk artifact is missing: $PreparedDisk" }

$IsoName = "lineage-pc-combined-20261223-0927.iso"
$IsoUrl = "https://sourceforge.net/projects/capivaos/files/android-17/$IsoName/download"
$IsoChecksumUrl = "https://sourceforge.net/projects/capivaos/files/android-17/$IsoName.sha256/download"
$QemuName = "qemu-w64-setup-20261218.exe"
$QemuUrl = "https://qemu.weilnetz.de/w64/2026/$QemuName"
$QemuSha512 = "ce9e978ccf715a9cb987c7097ce7e99eb60567af771672eb215895943e89e3e0fa86dafa21394cd4dcfcb9b3f796515c43daa3dd1bef8983917bcc0466a6d2c8"
$IsoFile = Join-Path $Downloads "android17.iso"
$IsoHashFile = Join-Path $Downloads "android17.iso.sha256"
$QemuInstaller = Join-Path $Downloads $QemuName

Write-Host "Downloading pinned Android 17 x86_64 ISO..."
Invoke-WebRequest -Uri $IsoUrl -OutFile $IsoFile -MaximumRedirection 10
Invoke-WebRequest -Uri $IsoChecksumUrl -OutFile $IsoHashFile -MaximumRedirection 10
$HashText = Get-Content -LiteralPath $IsoHashFile -Raw
$IsoExpected = [regex]::Match($HashText, "(?i)\b[0-9a-f]{64}\b").Value.ToLowerInvariant()
if (-not $IsoExpected) { throw "Could not read SHA-256 from upstream ISO checksum file." }
$IsoActual = (Get-FileHash -LiteralPath $IsoFile -Algorithm SHA256).Hash.ToLowerInvariant()
if ($IsoActual -ne $IsoExpected) { throw "Android ISO SHA-256 mismatch. Expected $IsoExpected, got $IsoActual" }
Write-Host "Android ISO checksum verified: $IsoActual"

Write-Host "Downloading prebuilt Windows x64 QEMU 11.2.0..."
Invoke-WebRequest -Uri $QemuUrl -OutFile $QemuInstaller -MaximumRedirection 10
$QemuActual = (Get-FileHash -LiteralPath $QemuInstaller -Algorithm SHA512).Hash.ToLowerInvariant()
if ($QemuActual -ne $QemuSha512) { throw "QEMU installer SHA-512 mismatch. Expected $QemuSha512, got $QemuActual" }
Write-Host "QEMU installer checksum verified: $QemuActual"

$QemuDir = Join-Path $Stage "QEMU"
New-Item -ItemType Directory -Force -Path $QemuDir | Out-Null
$Install = Start-Process -FilePath $QemuInstaller -ArgumentList @("/S", "/D=$QemuDir") -Wait -PassThru
if ($Install.ExitCode -notin @(0,3010)) { throw "QEMU silent installation failed with exit code $($Install.ExitCode)" }
$QemuExe = Join-Path $QemuDir "qemu-system-x86_64.exe"
$QemuImg = Join-Path $QemuDir "qemu-img.exe"
if (-not (Test-Path $QemuExe)) {
  $found = Get-ChildItem -Path $QemuDir -Filter "qemu-system-x86_64.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($found) { $QemuExe = $found.FullName }
}
if (-not (Test-Path $QemuImg)) {
  $found = Get-ChildItem -Path $QemuDir -Filter "qemu-img.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($found) { $QemuImg = $found.FullName }
}
if (-not (Test-Path $QemuExe) -or -not (Test-Path $QemuImg)) { throw "QEMU install did not produce qemu-system-x86_64.exe and qemu-img.exe." }

Write-Host "QEMU version check:"
& $QemuExe --version
if ($LASTEXITCODE -ne 0) { throw "QEMU version check failed." }

$Smoke = Start-Process -FilePath $QemuExe -ArgumentList @(
  "-L",(Join-Path $QemuDir "share\qemu"),"-machine","q35","-accel","tcg","-m","512","-S","-display","none",
  "-nodefaults","-monitor","none","-serial","none"
) -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 5
if ($Smoke.HasExited) { throw "QEMU TCG smoke test exited early with code $($Smoke.ExitCode)." }
Stop-Process -Id $Smoke.Id -Force
Write-Host "Windows QEMU TCG runtime smoke test: PASS"

$ImagesDir = Join-Path $Stage "images"
$LauncherDir = Join-Path $Stage "launcher"
New-Item -ItemType Directory -Force -Path $ImagesDir,$LauncherDir | Out-Null
Copy-Item -LiteralPath $IsoFile -Destination (Join-Path $ImagesDir "android17.iso")
Copy-Item -LiteralPath (Join-Path $Root "launcher\Start-Android17.ps1") -Destination $LauncherDir
Copy-Item -LiteralPath (Join-Path $Root "launcher\Start-Android17.cmd") -Destination $LauncherDir
$DiskTemplate = Join-Path $ImagesDir "android17-disk-template.qcow2"
Copy-Item -LiteralPath $PreparedDisk -Destination $DiskTemplate
& $QemuImg info $DiskTemplate
if ($LASTEXITCODE -ne 0) { throw "Prepared qcow2 disk failed qemu-img validation." }

$Notices = @"
Android 17 QEMU for Windows - third-party components

Android image:
  CapivaOS / LineageOS 24.0 (Android 17), x86_64 PC image
  Upstream project: https://github.com/teamturnersolutions/CapivaOS-android_device_pc_x86_64
  Published image: https://sourceforge.net/projects/capivaos/files/android-17/
  Image filename: $IsoName
  SHA-256: $IsoActual
  The upstream image is redistributed unchanged. Its own applications and licensing remain those of upstream.

QEMU:
  QEMU for Windows x64, version 11.2.0
  Upstream binary page: https://qemu.weilnetz.de/w64/
  Installer filename: $QemuName
  SHA-512: $QemuActual
  QEMU is licensed under GPL-2.0-or-later. See the QEMU distribution's license files in the QEMU folder.

No user-supplied APK, demo APK, or separately downloaded APK is added or sideloaded by this package.
The Android ISO is an upstream prebuilt distribution and is not modified by this project.
"@
Set-Content -LiteralPath (Join-Path $Stage "THIRD-PARTY-NOTICES.txt") -Value $Notices -Encoding UTF8
$Manifest = @"
{
  "product": "Android 17 QEMU for Windows",
  "package_version": "0.1.0",
  "android_image": "$IsoName",
  "android_image_sha256": "$IsoActual",
  "qemu_version": "11.2.0",
  "qemu_installer": "$QemuName",
  "qemu_installer_sha512": "$QemuActual",
  "guest": { "architecture": "x86_64", "memory_mib": 4096, "vcpus": 2 },
  "boot_mode": "upstream live ISO; writable qcow2 disk attached",
  "apk_policy": "No separately supplied or sideloaded APK payloads"
}
"@
Set-Content -LiteralPath (Join-Path $Stage "build-manifest.json") -Value $Manifest -Encoding UTF8

# Headless Windows-runner boot attempt. It proves QEMU accepts and runs the ISO; it does not certify the GUI.
$BootLog = Join-Path $Output "android17-qemu-boot-attempt.log"
$BootIso = Join-Path $ImagesDir "android17.iso"
$Boot = Start-Process -FilePath $QemuExe -ArgumentList @(
  "-L",(Join-Path $QemuDir "share\qemu"),"-machine","q35,vmport=off","-accel","tcg","-m","4096","-smp","2","-cpu","max",
  "-vga","std","-display","none","-serial","file:$BootLog","-monitor","none",
  "-drive","file=$BootIso,media=cdrom,readonly=on","-drive","file=$DiskTemplate,if=none,id=d0","-device","ide-hd,drive=d0,bus=ide.1","-boot","order=c,d","-no-reboot"
) -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 90
if ($Boot.HasExited) { throw "QEMU exited during the 90-second Android ISO boot attempt (exit code $($Boot.ExitCode))." }
Stop-Process -Id $Boot.Id -Force
Write-Host "Android ISO boot attempt: QEMU remained running for 90 seconds; guest desktop not visually certified."

$ProgramFilesX86 = [Environment]::GetFolderPath("ProgramFilesX86")
$Iscc = Join-Path $ProgramFilesX86 "Inno Setup 6\ISCC.exe"
if (-not (Test-Path $Iscc)) { throw "Inno Setup compiler (ISCC.exe) is not installed." }
Write-Host "Packaging Setup.exe..."
& $Iscc (Join-Path $Root "installer\Android17.iss")
if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed with exit code $LASTEXITCODE." }
$Setup = Join-Path $Output "Android17-QEMU-Setup.exe"
if (-not (Test-Path $Setup)) { throw "Setup.exe was not created." }
$SetupInfo = Get-Item $Setup
Write-Host ("Setup.exe created: {0:N2} GiB" -f ($SetupInfo.Length / 1GB))
Write-Host "Checksum validation, QEMU smoke test, ISO boot attempt, and installer compilation: PASS"
