param(
    [string]$Godot = 'godot',
    [string]$Python = 'python'
)
$ErrorActionPreference = 'Stop'
$taskRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).ProviderPath
$version = '1.0.0'
$tag = 'pec4-v1.0.0'
$name = 'CinemaCleaner_PEC4_GoldMaster_Windows_x86_64'
$output = Join-Path $taskRoot "builds/$name"
$archive = Join-Path $taskRoot "builds/$name.zip"
$profile = Join-Path $taskRoot '.godot/pec2_export_appdata'
$templates = Join-Path $profile 'Godot/export_templates/4.7.2.stable'
$temporary = Join-Path $taskRoot '.godot/pec4_goldmaster_export_tmp'
$previousAppData = $env:APPDATA
$previousTemp = $env:TEMP
$previousTmp = $env:TMP
$previousDirectory = Get-Location
$utf8 = [System.Text.UTF8Encoding]::new($false)
try {
    Set-Location -LiteralPath $taskRoot
    if (Test-Path -LiteralPath $archive) {
        throw 'El ZIP ya existe. Conserva la entrega anterior antes de volver a generarlo.'
    }
    if ((Get-Content project.godot -Raw) -notmatch 'config/version="1\.0\.0"') {
        throw 'La versión del proyecto no coincide con la Gold Master.'
    }
    $engineVersion = (& $Godot --version | Out-String).Trim()
    if ($engineVersion -notlike '4.7.2.stable*') {
        throw 'Esta entrega requiere Godot 4.7.2 Standard.'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $templates 'download_manifest.json'))) {
        & $Python tools/build/download_windows_templates.py --output $templates
        if ($LASTEXITCODE -ne 0) { throw 'No se pudieron descargar las plantillas oficiales.' }
    }
    $templateManifest = Get-Content -Raw (Join-Path $templates 'download_manifest.json') | ConvertFrom-Json
    foreach ($entry in $templateManifest.files) {
        $actual = (Get-FileHash -LiteralPath (Join-Path $templates $entry.name) -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -ne $entry.sha256) { throw ('Plantilla alterada: ' + $entry.name) }
    }
    New-Item -ItemType Directory -Force -Path $output,$temporary | Out-Null
    $env:APPDATA = $profile
    $env:TEMP = $temporary
    $env:TMP = $temporary
    $exportArguments = '--headless --path "{0}" --export-release "Windows x86_64 PEC4 Gold Master" "{1}"' -f $taskRoot,(Join-Path $output 'CinemaCleaner.exe')
    $exportProcess = Start-Process -FilePath $Godot -ArgumentList $exportArguments -WindowStyle Hidden -RedirectStandardOutput .godot/pec4-goldmaster-export.stdout -RedirectStandardError .godot/pec4-goldmaster-export.stderr -Wait -PassThru
    if ($exportProcess.ExitCode -ne 0) { throw 'Ha fallado la exportación de Godot. Revisa .godot/pec4-goldmaster-export.stderr.' }
    if (-not (Select-String -Path .godot/pec4-goldmaster-export.stdout -Pattern '\[ DONE \].*savepack' -Quiet)) {
        throw 'La exportación no completó el paquete de recursos.'
    }
    $errors = @(Get-Content .godot/pec4-goldmaster-export.stderr | Where-Object {
        $_ -match '^(ERROR|SCRIPT ERROR):' -and $_ -notmatch '^ERROR: Safe save failed\.'
    })
    if ($errors.Count -gt 0) { $errors; throw 'Godot ha registrado errores de exportación.' }
    foreach ($required in @('CinemaCleaner.exe','CinemaCleaner.pck')) {
        if (-not (Test-Path -LiteralPath (Join-Path $output $required))) { throw ('Falta '+$required) }
    }
    $noticeArguments = '--headless --path "{0}" --script res://tools/build/engine_notices.gd -- "{1}"' -f $taskRoot,(Join-Path $output 'LICENCIAS_GODOT.txt')
    $noticeProcess = Start-Process -FilePath $Godot -ArgumentList $noticeArguments -WindowStyle Hidden -RedirectStandardOutput .godot/pec4-goldmaster-notices.stdout -RedirectStandardError .godot/pec4-goldmaster-notices.stderr -Wait -PassThru
    if ($noticeProcess.ExitCode -ne 0) { throw 'No se pudieron generar los avisos de licencia de Godot.' }
    Copy-Item -LiteralPath 'docs/LICENSES.md' -Destination (Join-Path $output 'PROCEDENCIA_RECURSOS.md')
    $commit = (& git -c ('safe.directory='+$taskRoot.Replace('\','/')) rev-parse HEAD).Trim()
    $instructions = @"
CINEMACLEANER: LA ÚLTIMA SESIÓN
PEC 4 — Gold Master $version

1. Descomprime todo el ZIP en una carpeta de Windows de 64 bits.
2. Ejecuta CinemaCleaner.exe. Mantén CinemaCleaner.pck en la misma carpeta.
3. Pulsa Nueva partida para comenzar o Continuar para recuperar tu progreso.

No es necesario instalar Godot ni ningún programa adicional.
El videojuego guarda automáticamente. Los controles pueden consultarse y
reasignarse en Ajustes. Al final se muestran las estadísticas del turno.

Puedes descargar la entrega desde:
https://github.com/cristhianfg05/TFG_CINEMA/releases/tag/$tag

Motor: $engineVersion
Commit: $commit
Consulta LICENCIAS_GODOT.txt y PROCEDENCIA_RECURSOS.md para los avisos de procedencia.
"@
    [IO.File]::WriteAllText((Join-Path $output 'LEEME.txt'), $instructions, $utf8)
    $files = @('CinemaCleaner.exe','CinemaCleaner.pck','LEEME.txt','LICENCIAS_GODOT.txt','PROCEDENCIA_RECURSOS.md')
    $manifest = [ordered]@{
        version = $version
        tag = $tag
        commit = $commit
        engine = $engineVersion
        date = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ssK')
        platform = 'Windows x86_64'
        files = @()
    }
    foreach ($filename in $files) {
        $file = Get-Item -LiteralPath (Join-Path $output $filename)
        $manifest.files += @{name=$filename;bytes=$file.Length;sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()}
    }
    [IO.File]::WriteAllText((Join-Path $output 'build-info.json'), ($manifest | ConvertTo-Json -Depth 4), $utf8)
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::Open($archive, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($filename in ($files + 'build-info.json')) {
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $output $filename), $filename, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
        }
    } finally { $zip.Dispose() }
    $zipHash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
    [IO.File]::WriteAllText(($archive+'.sha256'), $zipHash+'  '+[IO.Path]::GetFileName($archive)+"`n", $utf8)
    Get-Item -LiteralPath $archive | Select-Object Name,Length
    Write-Output ("SHA256=" + $zipHash)
} finally {
    $env:APPDATA = $previousAppData
    $env:TEMP = $previousTemp
    $env:TMP = $previousTmp
    Set-Location -LiteralPath $previousDirectory
}
