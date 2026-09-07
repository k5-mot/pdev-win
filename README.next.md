# pdev: winget ベースのセットアップ

この手順は、`setup.ps1` とほぼ同じ開発ツールを、管理者権限を使わずに現在の Windows ユーザーへインストールします。

`setup.ps1` のような Desktop 配下の完全なポータブル環境、専用キャッシュ、`VSCode.cmd` / `PowerShell.cmd` ランチャーは作成しません。winget で導入するパッケージは、原則として実行時点の最新版になります。

## 1. 前提確認

通常の PowerShell を開き、winget が利用できることを確認します。

```powershell
winget --version
winget source update --name winget
```

`winget` が見つからない場合は、Microsoft Store の「アプリ インストーラー」を更新してから PowerShell を開き直してください。

## 2. winget で開発ツールをインストール

```powershell
$PackageIds = @(
  'Python.Python.3.12'
  'OpenJS.NodeJS.LTS'
  'Microsoft.PowerShell'
  'Microsoft.VisualStudioCode'
  'astral-sh.uv'
  'jqlang.jq'
  'JohnMacFarlane.Pandoc'
  'sharkdp.bat'
  'Clement.bottom'
  'dandavison.delta'
  'bootandy.dust'
  'sharkdp.fd'
  'sharkdp.hyperfine'
  'BurntSushi.ripgrep.MSVC'
  'ajeetdsouza.zoxide'
  'lsd-rs.lsd'
  'Dystroy.broot'
  'ducaale.xh'
  'chmln.sd'
  'svenstaro.genact'
  'Terrastruct.D2'
)

$WingetOptions = @(
  '--exact'
  '--source', 'winget'
  '--scope', 'user'
  '--accept-source-agreements'
  '--accept-package-agreements'
  '--disable-interactivity'
)

foreach ($PackageId in $PackageIds) {
  winget install --id $PackageId @WingetOptions
  if ($LASTEXITCODE -ne 0) {
    throw "winget install failed: $PackageId"
  }
}
```

ここで PowerShell を閉じ、再度開いてください。これ以降の手順では、追加されたコマンドを `PATH` から呼び出します。PowerShell 7 は `pwsh` で起動できます。

## 3. winget にない CLI ツールをインストール

`crane`、`choose`、安定版 `herdr`、`hunk` は、`$env:USERPROFILE\.local\tmp` でダウンロード・展開し、実行ファイルを `$env:USERPROFILE\.local\bin` へ配置してユーザー環境変数 `PATH` に追加します。

```powershell
$BinDir = Join-Path $env:USERPROFILE '.local\bin'
$TmpDir = Join-Path $env:USERPROFILE '.local\tmp'
$DownloadRoot = Join-Path $TmpDir ('pdev-tools-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $BinDir, $TmpDir, $DownloadRoot | Out-Null

try {
  $CraneArchive = Join-Path $DownloadRoot 'crane.tar.gz'
  $CraneExtract = Join-Path $DownloadRoot 'crane'
  New-Item -ItemType Directory -Path $CraneExtract | Out-Null
  Invoke-WebRequest -Uri 'https://github.com/google/go-containerregistry/releases/download/v0.22.0/go-containerregistry_Windows_x86_64.tar.gz' -OutFile $CraneArchive
  tar.exe -xf $CraneArchive -C $CraneExtract
  Copy-Item -LiteralPath (Get-ChildItem -LiteralPath $CraneExtract -Recurse -Filter 'crane.exe' | Select-Object -First 1).FullName -Destination $BinDir -Force

  Invoke-WebRequest -Uri 'https://github.com/theryangeary/choose/releases/download/v1.3.7/choose-x86_64-pc-windows-gnu.exe' -OutFile (Join-Path $BinDir 'choose.exe')

  $HerdrArchive = Join-Path $DownloadRoot 'herdr.zip'
  $HerdrExtract = Join-Path $DownloadRoot 'herdr'
  Invoke-WebRequest -Uri 'https://github.com/herdrdev/herdr/releases/download/v0.8.2/herdr-windows-x86_64.zip' -OutFile $HerdrArchive
  Expand-Archive -LiteralPath $HerdrArchive -DestinationPath $HerdrExtract -Force
  Copy-Item -LiteralPath (Get-ChildItem -LiteralPath $HerdrExtract -Recurse -Filter 'herdr.exe' | Select-Object -First 1).FullName -Destination $BinDir -Force

  $HunkArchive = Join-Path $DownloadRoot 'hunk.tar.gz'
  $HunkExtract = Join-Path $DownloadRoot 'hunk'
  New-Item -ItemType Directory -Path $HunkExtract | Out-Null
  Invoke-WebRequest -Uri 'https://github.com/modem-dev/hunk/releases/download/v0.21.0/hunkdiff-windows-x64.tar.gz' -OutFile $HunkArchive
  tar.exe -xf $HunkArchive -C $HunkExtract
  Copy-Item -LiteralPath (Get-ChildItem -LiteralPath $HunkExtract -Recurse -Filter 'hunk.exe' | Select-Object -First 1).FullName -Destination $BinDir -Force
} finally {
  Remove-Item -LiteralPath $DownloadRoot -Recurse -Force -ErrorAction SilentlyContinue
}

$UserPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if (($UserPath -split ';') -notcontains $BinDir) {
  $UserPath = if ($UserPath) { "$UserPath;$BinDir" } else { $BinDir }
  [Environment]::SetEnvironmentVariable('Path', $UserPath, 'User')
}
if (($env:PATH -split ';') -notcontains $BinDir) {
  $env:PATH = "$BinDir;$env:PATH"
}
```

## 4. Python と npm のパッケージをインストール

```powershell
python -m pip install --upgrade setuptools wheel python-docx pypdf Pillow graphifyy
npm install --global cowsay @fission-ai/openspec@latest
```

## 5. VS Code 拡張機能をインストール

```powershell
code --install-extension ZooCodeOrganization.zoo-code --force
code --install-extension zhuangtongfa.Material-theme --force
code --install-extension pkief.material-icon-theme --force
```

## 6. インストール結果を確認

```powershell
python --version
python -m pip --version
node --version
npm --version
pwsh --version
uv --version
jq --version
pandoc --version
crane version
bat --version
btm --version
delta --version
dust --version
fd --version
hyperfine --version
rg --version
zoxide --version
lsd --version
broot --version
xh --version
sd --version
choose --version
genact --version
herdr --version
hunk --version
d2 version
code --version
```

コマンドが見つからない場合は PowerShell を開き直し、ユーザー環境変数 `PATH` の更新を反映してください。

## 更新

winget 管理のパッケージは次のコマンドで更新できます。

```powershell
winget source update --name winget
winget upgrade --all --source winget --scope user --accept-source-agreements --accept-package-agreements
python -m pip install --upgrade setuptools wheel python-docx pypdf Pillow graphifyy
npm update --global
```

winget にない 4 ツールは自動更新されません。更新する場合は、各 GitHub Releases のバージョンとダウンロード URL を確認して手順 3 を再実行してください。
