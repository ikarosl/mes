@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul
set "ps=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "CLODOP_HOSTS_SCRIPT=%~f0"
if /i "%~1"=="--apply" goto apply

"%ps%" -NoProfile -Command "if (([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { exit 0 } else { exit 1 }"
if not errorlevel 1 goto apply
"%ps%" -NoProfile -Command "try { $p = Start-Process -FilePath $env:CLODOP_HOSTS_SCRIPT -ArgumentList '--apply' -Verb RunAs -Wait -PassThru -ErrorAction Stop } catch { Write-Host '未获得管理员权限。请右键脚本，选择「以管理员身份运行」。'; exit 1 }; exit $p.ExitCode"
set "result=%errorlevel%"
if not "%result%"=="0" pause
exit /b %result%

:apply
"%ps%" -NoProfile -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "$path = Join-Path ([Environment]::SystemDirectory) 'drivers\etc\hosts';" ^
  "$name = 'localhost.lodop.net'; $ip = '127.0.0.1';" ^
  "try {" ^
  "  $file = [IO.File]::Open($path, 'OpenOrCreate', 'ReadWrite', 'Read');" ^
  "  try {" ^
  "    $reader = [IO.StreamReader]::new($file, [Text.Encoding]::UTF8, $true, 1024, $true);" ^
  "    try { $content = $reader.ReadToEnd(); $encoding = $reader.CurrentEncoding } finally { $reader.Dispose() };" ^
  "    $found = $false;" ^
  "    foreach ($line in ($content -split '\r?\n')) {" ^
  "      $fields = (($line -split '#', 2)[0].Trim() -split '\s+');" ^
  "      if ($fields -notcontains $name) { continue };" ^
  "      if ($fields[0] -ne $ip) { throw ('hosts 中已有冲突记录，请核对：' + $line) };" ^
  "      $found = $true;" ^
  "    };" ^
  "    if ($found) { Write-Host '已存在正确的 hosts 记录。' } else {" ^
  "      $newline = [Environment]::NewLine;" ^
  "      $prefix = if ($content.Length -gt 0 -and -not $content.EndsWith([char]10)) { $newline } else { '' };" ^
  "      $bytes = $encoding.GetBytes($prefix + $ip + ' ' + $name + $newline);" ^
  "      $file.Position = $file.Length; $file.Write($bytes, 0, $bytes.Length);" ^
  "      Write-Host ('已添加 ' + $ip + ' ' + $name);" ^
  "    }" ^
  "  } finally { $file.Dispose() }" ^
  "} catch { Write-Host $_.Exception.Message; exit 1 }"
set "result=%errorlevel%"
if "%result%"=="0" echo 请刷新 MES，在「标签打印设置」中点击「重新检测」。
pause
exit /b %result%
