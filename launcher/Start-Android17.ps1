$ErrorActionPreference = "Stop"
$InstallRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$QemuExe = Join-Path $InstallRoot "QEMU\qemu-system-x86_64.exe"
$IsoPath = Join-Path $InstallRoot "images\android17.iso"
$DiskTemplate = Join-Path $InstallRoot "images\android17-disk-template.qcow2"
$StateRoot = Join-Path $env:LOCALAPPDATA "Android17-QEMU"
$DiskPath = Join-Path $StateRoot "android17-data.qcow2"
if (-not (Test-Path $QemuExe)) { throw "Bundled QEMU executable is missing: $QemuExe" }
if (-not (Test-Path $IsoPath)) { throw "Android 17 ISO is missing: $IsoPath" }
if (-not (Test-Path $DiskTemplate)) { throw "Virtual disk template is missing: $DiskTemplate" }
New-Item -ItemType Directory -Force -Path $StateRoot | Out-Null
if (-not (Test-Path $DiskPath)) { Copy-Item -LiteralPath $DiskTemplate -Destination $DiskPath }
$QemuDataDir = Join-Path $InstallRoot "QEMU\share\qemu"
$CommonArgs = @(
  "-L", $QemuDataDir,
  "-machine","q35,vmport=off","-m","4096","-smp","2","-cpu","max",
  "-device","virtio-vga","-display","sdl","-device","qemu-xhci",
  "-device","usb-mouse","-device","usb-kbd","-netdev","user,id=n",
  "-device","virtio-net-pci,netdev=n",
  "-drive","file=$IsoPath,media=cdrom,readonly=on","-boot","order=c,d,menu=on",
  "-drive","file=$DiskPath,if=none,id=d0","-device","ide-hd,drive=d0,bus=ide.1",
  "-name","Android 17 for Windows"
)
Write-Host "Starting Android 17 in QEMU..." -ForegroundColor Cyan
Write-Host "Guest profile: 2 vCPU / 4 GiB RAM. Writable disk: $DiskPath"
Write-Host "Trying Windows Hypervisor Platform (WHPX) first."
& $QemuExe "-accel" "whpx" @CommonArgs
$WHPXExit = $LASTEXITCODE
if ($WHPXExit -ne 0) {
  Write-Warning "WHPX could not start QEMU (exit code $WHPXExit). Retrying with software emulation (TCG)."
  & $QemuExe "-accel" "tcg" @CommonArgs
  if ($LASTEXITCODE -ne 0) { throw "QEMU failed with both WHPX and TCG. Exit code: $LASTEXITCODE" }
}
