; Compiled by tool/package_windows.ps1 with Inno Setup 6.3+.
#if TargetArchitecture == "arm64"
  #define AllowedArchitecture "arm64"
  #define MinimumWindows "10.0.22000"
#elif TargetArchitecture == "x64"
  #define AllowedArchitecture "x64compatible"
  #define MinimumWindows "10.0.17763"
#elif TargetArchitecture == "universal"
  #define AllowedArchitecture "x64compatible or arm64"
  #define MinimumWindows "10.0.17763"
#else
  #error Unsupported TargetArchitecture
#endif

[Setup]
AppId={{B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0}
AppName=译员同传
AppVersion={#AppVersion}
AppVerName=译员同传 {#AppVersion}
VersionInfoVersion={#AppVersion}.{#BuildNumber}
DefaultDirName={localappdata}\Programs\SimultaneousInterpreter
DefaultGroupName=译员同传
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed={#AllowedArchitecture}
ArchitecturesInstallIn64BitMode={#AllowedArchitecture}
MinVersion={#MinimumWindows}
OutputDir={#OutputDir}
OutputBaseFilename={#PackageName}-setup
SetupIconFile={#SourcePath}..\..\apps\desktop\windows\runner\resources\app_icon.ico
#if TargetArchitecture == "universal"
UninstallDisplayIcon={app}\bin\{code:InstalledArchitecture}\simultaneous_interpreter.exe
#else
UninstallDisplayIcon={app}\simultaneous_interpreter.exe
#endif
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked

[Files]
#if TargetArchitecture == "universal"
Source: "{#X64SourceDir}\*"; DestDir: "{app}\bin\x64"; Check: not IsArm64; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#Arm64SourceDir}\*"; DestDir: "{app}\bin\arm64"; Check: IsArm64; Flags: ignoreversion recursesubdirs createallsubdirs
#else
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
#endif
Source: "{#WebViewBootstrapper}"; Flags: dontcopy

[Icons]
#if TargetArchitecture == "universal"
Name: "{autoprograms}\译员同传"; Filename: "{app}\bin\{code:InstalledArchitecture}\simultaneous_interpreter.exe"; WorkingDir: "{app}\bin\{code:InstalledArchitecture}"
Name: "{autodesktop}\译员同传"; Filename: "{app}\bin\{code:InstalledArchitecture}\simultaneous_interpreter.exe"; WorkingDir: "{app}\bin\{code:InstalledArchitecture}"; Tasks: desktopicon
#else
Name: "{autoprograms}\译员同传"; Filename: "{app}\simultaneous_interpreter.exe"
Name: "{autodesktop}\译员同传"; Filename: "{app}\simultaneous_interpreter.exe"; Tasks: desktopicon
#endif

[Run]
#if TargetArchitecture == "universal"
Filename: "{app}\bin\{code:InstalledArchitecture}\simultaneous_interpreter.exe"; WorkingDir: "{app}\bin\{code:InstalledArchitecture}"; Description: "Launch 译员同传"; Flags: nowait postinstall skipifsilent
#else
Filename: "{app}\simultaneous_interpreter.exe"; Description: "Launch 译员同传"; Flags: nowait postinstall skipifsilent
#endif

[Code]
#if TargetArchitecture == "universal"
function InstalledArchitecture(Param: String): String;
begin
  if IsArm64 then Result := 'arm64' else Result := 'x64';
end;

function InitializeSetup: Boolean;
var
  WindowsVersion: TWindowsVersion;
begin
  GetWindowsVersionEx(WindowsVersion);
  Result := not IsArm64 or (WindowsVersion.Build >= 22000);
  if not Result then
    MsgBox('The ARM64 version requires Windows 11 or newer.', mbError, MB_OK);
end;
#endif

function HasWebView2: Boolean;
var
  Version: String;
  Key: String;
begin
  Key := 'Software\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}';
  Result := (RegQueryStringValue(HKLM32, Key, 'pv', Version) and (Version <> '') and (Version <> '0.0.0.0'));
  if not Result then
    Result := (RegQueryStringValue(HKCU, Key, 'pv', Version) and (Version <> '') and (Version <> '0.0.0.0'));
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ResultCode: Integer;
begin
  Result := '';
  if not HasWebView2 then begin
    ExtractTemporaryFile('MicrosoftEdgeWebview2Setup.exe');
    if not Exec(ExpandConstant('{tmp}\MicrosoftEdgeWebview2Setup.exe'), '/silent /install', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
      Result := 'Could not start the Microsoft WebView2 Runtime installer.'
    else if not HasWebView2 then
      Result := 'WebView2 Runtime installation failed (code ' + IntToStr(ResultCode) + '). Connect to the Internet and retry, or install Microsoft Edge WebView2 Runtime manually.';
  end;
end;
