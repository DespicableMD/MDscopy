; Inno Setup script template (РїСЂРёРјРµСЂ)
[Setup]
AppName=MDscope
AppVersion=0.1.0
DefaultDirName={pf}\MDscope
DefaultGroupName=MDscope
OutputBaseFilename=MDscopeInstaller
Compression=lzma
SolidCompression=yes

[Files]
Source: "dist\mdscope.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "frontend\build\windows\runner\Release\*"; DestDir: "{app}\frontend"; Flags: ignoreversion recursesubdirs
Source: "backend\storage\*"; DestDir: "{app}\storage"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{group}\MDscope"; Filename: "{app}\mdscope.exe"
Name: "{commondesktop}\MDscope"; Filename: "{app}\mdscope.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop icon"; GroupDescription: "Additional icons:"
