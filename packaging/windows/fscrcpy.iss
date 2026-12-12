; fScrcpy Windows Installer Script (Inno Setup 6)
; Compiled via scripts/package_windows.ps1 or GitHub Actions release workflow.

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

#ifndef AppArch
  #define AppArch "x64"
#endif

#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif

#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif

#ifndef OutputBaseFilename
  #define OutputBaseFilename "fScrcpy-v" + AppVersion + "-windows-" + AppArch + "-setup"
#endif

[Setup]
AppId={{B4E6A2C9-7D1F-4B94-9E3A-3E1F7C8D9A21}
AppName=fScrcpy
AppVersion={#AppVersion}
AppVerName=fScrcpy {#AppVersion} ({#AppArch})
AppPublisher=phcbest
AppPublisherURL=https://github.com/phcbest/fScrcpy
AppSupportURL=https://github.com/phcbest/fScrcpy/issues
AppUpdatesURL=https://github.com/phcbest/fScrcpy/releases
DefaultDirName={autopf}\fScrcpy
DefaultGroupName=fScrcpy
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\fscrcpy.exe
UninstallDisplayName=fScrcpy {#AppVersion}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
CloseApplicationsFilter=*.exe
RestartApplications=no
#if AppArch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
#else
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#endif

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\fScrcpy"; Filename: "{app}\fscrcpy.exe"
Name: "{autodesktop}\fScrcpy"; Filename: "{app}\fscrcpy.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\fscrcpy.exe"; Description: "{cm:LaunchProgram,fScrcpy}"; Flags: nowait postinstall skipifsilent
