; Instalátor Hulivy pro PC (Inno Setup 6). Nejdřív se musí exportovat build/Huliva.exe.
; ISCC.exe /DVerze=0.2.0 instalator\huliva.iss
#ifndef Verze
  #define Verze "0.2.0"
#endif

[Setup]
AppId={{6D3E0B52-8A1F-4C57-9B7E-2F4A6C1D9E30}
AppName=Huliva
AppVersion={#Verze}
AppPublisher=Huliva
DefaultDirName={autopf}\Huliva
DisableProgramGroupPage=yes
; Instaluje se jen pro přihlášeného uživatele, správce není potřeba.
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build
OutputBaseFilename=Huliva-Setup-{#Verze}
UninstallDisplayIcon={app}\Huliva.exe
Compression=lzma2/fast
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "cs"; MessagesFile: "compiler:Languages\Czech.isl"

[Tasks]
Name: "plocha"; Description: "{cm:CreateDesktopIcon}"

[Files]
Source: "..\build\Huliva.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Huliva"; Filename: "{app}\Huliva.exe"
Name: "{autodesktop}\Huliva"; Filename: "{app}\Huliva.exe"; Tasks: plocha

[Run]
Filename: "{app}\Huliva.exe"; Description: "{cm:LaunchProgram,Huliva}"; Flags: nowait postinstall skipifsilent
