; Android 17 QEMU for Windows - installer definition
#define AppName "Android 17 QEMU"
#define AppVersion "0.1.0"
[Setup]
AppId={{D4A9B3C7-6D32-4A9C-8C6B-17A0D7F2A017}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Android 17 QEMU for Windows
DefaultDirName={autopf}\Android17QEMU
DefaultGroupName={#AppName}
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=admin
DisableProgramGroupPage=yes
OutputDir=..\output
OutputBaseFilename=Android17-QEMU-Setup
Compression=lzma2/fast
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName={#AppName}
SetupLogging=yes
CloseApplications=no
RestartIfNeededByRun=no
[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked
[Files]
Source: "..\work\stage\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\launcher\Start-Android17.cmd"; WorkingDir: "{app}\launcher"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\launcher\Start-Android17.cmd"; WorkingDir: "{app}\launcher"; Tasks: desktopicon
[Run]
Filename: "{app}\launcher\Start-Android17.cmd"; Description: "Launch Android 17"; Flags: postinstall nowait skipifsilent
