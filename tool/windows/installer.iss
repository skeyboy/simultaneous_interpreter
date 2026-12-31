#ifndef CompressionMethod
  #define CompressionMethod "lzma2/ultra64"
#endif
; Compiled by tool/package_windows.ps1 with Inno Setup 6.3+.
#ifndef BuildMode
  #define BuildMode "release"
#endif
#ifndef UpdateEnvironment
  #define UpdateEnvironment "production"
#endif
#if UpdateEnvironment == "production"
  #define EnvironmentSuffix ""
#else
  #define EnvironmentSuffix "-" + UpdateEnvironment
#endif
#if BuildMode == "debug"
  #define ProductMetadataTitle "Simultaneous Interpreter Debug"
  #define ProductFolder "SimultaneousInterpreterDebug"
  #define ProductAppId "50F8771A-88BB-4DCD-957F-7BDA23FB7214"
#else
  #define ProductMetadataTitle "Simultaneous Interpreter"
  #define ProductFolder "SimultaneousInterpreter"
  #define ProductAppId "B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0"
#endif
#ifndef AppIconSource
  #define AppIconSource SourcePath + "..\..\apps\desktop\windows\runner\resources\app_icon.ico"
#endif
; A content-specific path prevents Explorer from reusing the old exe icon cache
; after an upgrade, including a rebuild with the same application version.
#define AppIconName "pnuts-mic-" + LowerCase(GetSHA256OfFile(AppIconSource)) + ".ico"
#if TargetArchitecture == "arm64"
  #define AllowedArchitecture "arm64"
  #define MinimumWindows "10.0.22000"
  #define ArchitectureError "This is an ARM64-only installer. For Intel/AMD PCs, download the x64 or universal installer. 这是 ARM64 专用安装包；Intel/AMD 电脑请使用 x64 或 universal 安装包。"
#elif TargetArchitecture == "x64"
  #define AllowedArchitecture "x64compatible"
  #define MinimumWindows "10.0.17763"
  #define ArchitectureError "This installer requires x64-compatible Windows (Windows 10 1809+ on Intel/AMD, or Windows 11 on ARM). 需要支持 x64 的 Windows；不支持 32 位 Windows 或 Windows 10 ARM。"
#elif TargetArchitecture == "universal"
  #define AllowedArchitecture "x64compatible or arm64"
  #define MinimumWindows "10.0.17763"
  #define ArchitectureError "This installer supports Intel/AMD 64-bit Windows 10 1809+ and Windows 11 ARM64. 需要 Intel/AMD 64 位 Windows 10 1809+ 或 Windows 11 ARM64；不支持 32 位 Windows。"
#else
  #error Unsupported TargetArchitecture
#endif

[Setup]
AppId={{{#ProductAppId}}{#EnvironmentSuffix}
AppName={code:LocalizedProductTitle}
AppVersion={#AppVersion}
AppVerName={code:LocalizedProductTitle} {#AppVersion} ({#BuildMode})
VersionInfoVersion={#AppVersion}.{#BuildNumber}
VersionInfoDescription={#ProductMetadataTitle} Setup
VersionInfoProductName={#ProductMetadataTitle} [{#UpdateEnvironment}]
DefaultDirName={localappdata}\Programs\{#ProductFolder}{#EnvironmentSuffix}
DefaultGroupName={code:LocalizedProductTitle}
UninstallDisplayName={code:LocalizedProductTitle} {#AppVersion} ({#BuildMode})
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed={#AllowedArchitecture}
ArchitecturesInstallIn64BitMode={#AllowedArchitecture}
MinVersion={#MinimumWindows}
OutputDir={#OutputDir}
OutputBaseFilename={#PackageName}-setup
SetupIconFile={#AppIconSource}
UninstallDisplayIcon={app}\icons\{#AppIconName}
Compression={#CompressionMethod}
SolidCompression=yes
MergeDuplicateFiles=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "chinesesimplified"; MessagesFile: "languages\ChineseSimplified.isl"

[Messages]
; Inno's default mentions the Windows version even for CPU architecture errors.
WindowsVersionNotSupported={#ArchitectureError}

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"

[Files]
Source: "{#AppIconSource}"; DestDir: "{app}\icons"; DestName: "{#AppIconName}"; Flags: ignoreversion
#if TargetArchitecture == "universal"
#ifdef UniversalFilesInclude
; Content-identical files share a source but retain every destination/path.
#include UniversalFilesInclude
#else
Source: "{#X64SourceDir}\*"; DestDir: "{app}\bin\x64"; Check: not IsArm64; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#Arm64SourceDir}\*"; DestDir: "{app}\bin\arm64"; Check: IsArm64; Flags: ignoreversion recursesubdirs createallsubdirs
#endif
#else
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
#endif
Source: "{#WebViewBootstrapper}"; Flags: dontcopy

[InstallDelete]
; Generated Web resources must be replaced as a set during upgrades as well.
#if TargetArchitecture == "universal"
Type: filesandordirs; Name: "{app}\bin\x64\data\flutter_assets\assets\web"; Check: not IsArm64
Type: filesandordirs; Name: "{app}\bin\arm64\data\flutter_assets\assets\web"; Check: IsArm64
#else
Type: filesandordirs; Name: "{app}\data\flutter_assets\assets\web"
#endif

[Icons]
#if TargetArchitecture == "universal"
Name: "{autoprograms}\{code:LocalizedProductTitle}"; Filename: "{app}\bin\{code:InstalledArchitecture}\simultaneous_interpreter.exe"; WorkingDir: "{app}\bin\{code:InstalledArchitecture}"; IconFilename: "{app}\icons\{#AppIconName}"; IconIndex: 0
Name: "{autodesktop}\{code:LocalizedProductTitle}"; Filename: "{app}\bin\{code:InstalledArchitecture}\simultaneous_interpreter.exe"; WorkingDir: "{app}\bin\{code:InstalledArchitecture}"; IconFilename: "{app}\icons\{#AppIconName}"; IconIndex: 0; Tasks: desktopicon
#else
Name: "{autoprograms}\{code:LocalizedProductTitle}"; Filename: "{app}\simultaneous_interpreter.exe"; IconFilename: "{app}\icons\{#AppIconName}"; IconIndex: 0
Name: "{autodesktop}\{code:LocalizedProductTitle}"; Filename: "{app}\simultaneous_interpreter.exe"; IconFilename: "{app}\icons\{#AppIconName}"; IconIndex: 0; Tasks: desktopicon
#endif

[Run]
#if TargetArchitecture == "universal"
Filename: "{app}\bin\{code:InstalledArchitecture}\simultaneous_interpreter.exe"; WorkingDir: "{app}\bin\{code:InstalledArchitecture}"; Description: "{cm:LaunchProgram,{code:LocalizedProductTitle}}"; Flags: nowait postinstall skipifsilent; Check: ShouldLaunchApp
#else
Filename: "{app}\simultaneous_interpreter.exe"; Description: "{cm:LaunchProgram,{code:LocalizedProductTitle}}"; Flags: nowait postinstall skipifsilent; Check: ShouldLaunchApp
#endif

[Code]
function LocalizedProductTitle(Param: String): String;
var
  Language: Integer;
begin
  { Use Windows display language, not the installer selection or region. }
  Language := GetUILanguage;
  Result := 'Simultaneous Interpreter';
  if (Language and $3FF) = $04 then begin
    if ((Language shr 10) = 1) or ((Language shr 10) = 3) or
       ((Language shr 10) = 5) then Result := '譯員同傳'
    else Result := '译员同传';
  end;
#if BuildMode == "debug"
  Result := Result + ' Debug';
#endif
#if UpdateEnvironment != "production"
  Result := Result + ' ({#UpdateEnvironment})';
#endif
end;

procedure RemoveOldShortcut(Directory, Title: String);
var
  Path, Target: String;
  Shell, Link: Variant;
begin
  if Title = LocalizedProductTitle('') then exit;
  Path := Directory + '\' + Title + '.lnk';
  if not FileExists(Path) then exit;
  try
    Shell := CreateOleObject('WScript.Shell');
    Link := Shell.CreateShortcut(Path);
    Target := Link.TargetPath;
    { Only remove known names pointing at this installation. }
    if (CompareText(Target, ExpandConstant('{app}\simultaneous_interpreter.exe')) = 0) or
       (CompareText(Target, ExpandConstant('{app}\bin\x64\simultaneous_interpreter.exe')) = 0) or
       (CompareText(Target, ExpandConstant('{app}\bin\arm64\simultaneous_interpreter.exe')) = 0) then
      DeleteFile(Path);
  except
    Log('Could not inspect old shortcut: ' + Path);
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Titles: TArrayOfString;
  I: Integer;
begin
  if CurStep <> ssPostInstall then exit;
  SetArrayLength(Titles, 3);
  Titles[0] := '译员同传';
  Titles[1] := '譯員同傳';
  Titles[2] := 'Simultaneous Interpreter';
  for I := 0 to 2 do begin
#if BuildMode == "debug"
    Titles[I] := Titles[I] + ' Debug';
#endif
#if UpdateEnvironment != "production"
    Titles[I] := Titles[I] + ' ({#UpdateEnvironment})';
#endif
    RemoveOldShortcut(ExpandConstant('{autodesktop}'), Titles[I]);
    RemoveOldShortcut(ExpandConstant('{autoprograms}'), Titles[I]);
  end;
end;

function ShouldLaunchApp: Boolean;
begin
  { The update helper owns restart, so there must be no second launch. }
  Result := ExpandConstant('{param:APPUPDATE|0}') <> '1';
end;

#if TargetArchitecture == "universal"
function InstalledArchitecture(Param: String): String;
begin
  if IsArm64 then Result := 'arm64' else Result := 'x64';
end;

#endif

function CheckInstalledFile(Directory: String): String;
var
  FileName: String;
  Existing, Target: Int64;
  Environment: AnsiString;
begin
  Result := '';
  FileName := AddBackslash(Directory) + 'simultaneous_interpreter.exe';
  if not FileExists(FileName) then exit;
  if LoadStringFromFile(AddBackslash(Directory) + 'update-environment.txt', Environment) then begin
    if Trim(String(Environment)) <> '{#UpdateEnvironment}' then begin
      Result := '安装目录属于其他环境，请使用对应环境的安装包或选择空目录。';
      exit;
    end;
  end else if '{#UpdateEnvironment}' <> 'production' then begin
    Result := '旧版安装目录没有环境标识，请使用独立的安装目录。';
    exit;
  end;
  if not GetPackedVersion(FileName, Existing) or
     not StrToVersion('{#AppVersion}.{#BuildNumber}', Target) then begin
    Result := '无法读取版本信息。请先卸载原版本，再重新安装。';
    exit;
  end;
  if ComparePackedVersion(Existing, Target) > 0 then
    Result := '已安装版本 ' + VersionToStr(Existing) + ' 高于安装包版本 ' +
      VersionToStr(Target) + '，无法直接降级。请先在 Windows 设置的“已安装的应用”中卸载原版本，再运行此安装包。';
end;

function CheckInstallDirectory(Directory: String): String;
begin
  Result := CheckInstalledFile(Directory);
  if Result = '' then Result := CheckInstalledFile(AddBackslash(Directory) + 'bin\x64');
  if Result = '' then Result := CheckInstalledFile(AddBackslash(Directory) + 'bin\arm64');
end;

function InitializeSetup: Boolean;
var
  Directory, Reason: String;
  WindowsVersion: TWindowsVersion;
begin
  Result := False;
#if TargetArchitecture == "universal"
  GetWindowsVersionEx(WindowsVersion);
  if IsArm64 and (WindowsVersion.Build < 22000) then begin
    SuppressibleMsgBox('The ARM64 version requires Windows 11 or newer.', mbError, MB_OK, IDOK);
    exit;
  end;
#endif
  if RegQueryStringValue(HKCU64,
       'Software\Microsoft\Windows\CurrentVersion\Uninstall\{{#ProductAppId}}{#EnvironmentSuffix}_is1',
       'InstallLocation', Directory) and (Directory <> '') then begin
    Reason := CheckInstallDirectory(Directory);
    if Reason <> '' then begin
      Log('Update blocked: ' + Reason);
      SuppressibleMsgBox(Reason, mbError, MB_OK, IDOK);
      exit;
    end;
  end;
  Result := True;
end;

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
  Result := CheckInstallDirectory(ExpandConstant('{app}'));
  if Result <> '' then begin
    Log('Update blocked: ' + Result);
    exit;
  end;
  if not HasWebView2 then begin
    ExtractTemporaryFile('MicrosoftEdgeWebview2Setup.exe');
    if not Exec(ExpandConstant('{tmp}\MicrosoftEdgeWebview2Setup.exe'), '/silent /install', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
      Result := 'Could not start the Microsoft WebView2 Runtime installer.'
    else if not HasWebView2 then
      Result := 'WebView2 Runtime installation failed (code ' + IntToStr(ResultCode) + '). Connect to the Internet and retry, or install Microsoft Edge WebView2 Runtime manually.';
  end;
end;
