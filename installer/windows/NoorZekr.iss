#define AppName "NoorZekr"
#ifndef AppVersion
  #define AppVersion "3.7.3"
#endif
#ifndef BuildDir
  #define BuildDir "..\..\vendor\IQRA\iqra_app\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif
#ifndef VCRedistPath
  #define VCRedistPath "..\..\dist\vc_redist.x64.exe"
#endif

[Setup]
AppId={{A67C51D4-9A1B-4D4A-9D3B-1C42F0A7C3B8}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Arvin Kheradmand
AppPublisherURL=https://github.com/Arvinkheradmand/NoorZekr
AppSupportURL=https://github.com/Arvinkheradmand/NoorZekr/issues
DefaultDirName={autopf}\NoorZekr
DefaultGroupName=NoorZekr
UninstallDisplayName=NoorZekr
UninstallDisplayIcon={app}\NoorZekr.exe
SetupIconFile=..\..\vendor\IQRA\iqra_app\windows\runner\resources\app_icon.ico
OutputDir={#OutputDir}
OutputBaseFilename=NoorZekr-Setup-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
MinVersion=10.0.10240
DisableProgramGroupPage=yes
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#VCRedistPath}"; DestDir: "{tmp}"; Flags: deleteafterinstall

[Icons]
Name: "{autoprograms}\NoorZekr"; Filename: "{app}\NoorZekr.exe"
Name: "{autodesktop}\NoorZekr"; Filename: "{app}\NoorZekr.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"

[Run]
Filename: "{tmp}\vc_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Installing Microsoft Visual C++ runtime..."; Flags: waituntilterminated
Filename: "{app}\NoorZekr.exe"; Description: "Launch NoorZekr"; Flags: postinstall nowait skipifsilent
