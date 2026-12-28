[Setup]
AppId=AegisVault.Desktop
AppName=Aegis Vault
AppVersion={#AppVersion}
DefaultDirName={localappdata}\Programs\Aegis Vault
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build\dist
OutputBaseFilename=AegisVault-v{#AppVersion}-windows-setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\aegis_vault.exe
Compression=lzma2
SolidCompression=yes

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Aegis Vault"; Filename: "{app}\aegis_vault.exe"
