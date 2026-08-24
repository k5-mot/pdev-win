
[CmdletBinding()]
param(
  [string]$Root = '',

  [string]$PythonVersion = '3.13.15',

  [string]$NodejsVersion = '24.19.0',

  [string]$VSCodeVersion = 'stable',

  [switch]$Force,

  [switch]$ForceTools,

  [switch]$ForcePython,

  [switch]$ForceNode,

  [switch]$ForceVSCode
)

$script:ForceTools = [bool]$Force -or [bool]$ForceTools
$script:ForcePython = [bool]$Force -or [bool]$ForcePython
$script:ForceNode = [bool]$Force -or [bool]$ForceNode
$script:ForceVSCode = [bool]$Force -or [bool]$ForceVSCode

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {
}

$DesktopRoot = [Environment]::GetFolderPath('Desktop')
if ([string]::IsNullOrWhiteSpace($DesktopRoot)) {
  throw 'Could not resolve the Desktop folder with Known Folder API.'
}
if ([string]::IsNullOrWhiteSpace($Root)) {
  $Root = $DesktopRoot
}
$Root = [IO.Path]::GetFullPath($Root)
$PkgDir = Join-Path $Root '.local/pkg'
$OptDir = Join-Path $Root '.local/opt'
$BinDir = Join-Path $Root '.local/bin'
$ConfigDir = Join-Path $Root '.config'
$LogDir = Join-Path $Root '.local/logs'
$TmpDir = Join-Path $Root '.local/tmp'
$LogFile = Join-Path $LogDir ('install-v9-sepa-{0:yyyyMMdd-HHmmss-fffffff}-{1}.log' -f (Get-Date), $PID)
$VSCodeExtensions = @(
#   'ms-vscode-remote.vscode-remote-extensionpack',
#   'ms-vscode-remote.remote-wsl',
#   'ms-vscode-remote.remote-containers',
#   'ms-vscode.remote-server',
#   'ms-vscode-remote.remote-ssh',
#   'ms-vscode-remote.remote-ssh-edit',
#   'ms-vscode.remote-repositories',
#   'ms-vscode.remote-explorer'
  'ZooCodeOrganization.zoo-code',
  'zhuangtongfa.Material-theme',
  'pkief.material-icon-theme'
)
$DeprecatedVSCodeExtensionRecommendations = @(
  'openai.chatgpt',
  'anthropic.claude-code',
  'saoudrizwan.claude-dev'
)
$DefaultPortableTools = @(
  [ordered]@{ name='uv'; repo='astral-sh/uv'; tag='0.12.5'; assetName='uv-x86_64-pc-windows-msvc.zip'; exeName='uv.exe'; shimName='uv.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='jq'; repo='jqlang/jq'; tag='jq-1.8.2'; assetName='jq-windows-amd64.exe'; exeName='jq.exe'; shimName='jq.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='pandoc'; repo='jgm/pandoc'; tag='3.10.2'; assetName='pandoc-3.10.2-windows-x86_64.zip'; exeName='pandoc.exe'; shimName='pandoc.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='crane'; repo='google/go-containerregistry'; tag='v0.21.9'; assetName='go-containerregistry_Windows_x86_64.tar.gz'; exeName='crane.exe'; shimName='crane.cmd'; versionArgs=@('version') },
  [ordered]@{ name='bat'; repo='sharkdp/bat'; tag='v0.26.1'; assetName='bat-v0.26.1-x86_64-pc-windows-msvc.zip'; exeName='bat.exe'; shimName='bat.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='bottom'; repo='ClementTsang/bottom'; tag='0.14.8'; assetName='bottom_x86_64-pc-windows-msvc.zip'; exeName='btm.exe'; shimName='btm.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='delta'; repo='dandavison/delta'; tag='0.19.2'; assetName='delta-0.19.2-x86_64-pc-windows-msvc.zip'; exeName='delta.exe'; shimName='delta.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='dust'; repo='bootandy/dust'; tag='v1.2.5'; assetName='dust-v1.2.5-x86_64-pc-windows-msvc.zip'; exeName='dust.exe'; shimName='dust.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='fd'; repo='sharkdp/fd'; tag='v10.4.2'; assetName='fd-v10.4.2-x86_64-pc-windows-msvc.zip'; exeName='fd.exe'; shimName='fd.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='hyperfine'; repo='sharkdp/hyperfine'; tag='v1.20.0'; assetName='hyperfine-v1.20.0-x86_64-pc-windows-msvc.zip'; exeName='hyperfine.exe'; shimName='hyperfine.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='ripgrep'; repo='BurntSushi/ripgrep'; tag='15.2.0'; assetName='ripgrep-15.2.0-x86_64-pc-windows-msvc.zip'; exeName='rg.exe'; shimName='rg.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='zoxide'; repo='ajeetdsouza/zoxide'; tag='v0.10.0'; assetName='zoxide-0.10.0-x86_64-pc-windows-msvc.zip'; exeName='zoxide.exe'; shimName='zoxide.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='lsd'; repo='lsd-rs/lsd'; tag='v1.2.0'; assetName='lsd-v1.2.0-x86_64-pc-windows-msvc.zip'; exeName='lsd.exe'; shimName='lsd.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='broot'; repo='Canop/broot'; tag='v1.59.0'; assetName='broot_1.59.0.zip'; exeName='x86_64-pc-windows-gnu/broot.exe'; shimName='broot.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='xh'; repo='ducaale/xh'; tag='v0.26.2'; assetName='xh-v0.26.2-x86_64-pc-windows-msvc.zip'; exeName='xh.exe'; shimName='xh.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='sd'; repo='chmln/sd'; tag='v1.1.0'; assetName='sd-v1.1.0-x86_64-pc-windows-msvc.zip'; exeName='sd.exe'; shimName='sd.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='choose'; repo='theryangeary/choose'; tag='v1.3.7'; assetName='choose-x86_64-pc-windows-gnu.exe'; exeName='choose.exe'; shimName='choose.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='genact'; repo='svenstaro/genact'; tag='v1.5.1'; assetName='genact-1.5.1-x86_64-pc-windows-msvc.exe'; exeName='genact.exe'; shimName='genact.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='herdr'; repo='herdrdev/herdr'; tag='v0.8.2'; assetName='herdr-windows-x86_64.zip'; exeName='herdr.exe'; shimName='herdr.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='hunkdiff'; repo='modem-dev/hunk'; tag='v0.19.0'; assetName='hunkdiff-windows-x64.tar.gz'; exeName='hunk.exe'; shimName='hunk.cmd'; versionArgs=@('--version') },
  [ordered]@{ name='d2'; repo='d2lang/d2'; tag='v0.7.1'; assetName='d2-v0.7.1-windows-amd64.tar.gz'; exeName='d2-v0.7.1/bin/d2.exe'; shimName='d2.cmd'; versionArgs=@('version') }
)
$DefaultPipPackages = @(
  [ordered]@{ name='setuptools' },
  [ordered]@{ name='wheel' },
  [ordered]@{ name='python-docx' },
  [ordered]@{ name='pypdf' },
  [ordered]@{ name='Pillow' },
  [ordered]@{ name='graphifyy' }
)
$DefaultNpmPackages = @(
  [ordered]@{ name='cowsay' },
  [ordered]@{ name='@fission-ai/openspec@latest' }
)

<#
.SYNOPSIS
ログメッセージをコンソールとログファイルへ出力します。
.PARAMETER Message
出力するメッセージです。
.PARAMETER Level
ログレベルです。
.PARAMETER LogOnly
コンソールへ表示せずログファイルのみに出力します。
#>
function Write-Log {
    param(
    [Parameter(Mandatory)] [string]$Message,
    [ValidateSet('INFO','OK','WARN','ERROR','STEP')] [string]$Level = 'INFO',
    [switch]$LogOnly
  )
  $stamp = Get-Date -Format 'HH:mm:ss'
  $map = @{
    INFO  = @{ Color='Cyan' }
    OK    = @{ Color='Green' }
    WARN  = @{ Color='Yellow' }
    ERROR = @{ Color='Red' }
    STEP  = @{ Color='Magenta' }
  }
  $line = "[$stamp] [$Level] $Message"
  if (-not $LogOnly) {
    Write-Host $line -ForegroundColor $map[$Level].Color
  }
  try {
    if (Test-Path -LiteralPath $LogDir) {
      Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8 -ErrorAction Stop
    }
  } catch {
  }
}

<#
.SYNOPSIS
指定されたパスが Desktop 配下であることを検証します。
.PARAMETER Path
検証するパスです。
#>
function Assert-UnderDesktop {
    param([Parameter(Mandatory)][string]$Path)
  $full = [IO.Path]::GetFullPath($Path)
  $desktopFull = [IO.Path]::GetFullPath($DesktopRoot)
  if (-not $full.StartsWith($desktopFull, [StringComparison]::OrdinalIgnoreCase)) {
    throw "The install root must be under Desktop: $full"
  }
}

<#
.SYNOPSIS
指定されたディレクトリを必要に応じて作成します。
.PARAMETER Path
作成するディレクトリのパスです。
#>
function New-Directory {
    param([Parameter(Mandatory)][string]$Path)
  if (-not (Test-Path -LiteralPath $Path)) {
    New-Item -ItemType Directory -Force -Path $Path | Out-Null
  }
}

<#
.SYNOPSIS
指定されたパスがネットワークパスかどうかを判定します。
.PARAMETER Path
判定するパスです。
#>
function Test-NetworkPath {
    param([Parameter(Mandatory)][string]$Path)

  $full = [IO.Path]::GetFullPath($Path)
  if ($full.StartsWith('\\', [StringComparison]::Ordinal)) {
    return $true
  }

  try {
    $rootName = [IO.Path]::GetPathRoot($full).TrimEnd('\')
    $driveName = $rootName.TrimEnd(':')
    $drive = Get-PSDrive -Name $driveName -ErrorAction SilentlyContinue
    return ($null -ne $drive -and $drive.DisplayRoot)
  } catch {
    return $false
  }
}

<#
.SYNOPSIS
URL からファイルをダウンロードし、キャッシュ済みの場合は再利用します。
.PARAMETER Url
ダウンロード元 URL です。
.PARAMETER FileName
キャッシュ保存するファイル名です。
#>
function Download-FileCached {
    param(
    [Parameter(Mandatory)][string]$Url,
    [Parameter(Mandatory)][string]$FileName,
    [switch]$ForceRefresh
  )
  $dest = Join-Path $PkgDir $FileName
  if ((Test-Path -LiteralPath $dest) -and (-not $ForceRefresh)) {
    Write-Log "Using cached file: $FileName" 'OK'
    return $dest
  }
  Write-Log "Downloading: $Url" 'INFO'
  Invoke-WebRequest -Uri $Url -OutFile $dest -UseBasicParsing
  return $dest
}

<#
.SYNOPSIS
複数の候補 URL から最初に取得できたファイルをキャッシュします。
.PARAMETER Candidates
URL とファイル名を持つ候補一覧です。
.PARAMETER ErrorMessage
すべての候補が失敗した場合のエラーメッセージです。
#>
function Download-FirstAvailableCached {
    param(
    [Parameter(Mandatory)][object[]]$Candidates,
    [Parameter(Mandatory)][string]$ErrorMessage,
    [switch]$ForceRefresh
  )

  foreach ($candidate in $Candidates) {
    try {
      return Download-FileCached $candidate.Url $candidate.FileName -ForceRefresh:$ForceRefresh
    } catch {
      Write-Log "Download candidate failed: $($candidate.Url) ($($_.Exception.Message))" 'WARN'
    }
  }

  throw $ErrorMessage
}

<#
.SYNOPSIS
zip ファイルを展開先へクリーン展開します。
.PARAMETER ZipPath
展開する zip ファイルのパスです。
.PARAMETER Destination
展開先ディレクトリです。
#>
function Expand-ZipClean {
    param(
    [Parameter(Mandatory)][string]$ZipPath,
    [Parameter(Mandatory)][string]$Destination
  )
  $tmp = Join-Path $TmpDir ('portable-dev-' + [guid]::NewGuid().ToString('N'))
  if (Test-Path -LiteralPath $Destination) {
    Remove-Item -LiteralPath $Destination -Recurse -Force
  }
  New-Directory $Destination
  New-Directory $tmp
  try {
    Expand-Archive -LiteralPath $ZipPath -DestinationPath $tmp -Force
    $items = @(Get-ChildItem -LiteralPath $tmp)
    if ($items.Count -eq 1 -and $items[0].PSIsContainer) {
      Copy-Item -Path (Join-Path $items[0].FullName '*') -Destination $Destination -Recurse -Force
    } else {
      Copy-Item -Path (Join-Path $tmp '*') -Destination $Destination -Recurse -Force
    }
  } finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
  }
}

<#
.SYNOPSIS
tar.gz ファイルを展開先へクリーン展開します。
.PARAMETER ArchivePath
展開する tar.gz ファイルのパスです。
.PARAMETER Destination
展開先ディレクトリです。
#>
function Expand-TarGzClean {
    param(
    [Parameter(Mandatory)][string]$ArchivePath,
    [Parameter(Mandatory)][string]$Destination
  )
  $tmp = Join-Path $TmpDir ('portable-dev-' + [guid]::NewGuid().ToString('N'))
  if (Test-Path -LiteralPath $Destination) {
    Remove-Item -LiteralPath $Destination -Recurse -Force
  }
  New-Directory $Destination
  New-Directory $tmp
  try {
    Invoke-Checked -FilePath 'tar.exe' -Arguments @('-xzf', $ArchivePath, '-C', $tmp) -LogOnly
    $items = @(Get-ChildItem -LiteralPath $tmp)
    if ($items.Count -eq 1 -and $items[0].PSIsContainer) {
      Copy-Item -Path (Join-Path $items[0].FullName '*') -Destination $Destination -Recurse -Force
    } else {
      Copy-Item -Path (Join-Path $tmp '*') -Destination $Destination -Recurse -Force
    }
  } finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
  }
}

<#
.SYNOPSIS
外部コマンドを実行し、終了コードを検証します。
.PARAMETER FilePath
実行するファイルのパスです。
.PARAMETER Arguments
コマンド引数です。
.PARAMETER WorkingDirectory
実行時の作業ディレクトリです。
.PARAMETER LogOnly
標準出力と標準エラーをログファイルのみに記録します。
#>
function Invoke-Checked {
    param(
    [Parameter(Mandatory)][string]$FilePath,
    [string[]]$Arguments = @(),
    [string]$WorkingDirectory = $Root,
    [switch]$LogOnly
  )
  Write-Log "Running: $FilePath $($Arguments -join ' ')" 'INFO' -LogOnly:$LogOnly
  if (-not $LogOnly) {
    $p = Start-Process -FilePath $FilePath -ArgumentList $Arguments -WorkingDirectory $WorkingDirectory -Wait -PassThru -NoNewWindow
    if ($p.ExitCode -ne 0) { throw "Command failed with ExitCode=$($p.ExitCode): $FilePath" }
    return
  }

  $stdout = Join-Path $TmpDir ('process-{0}-stdout.log' -f [guid]::NewGuid().ToString('N'))
  $stderr = Join-Path $TmpDir ('process-{0}-stderr.log' -f [guid]::NewGuid().ToString('N'))
  try {
    $p = Start-Process -FilePath $FilePath -ArgumentList $Arguments -WorkingDirectory $WorkingDirectory -Wait -PassThru -NoNewWindow -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    foreach ($path in @($stdout, $stderr)) {
      if (Test-Path -LiteralPath $path) {
        $content = Get-Content -LiteralPath $path -ErrorAction SilentlyContinue
        if ($content) {
          Add-Content -LiteralPath $LogFile -Value $content -Encoding UTF8 -ErrorAction SilentlyContinue
        }
      }
    }
    if ($p.ExitCode -ne 0) { throw "Command failed with ExitCode=$($p.ExitCode): $FilePath" }
  } finally {
    Remove-Item -LiteralPath $stdout -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $stderr -Force -ErrorAction SilentlyContinue
  }
}

<#
.SYNOPSIS
バージョン文字列に v 接頭辞を付けたタグ名を返します。
.PARAMETER Version
変換するバージョン文字列です。
#>
function Get-VersionTag {
    param([Parameter(Mandatory)][string]$Version)
  if ($Version.StartsWith('v')) { return $Version }
  return "v$Version"
}

<#
.SYNOPSIS
Python embeddable zip を展開して portable Python を構成します。
.PARAMETER Destination
Python のインストール先ディレクトリです。
.PARAMETER Version
インストールする Python のバージョンです。
#>
function Install-PythonEmbedded {
    param(
    [Parameter(Mandatory)][string]$Destination,
    [Parameter(Mandatory)][string]$Version,
    [switch]$ForceRefresh
  )
  Write-Log "Installing Python $Version to: $Destination" 'STEP'
  $pyCompact = $Version.Replace('.', '')
  $zip = Download-FirstAvailableCached `
    -Candidates @(
      [pscustomobject]@{
        Url = "https://www.python.org/ftp/python/$Version/python-$Version-embed-amd64.zip"
        FileName = "python-$Version-embed-amd64.zip"
      },
      [pscustomobject]@{
        Url = "https://www.python.org/ftp/python/$Version/python-$Version-embeddable-amd64.zip"
        FileName = "python-$Version-embeddable-amd64.zip"
      }
    ) `
    -ErrorMessage "Could not find the Windows embeddable zip for Python $Version. Specify a version that provides python-$Version-embed-amd64.zip or python-$Version-embeddable-amd64.zip at https://www.python.org/ftp/python/$Version/." `
    -ForceRefresh:$ForceRefresh
  Expand-ZipClean $zip $Destination
  New-Directory (Join-Path $Destination 'Lib/site-packages')

  $pth = Get-ChildItem -LiteralPath $Destination -Filter 'python*._pth' | Select-Object -First 1
  if ($null -ne $pth) {
    $pthLines = @()
    $pthLines = @([System.IO.File]::ReadAllLines($pth.FullName))
    $updated = New-Object 'System.Collections.Generic.List[string]'
    $hasSitePackages = $false
    $hasImportSite = $false

    foreach ($line in $pthLines) {
      $normalized = $line.Trim() -replace '/', '\'
      if ($normalized -ieq 'Lib\site-packages') { $hasSitePackages = $true }
      if ($normalized -ieq 'import site') { $hasImportSite = $true }
      if ($normalized -ieq '#import site') {
        if (-not $hasSitePackages) {
          $updated.Add('Lib\site-packages') | Out-Null
          $hasSitePackages = $true
        }
        $updated.Add('import site') | Out-Null
        $hasImportSite = $true
      } else {
        $updated.Add($line) | Out-Null
      }
    }

    if (-not $hasSitePackages) { $updated.Add('Lib\site-packages') | Out-Null }
    if (-not $hasImportSite) { $updated.Add('import site') | Out-Null }
    Set-Content -LiteralPath $pth.FullName -Value $updated.ToArray() -Encoding ASCII
  }

  New-Directory (Join-Path $ConfigDir 'pip')
  $pipIni = Join-Path $ConfigDir 'pip/pip.ini'
  Set-Content -LiteralPath $pipIni -Encoding ASCII -Value @"
[global]
disable-pip-version-check = true
no-build-isolation = true
"@
}

<#
.SYNOPSIS
PyPI から取得した pip wheel を一時展開して site-packages へコピーします。
.PARAMETER PythonExe
pip を導入する Python 実行ファイルのパスです。
#>
function Install-PipFromWheel {
    param([Parameter(Mandatory)][string]$PythonExe)
  Write-Log "Installing latest pip wheel into site-packages" 'STEP'
  $metaUrl = 'https://pypi.org/pypi/pip/json'
  $meta = Invoke-RestMethod -Uri $metaUrl
  $wheel = $meta.urls | Where-Object { $_.packagetype -eq 'bdist_wheel' -and $_.filename -like 'pip-*-py3-none-any.whl' } | Select-Object -First 1
  if ($null -eq $wheel) { throw 'Could not find a pip wheel.' }
  $pipWheel = Download-FileCached $wheel.url $wheel.filename -ForceRefresh

  $pythonDir = Split-Path -Parent $PythonExe
  $sitePackages = Join-Path $pythonDir 'Lib/site-packages'
  $scriptsDir = Join-Path $pythonDir 'Scripts'
  New-Directory $sitePackages
  New-Directory $scriptsDir

  Get-ChildItem -LiteralPath $sitePackages -Filter 'pip*' -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -eq 'pip' -or $_.Name -like 'pip-*.dist-info' } |
    Remove-Item -Recurse -Force

  $pipExtractDir = Join-Path $TmpDir ('pip-wheel-' + [guid]::NewGuid().ToString('N'))
  New-Directory $pipExtractDir
  try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($pipWheel, $pipExtractDir)
    Get-ChildItem -LiteralPath $pipExtractDir -Force |
      Copy-Item -Destination $sitePackages -Recurse -Force
  } finally {
    Remove-Item -LiteralPath $pipExtractDir -Recurse -Force -ErrorAction SilentlyContinue
  }

  $pipCmd = Join-Path $scriptsDir 'pip.cmd'
  $pipCmdBody = @"
@echo off
setlocal
set "PYTHON_EXE=%~dp0..\python.exe"
"%PYTHON_EXE%" -m pip %*
exit /b %ERRORLEVEL%
"@
  Set-Content -LiteralPath $pipCmd -Value $pipCmdBody -Encoding ASCII

  & $PythonExe -m pip --version
  if ($LASTEXITCODE -ne 0) { throw "pip wheel installation failed. ExitCode=$LASTEXITCODE" }
}

<#
.SYNOPSIS
Node.js の Windows zip を展開します。
.PARAMETER Destination
Node.js のインストール先ディレクトリです。
.PARAMETER Version
インストールする Node.js のバージョンです。
#>
function Install-NodeZip {
    param(
    [Parameter(Mandatory)][string]$Destination,
    [Parameter(Mandatory)][string]$Version,
    [switch]$ForceRefresh
  )
  Write-Log "Installing Node.js $Version to: $Destination" 'STEP'
  $tag = Get-VersionTag $Version
  $url = "https://nodejs.org/dist/$tag/node-$tag-win-x64.zip"
  $zip = Download-FileCached $url "node-$tag-win-x64.zip" -ForceRefresh:$ForceRefresh
  Expand-ZipClean $zip $Destination
}

<#
.SYNOPSIS
GitHub Releases の portable asset をダウンロードして配置します。
.PARAMETER Name
ツール名です。
.PARAMETER Repo
owner/name 形式の GitHub repository 名です。
.PARAMETER Tag
ダウンロード対象の release tag です。
.PARAMETER AssetName
ダウンロード対象の asset 名です。
.PARAMETER Destination
インストール先ディレクトリです。
.PARAMETER ExeName
配置後の実行ファイル名です。archive 内の相対パスを指定できます。
#>
function Install-GitHubPortableTool {
    param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$Repo,
    [Parameter(Mandatory)][string]$Tag,
    [Parameter(Mandatory)][string]$AssetName,
    [Parameter(Mandatory)][string]$Destination,
    [Parameter(Mandatory)][string]$ExeName,
    [switch]$ForceRefresh
  )

  Write-Log "Installing $Name from GitHub Releases to: $Destination" 'STEP'
  Write-Log "$Name release asset: $Tag / $AssetName" 'INFO'
  if ($Tag -in @('latest','stable')) { throw "$Name must use a fixed release tag, not '$Tag'." }
  $url = "https://github.com/$Repo/releases/download/$Tag/$AssetName"
  $cacheName = "$Name-$Tag-$AssetName"
  $download = Download-FileCached $url $cacheName -ForceRefresh:$ForceRefresh

  if ($AssetName.EndsWith('.exe', [StringComparison]::OrdinalIgnoreCase) -or
      (-not ($AssetName -match '\.(zip|tar\.gz)$'))) {
    New-Directory $Destination
    Copy-Item -LiteralPath $download -Destination (Join-Path $Destination $ExeName) -Force
    return [pscustomobject]@{ Name=$Name; Success=$true; Reason='' }
  }

  if ($AssetName.EndsWith('.zip', [StringComparison]::OrdinalIgnoreCase)) {
    Expand-ZipClean $download $Destination
    $expected = Join-Path $Destination $ExeName
    if (-not (Test-Path -LiteralPath $expected)) {
      throw "Expected executable was not found for ${Name}: $expected"
    }
    return [pscustomobject]@{ Name=$Name; Success=$true; Reason='' }
  }

  if ($AssetName.EndsWith('.tar.gz', [StringComparison]::OrdinalIgnoreCase)) {
    Expand-TarGzClean $download $Destination
    $expected = Join-Path $Destination $ExeName
    if (-not (Test-Path -LiteralPath $expected)) {
      throw "Expected executable was not found for ${Name}: $expected"
    }
    return [pscustomobject]@{ Name=$Name; Success=$true; Reason='' }
  }

  $reason = "asset '$AssetName' is not a supported portable .zip, .tar.gz, or .exe"
  Write-Log "$Name was skipped: $reason." 'WARN'
  return [pscustomobject]@{ Name=$Name; Success=$false; Reason=$reason }
}

<#
.SYNOPSIS
GitHub Releases から portable CLI tools をまとめてインストールします。
.PARAMETER Tools
portable CLI tool manifest です。
.PARAMETER Destinations
ツール名とインストール先ディレクトリの対応表です。
#>
function Install-PortableCliTools {
    param(
    [Parameter(Mandatory)][object[]]$Tools,
    [Parameter(Mandatory)][hashtable]$Destinations,
    [switch]$ForceRefresh
  )

  $failures = New-Object 'System.Collections.Generic.List[object]'
  foreach ($tool in $Tools) {
    try {
      $result = Install-GitHubPortableTool `
        -Name $tool.name `
        -Repo $tool.repo `
        -Tag $tool.tag `
        -AssetName $tool.assetName `
        -Destination $Destinations[$tool.name] `
        -ExeName $tool.exeName `
        -ForceRefresh:$ForceRefresh
      if (-not $result.Success) {
        $failures.Add($result) | Out-Null
      }
    } catch {
      $failures.Add([pscustomobject]@{ Name=$tool.name; Success=$false; Reason=$_.Exception.Message }) | Out-Null
      Write-Log "$($tool.name) failed: $($_.Exception.Message)" 'WARN'
    }
  }

  if ($failures.Count -gt 0) {
    foreach ($failure in $failures) {
      Write-Log "Portable tool failure: $($failure.Name): $($failure.Reason)" 'WARN'
    }
    $names = ($failures | ForEach-Object { $_.Name }) -join ', '
    throw "Portable CLI tools failed: $names"
  }
}

<#
.SYNOPSIS
pip package manifest に従って Python packages をインストールします。
.PARAMETER PipCmd
pip command wrapper のパスです。
.PARAMETER Packages
pip package manifest です。
#>
function Install-PipPackages {
    param(
    [Parameter(Mandatory)][string]$PipCmd,
    [Parameter(Mandatory)][object[]]$Packages
  )

  $packageNames = @($Packages | ForEach-Object { $_.name } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
  if ($packageNames.Count -eq 0) {
    Write-Log 'No pip packages configured; skipping.' 'INFO' -LogOnly
    return
  }

  Write-Log "pip packages installing: $($packageNames -join ', ')" 'STEP' -LogOnly
  Invoke-Checked -FilePath $PipCmd -Arguments (@('install', '--no-warn-script-location', '--no-cache-dir') + $packageNames) -LogOnly
}

<#
.SYNOPSIS
npm package manifest に従って global npm packages をインストールします。
.PARAMETER NpmCmd
npm command wrapper のパスです。
.PARAMETER Packages
npm package manifest です。
#>
function Install-NpmGlobalPackages {
    param(
    [Parameter(Mandatory)][string]$NpmCmd,
    [Parameter(Mandatory)][object[]]$Packages
  )

  $packageNames = @($Packages | ForEach-Object { $_.name } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
  if ($packageNames.Count -eq 0) {
    Write-Log 'No npm packages configured; skipping.' 'INFO' -LogOnly
    return
  }

  Write-Log "npm packages installing globally: $($packageNames -join ', ')" 'STEP' -LogOnly
  Invoke-Checked -FilePath $NpmCmd -Arguments (@('install', '-g') + $packageNames) -LogOnly
}

<#
.SYNOPSIS
VSCode の portable archive を展開して data ディレクトリを作成します。
.PARAMETER Destination
VSCode のインストール先ディレクトリです。
.PARAMETER Version
インストールする VSCode のバージョンです。
#>
function Install-VSCodeZip {
    param(
    [Parameter(Mandatory)][string]$Destination,
    [Parameter(Mandatory)][string]$Version,
    [switch]$ForceRefresh
  )
  Write-Log "Installing VSCode $Version to: $Destination" 'STEP'
  $versionSegment = if ($Version -in @('stable','latest')) { 'latest' } else { $Version }
  $url = "https://update.code.visualstudio.com/$versionSegment/win32-x64-archive/stable"
  $zip = Download-FileCached $url "vscode-$versionSegment-win32-x64-archive.zip" -ForceRefresh:$ForceRefresh
  $dataDir = Join-Path $Destination 'data'
  $dataBackupDir = $null
  if (Test-Path -LiteralPath $dataDir) {
    $dataBackupDir = Join-Path $TmpDir ('vscode-data-' + [guid]::NewGuid().ToString('N'))
    Write-Log "Preserving existing VSCode portable data: $dataDir" 'INFO'
    Move-Item -LiteralPath $dataDir -Destination $dataBackupDir -Force
  }

  try {
    Expand-ZipClean $zip $Destination
    if ($null -ne $dataBackupDir -and (Test-Path -LiteralPath $dataBackupDir)) {
      $restoredDataDir = Join-Path $Destination 'data'
      if (Test-Path -LiteralPath $restoredDataDir) {
        Remove-Item -LiteralPath $restoredDataDir -Recurse -Force
      }
      Move-Item -LiteralPath $dataBackupDir -Destination $restoredDataDir -Force
    }
  } catch {
    $installError = $_
    if ($null -ne $dataBackupDir -and (Test-Path -LiteralPath $dataBackupDir)) {
      try {
        New-Directory $Destination
        $restoredDataDir = Join-Path $Destination 'data'
        if (Test-Path -LiteralPath $restoredDataDir) {
          Remove-Item -LiteralPath $restoredDataDir -Recurse -Force
        }
        Move-Item -LiteralPath $dataBackupDir -Destination $restoredDataDir -Force
      } catch {
        Write-Log "Could not restore VSCode portable data from backup: $dataBackupDir ($($_.Exception.Message))" 'WARN'
      }
    }
    throw $installError
  }

  New-Directory (Join-Path $Destination 'data')
  New-Directory (Join-Path $Destination 'data/user-data/User')
  New-Directory (Join-Path $Destination 'data/extensions')
}

function ConvertTo-OrderedHashtable {
  param([AllowNull()][object]$Value)

  if ($null -eq $Value) { return $null }
  if ($Value -is [string]) { return $Value }
  if ($Value -is [System.Collections.IDictionary]) {
    $result = [ordered]@{}
    foreach ($key in $Value.Keys) {
      $result[$key] = ConvertTo-OrderedHashtable $Value[$key]
    }
    return $result
  }
  if ($Value -is [System.Collections.IEnumerable] -and -not ($Value -is [string])) {
    return @($Value | ForEach-Object { ConvertTo-OrderedHashtable $_ })
  }

  $properties = @($Value.PSObject.Properties | Where-Object { $_.MemberType -in @('NoteProperty','Property') })
  if ($properties.Count -gt 0) {
    $result = [ordered]@{}
    foreach ($property in $properties) {
      $result[$property.Name] = ConvertTo-OrderedHashtable $property.Value
    }
    return $result
  }

  return $Value
}

function Read-JsonObjectFile {
    param([Parameter(Mandatory)][string]$Path)

  if (-not (Test-Path -LiteralPath $Path)) {
    return [ordered]@{}
  }

  try {
    $content = Get-Content -LiteralPath $Path -Raw
    if ([string]::IsNullOrWhiteSpace($content)) {
      return [ordered]@{}
    }

    $json = $content | ConvertFrom-Json
    $map = ConvertTo-OrderedHashtable $json
    if ($map -is [System.Collections.IDictionary]) {
      return $map
    }
  } catch {
    Write-Log "Could not parse existing JSON; leaving it unchanged: $Path ($($_.Exception.Message))" 'WARN'
    return $null
  }

  Write-Log "Existing JSON root is not an object; leaving it unchanged: $Path" 'WARN'
  return $null
}

<#
.SYNOPSIS
VSCode portable mode 用の settings.json を生成します。
.PARAMETER VSCodeDir
VSCode のインストール先ディレクトリです。
.PARAMETER PowerShellPathEntries
PowerShell 用 PATH に追加するディレクトリ一覧です。
#>
function Write-VSCodeSettings {
    param(
    [Parameter(Mandatory)][string]$VSCodeDir,
    [Parameter(Mandatory)][string[]]$PowerShellPathEntries
  )
  $settingsPath = Join-Path $VSCodeDir 'data/user-data/User/settings.json'
  if (Test-Path -LiteralPath $settingsPath) {
    Write-Log "Existing VSCode settings found; leaving it unchanged: $settingsPath" 'INFO'
    return
  }

  $powerShellEnvPath = ($PowerShellPathEntries -join ';').Replace('\','\\')
  $settings = [ordered]@{}

  $settings['terminal.integrated.defaultProfile.windows'] = 'PowerShell-Portable'

  if (-not ($settings.Contains('terminal.integrated.profiles.windows')) -or
      -not ($settings['terminal.integrated.profiles.windows'] -is [System.Collections.IDictionary])) {
    $settings['terminal.integrated.profiles.windows'] = [ordered]@{}
  }
  $settings['terminal.integrated.profiles.windows']['PowerShell-Portable'] = [ordered]@{
    path = 'powershell.exe'
    args = @('-NoLogo')
    env = [ordered]@{ PATH = "${powerShellEnvPath};`${env:PATH}" }
  }

  if (-not ($settings.Contains('terminal.integrated.env.windows')) -or
      -not ($settings['terminal.integrated.env.windows'] -is [System.Collections.IDictionary])) {
    $settings['terminal.integrated.env.windows'] = [ordered]@{}
  }
  $terminalEnv = $settings['terminal.integrated.env.windows']
  $terminalEnv['TEMP'] = $TmpDir
  $terminalEnv['TMP'] = $TmpDir
  $terminalEnv['PIP_CONFIG_FILE'] = (Join-Path $ConfigDir 'pip/pip.ini')
  $terminalEnv['PIP_CACHE_DIR'] = (Join-Path $PkgDir 'pip-cache')
  $terminalEnv['UV_CACHE_DIR'] = (Join-Path $PkgDir 'uv-cache')
  $terminalEnv['npm_config_cache'] = (Join-Path $PkgDir 'npm-cache')
  $terminalEnv['npm_config_prefix'] = $NodeDir
  foreach ($name in @('CODEX_HOME','CODEX_SQLITE_HOME')) {
    if ($terminalEnv.Contains($name)) {
      $terminalEnv.Remove($name)
    }
  }

  $settings['workbench.colorTheme'] = 'Visual Studio Dark'
  $settings['window.commandCenter'] = $false
  foreach ($name in @('chat.disableAIFeatures','chat.titleBar.signIn.enabled','chat.titleBar.openInAgentsWindow.enabled')) {
    if ($settings.Contains($name)) {
      $settings.Remove($name)
    }
  }

  $json = $settings | ConvertTo-Json -Depth 20
  Set-Content -LiteralPath $settingsPath -Value $json -Encoding UTF8
}

<#
.SYNOPSIS
VSCode の推奨拡張機能ファイルを生成します。
.PARAMETER VSCodeDir
VSCode のインストール先ディレクトリです。
#>
function Write-VSCodeExtensionRecommendations {
    param([Parameter(Mandatory)][string]$VSCodeDir)

  $extensionsPath = Join-Path $VSCodeDir 'data/user-data/User/extensions.json'
  $extensions = Read-JsonObjectFile $extensionsPath
  if ($null -eq $extensions) { return }

  $recommendations = @()
  if ($extensions.Contains('recommendations')) {
    $recommendations = @($extensions['recommendations'])
  }

  $recommendations = @($recommendations | Where-Object { $DeprecatedVSCodeExtensionRecommendations -notcontains $_ })
  foreach ($extensionId in $VSCodeExtensions) {
    if ($recommendations -notcontains $extensionId) {
      $recommendations += $extensionId
    }
  }
  $extensions['recommendations'] = $recommendations

  $json = $extensions | ConvertTo-Json -Depth 10
  Set-Content -LiteralPath $extensionsPath -Value $json -Encoding UTF8
}

<#
.SYNOPSIS
VSCode CLI を使って拡張機能を portable extensions dir にインストールします。
.PARAMETER VSCodeDir
VSCode のインストール先ディレクトリです。
#>
function Install-VSCodeExtensions {
    param([Parameter(Mandatory)][string]$VSCodeDir)

  $codeCmd = Join-Path $VSCodeDir 'bin/code.cmd'
  $userDataDir = Join-Path $VSCodeDir 'data/user-data'
  $extensionsDir = Join-Path $VSCodeDir 'data/extensions'

  foreach ($extensionId in $VSCodeExtensions) {
    Write-Log "Installing VSCode extension: $extensionId" 'STEP' -LogOnly
    Invoke-Checked -FilePath $codeCmd -Arguments @(
      '--user-data-dir', $userDataDir,
      '--extensions-dir', $extensionsDir,
      '--install-extension', $extensionId,
      '--force'
    ) -LogOnly
  }
}

<#
.SYNOPSIS
.local/bin に配置する cmd shim を生成します。
.PARAMETER Name
生成する shim のファイル名です。
.PARAMETER TargetRelativePath
Root から見た実体コマンドの相対パスです。
#>
function Write-CmdShim {
    param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$TargetRelativePath
  )

  New-Directory $BinDir
  $shimPath = Join-Path $BinDir $Name
  $target = $TargetRelativePath -replace '/', '\'
  $body = @"
@echo off
setlocal
set "ROOT=%~dp0..\.."
"%ROOT%\$target" %*
exit /b %ERRORLEVEL%
"@
  Set-Content -LiteralPath $shimPath -Value $body -Encoding ASCII
}

<#
.SYNOPSIS
portable tools 用の cmd shim を .local/bin にまとめて生成します。
.PARAMETER Tools
portable CLI tool manifest です。
#>
function Write-PortableBinShims {
    param([Parameter(Mandatory)][object[]]$Tools)

  foreach ($tool in $Tools) {
    Write-CmdShim `
      -Name $tool.shimName `
      -TargetRelativePath ".local/opt/$($tool.name)/$($tool.exeName)"
  }
}

<#
.SYNOPSIS
cmd launcher から扱いやすいパス表現を取得します。
.PARAMETER Path
変換するパスです。
#>
function Get-CmdSafePath {
    param([Parameter(Mandatory)][string]$Path)

  try {
    $resolved = [IO.Path]::GetFullPath($Path)
    $fso = New-Object -ComObject Scripting.FileSystemObject
    $item = if (Test-Path -LiteralPath $resolved -PathType Container) {
      $fso.GetFolder($resolved)
    } else {
      $fso.GetFile($resolved)
    }
    if ($item.ShortPath -and ($item.ShortPath -cmatch '^[\x00-\x7F]+$')) {
      return $item.ShortPath
    }
  } catch {
    Write-Log "Could not get a short path; using the normal path: $Path ($($_.Exception.Message))" 'WARN'
  }

  return [IO.Path]::GetFullPath($Path)
}

<#
.SYNOPSIS
Root 直下に VSCode と PowerShell の launcher を生成します。
.PARAMETER VSCodeDir
VSCode のインストール先ディレクトリです。
.PARAMETER PowerShellPathEntries
PowerShell launcher 用 PATH に追加するディレクトリ一覧です。
#>
function Write-Launchers {
    param(
    [Parameter(Mandatory)][string]$VSCodeDir,
    [Parameter(Mandatory)][string[]]$PowerShellPathEntries
  )
  $vscodeCmd = Join-Path $Root 'VSCode.cmd'
  $powerShellCmd = Join-Path $Root 'PowerShell.cmd'
  $launcherRoot = Get-CmdSafePath $Root
  $launcherPath = ($PowerShellPathEntries | ForEach-Object { '%ROOT%' + $_.Substring($Root.Length) }) -join ';'
  $vscode = @"
@echo off
setlocal enableextensions
pushd "$launcherRoot" || exit /b 1
set "ROOT=%CD%"
set "PATH=$launcherPath;%PATH%"
set "TEMP=%ROOT%\.local\tmp"
set "TMP=%ROOT%\.local\tmp"
set "PIP_CONFIG_FILE=%ROOT%\.config\pip\pip.ini"
set "PIP_CACHE_DIR=%ROOT%\.local\pkg\pip-cache"
set "UV_CACHE_DIR=%ROOT%\.local\pkg\uv-cache"
set "npm_config_cache=%ROOT%\.local\pkg\npm-cache"
set "npm_config_prefix=%ROOT%\.local\opt\nodejs"
set "CODE=%ROOT%\.local\opt\vscode\Code.exe"
set "VSCODE_USER_DATA=%ROOT%\.local\opt\vscode\data\user-data"
set "VSCODE_EXTENSIONS=%ROOT%\.local\opt\vscode\data\extensions"

start "" /min "%CODE%" ^
    --user-data-dir "%VSCODE_USER_DATA%" ^
    --extensions-dir "%VSCODE_EXTENSIONS%" ^
    --disable-gpu ^
    --no-sandbox ^
    %ROOT%
popd
endlocal
exit /b 0
"@
  $powerShell = @"
@echo off
setlocal enableextensions
pushd "$launcherRoot" || exit /b 1
set "ROOT=%CD%"
set "PATH=$launcherPath;%PATH%"
set "TEMP=%ROOT%\.local\tmp"
set "TMP=%ROOT%\.local\tmp"
set "PIP_CONFIG_FILE=%ROOT%\.config\pip\pip.ini"
set "PIP_CACHE_DIR=%ROOT%\.local\pkg\pip-cache"
set "UV_CACHE_DIR=%ROOT%\.local\pkg\uv-cache"
set "npm_config_cache=%ROOT%\.local\pkg\npm-cache"
set "npm_config_prefix=%ROOT%\.local\opt\nodejs"
powershell.exe -NoLogo
popd
endlocal
"@
  Set-Content -LiteralPath $vscodeCmd -Value $vscode -Encoding ASCII
  Set-Content -LiteralPath $powerShellCmd -Value $powerShell -Encoding ASCII
}

<#
.SYNOPSIS
指定された実行ファイルの存在とバージョンコマンドを確認します。
.PARAMETER Name
ログに表示するツール名です。
.PARAMETER FilePath
確認する実行ファイルのパスです。
.PARAMETER VersionArgs
バージョン確認に使う引数です。
#>
function Test-CommandFile {
    param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$FilePath,
    [string[]]$VersionArgs = @('--version')
  )
  if (-not (Test-Path -LiteralPath $FilePath)) { throw "$Name was not found: $FilePath" }
  Write-Log "$Name path OK: $FilePath" 'OK'
  try {
    $ver = & $FilePath @VersionArgs 2>&1 | Select-Object -First 3
    Write-Log ("$Name version: " + (($ver -join ' ') -replace '\s+', ' ')) 'OK'
  } catch {
    Write-Log "$Name version check failed: $($_.Exception.Message)" 'WARN'
  }
}

try {
  Assert-UnderDesktop $Root
  foreach ($d in @($Root,$PkgDir,$OptDir,$BinDir,$ConfigDir,$LogDir,$TmpDir)) { New-Directory $d }
  $env:TEMP = $TmpDir
  $env:TMP = $TmpDir
  Write-Log "Root: $Root" 'STEP'
  Write-Log "Log file: $LogFile" 'INFO'
  Write-Log "TEMP/TMP: $TmpDir" 'INFO'
  if (Test-NetworkPath $Root) {
    Write-Log "Root appears to be on a network path. Keep VPN/authentication online while running installers." 'WARN'
  }

  $PythonDir = Join-Path $OptDir 'python'
  $NodeDir   = Join-Path $OptDir 'nodejs'
  $VSCodeDir = Join-Path $OptDir 'vscode'
  $PortableTools = @($DefaultPortableTools)
  $PortableToolDirs = @{}
  foreach ($tool in $PortableTools) {
    $PortableToolDirs[$tool.name] = Join-Path $OptDir $tool.name
  }
  $LegacyPortableToolBins = @($PortableTools | ForEach-Object { Join-Path $BinDir (Split-Path -Leaf $_.exeName) })

  foreach ($p in @($PythonDir,$NodeDir,$VSCodeDir,$BinDir) + $PortableToolDirs.Values + $LegacyPortableToolBins) { Assert-UnderDesktop $p }
  foreach ($p in $LegacyPortableToolBins) {
    if (Test-Path -LiteralPath $p) {
      Remove-Item -LiteralPath $p -Force
    }
  }

  Install-PythonEmbedded -Destination $PythonDir -Version $PythonVersion -ForceRefresh:$script:ForcePython
  $PythonExe = Join-Path $PythonDir 'python.exe'
  Install-PipFromWheel $PythonExe
  $PipCmd = Join-Path $PythonDir 'Scripts/pip.cmd'
  if (-not (Test-Path -LiteralPath $PipCmd)) {
    throw "pip launcher was not created: $PipCmd"
  }
  Install-NodeZip -Destination $NodeDir -Version $NodejsVersion -ForceRefresh:$script:ForceNode
  $NpmCmd = Join-Path $NodeDir 'npm.cmd'
  if (-not (Test-Path -LiteralPath $NpmCmd)) {
    throw "npm launcher was not created: $NpmCmd"
  }
  Install-PortableCliTools -Tools $PortableTools -Destinations $PortableToolDirs -ForceRefresh:$script:ForceTools
  Install-VSCodeZip -Destination $VSCodeDir -Version $VSCodeVersion -ForceRefresh:$script:ForceVSCode
  Write-PortableBinShims -Tools $PortableTools

  $NodeExe = Join-Path $NodeDir 'node.exe'
  $CodeCmd = Join-Path $VSCodeDir 'bin/code.cmd'

  $PowerShellPathEntries = @(
    $BinDir,
    $PythonDir,
    (Join-Path $PythonDir 'Scripts'),
    $NodeDir,
    (Join-Path $VSCodeDir 'bin')
  ) | Where-Object { Test-Path -LiteralPath $_ }

  $env:PATH = ($PowerShellPathEntries -join ';') + ';' + $env:PATH
  $env:TEMP = $TmpDir
  $env:TMP = $TmpDir
  $env:PIP_CONFIG_FILE = Join-Path $ConfigDir 'pip/pip.ini'
  $env:PIP_CACHE_DIR = Join-Path $PkgDir 'pip-cache'
  $env:UV_CACHE_DIR = Join-Path $PkgDir 'uv-cache'
  $env:npm_config_cache = Join-Path $PkgDir 'npm-cache'
  $env:npm_config_prefix = $NodeDir

  Write-VSCodeSettings -VSCodeDir $VSCodeDir -PowerShellPathEntries $PowerShellPathEntries
  Write-VSCodeExtensionRecommendations -VSCodeDir $VSCodeDir
  Install-VSCodeExtensions -VSCodeDir $VSCodeDir
  Write-Launchers -VSCodeDir $VSCodeDir -PowerShellPathEntries $PowerShellPathEntries

  Install-PipPackages -PipCmd $PipCmd -Packages $DefaultPipPackages
  Install-NpmGlobalPackages -NpmCmd $NpmCmd -Packages $DefaultNpmPackages

  Test-CommandFile 'python' $PythonExe @('--version')
  Test-CommandFile 'pip' $PipCmd @('--version')
  Test-CommandFile 'node' $NodeExe @('--version')
  Test-CommandFile 'npm' $NpmCmd @('--version')
  foreach ($tool in $PortableTools) {
    $toolCmd = Join-Path $BinDir $tool.shimName
    Test-CommandFile $tool.name $toolCmd @($tool.versionArgs)
  }
  Test-CommandFile 'code' $CodeCmd @('--version')

  Write-Log "VSCode launcher: $(Join-Path $Root 'VSCode.cmd')" 'STEP'
  Write-Log "PowerShell launcher: $(Join-Path $Root 'PowerShell.cmd')" 'STEP'
  Write-Log "Installation completed" 'OK'
  $global:LASTEXITCODE = 0

} catch {
  Write-Log $_.Exception.Message 'ERROR'
  Write-Log "Log file: $LogFile" 'ERROR'
  throw
}
