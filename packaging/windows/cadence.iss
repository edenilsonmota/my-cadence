; Instalador do Windows (Inno Setup 6), só para o usuário atual: sem pedir administrador.
;   iscc /DAppVersion=2.1.0 /DBundle=<pasta Release> /DOutDir=<saída> cadence.iss
#define Id "com.nextinfor.mycadence"

[Setup]
; Não mudar: é como o Windows reconhece a atualização.
AppId={{6F0B7C5E-2D0B-4B5C-9C0B-0E3B6C1F9A57}
AppName=Cadence
AppVersion={#AppVersion}
AppPublisher=Nextinfor
AppPublisherURL=https://github.com/edenilsonmota/my-cadence
DefaultDirName={autopf}\Cadence
DefaultGroupName=Cadence
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; O app pode estar só na bandeja: pede para fechar antes de trocar os arquivos.
AppMutex=Local\{#Id}
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\my_cadence.exe
OutputDir={#OutDir}
OutputBaseFilename=cadence-{#AppVersion}-windows-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "pt"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "{#Bundle}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\Cadence"; Filename: "{app}\my_cadence.exe"; AppUserModelID: "{#Id}"
Name: "{autodesktop}\Cadence"; Filename: "{app}\my_cadence.exe"; AppUserModelID: "{#Id}"; Tasks: desktopicon

[Run]
Filename: "{app}\my_cadence.exe"; Description: "{cm:LaunchProgram,Cadence}"; Flags: nowait postinstall skipifsilent
