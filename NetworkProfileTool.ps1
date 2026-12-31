#====================================================
#   SCRIPT:                     Network Profile Tool
#   CODENAME:                   ShadowNet
#   DESCRIPTION:                Inventario de perfiles Wi-Fi y recuperacion local
#   VERSION:                    4.8.1
#   DEVELOPER:                  dZh0ni
#   LAST UPDATE:                30-12-2026
#   TELEGRAM CONTACT:           https://t.me/dZh0ni_dev
#   OFFICIAL GITHUB:            https://github.com/dzh0ni/Network-Profile-Tool
#   LICENSE:                    MIT License
#   ENCODING:                   UTF-8 with BOM
#====================================================

#requires -Version 5.1

[CmdletBinding()]
param(
    [switch]$All,
    [switch]$Json,
    [switch]$Silent,
    [switch]$ExportJson,
    [switch]$ExportCsv,
    [switch]$ExportHtml,
    [switch]$NoBanner,
    [switch]$DebugNetsh,
    [string]$OutputDir = "Database_Passwords",
    [string]$FilterSSID = "*"
)

#----------------------------
# RESOLVER DIRECTORIO DEL SCRIPT
#----------------------------
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if ([string]::IsNullOrEmpty($ScriptDir)) { $ScriptDir = (Get-Location).Path }
if (-not [System.IO.Path]::IsPathRooted($OutputDir)) {
    $OutputDir = Join-Path $ScriptDir $OutputDir
}

#----------------------------
# MOTOR ANSI (compatible PS 5.1)
#----------------------------
$ESC = [char]27
$script:Ansi = @{
    Reset    = "$ESC[0m"
    Bold     = "$ESC[1m"
    Dim      = "$ESC[2m"
    Red      = "$ESC[91m"
    Green    = "$ESC[92m"
    Yellow   = "$ESC[93m"
    Blue     = "$ESC[94m"
    Magenta  = "$ESC[95m"
    Cyan     = "$ESC[96m"
    White    = "$ESC[97m"
    DarkGray = "$ESC[90m"
}

#----------------------------
# CONFIGURACION
#----------------------------
$script:Version = "4.8.1"
$script:UpdateDate = "30-12-2026"
$script:LogFile = Join-Path $OutputDir "auditoria.log"
$script:DatabaseFile = Join-Path $OutputDir "base_datos_passwords.txt"
$script:TableFile = Join-Path $OutputDir "base_datos_tabla.txt"

#----------------------------
# ENCODING PORTABLE (PS 5.1 vs PS 7)
#----------------------------
$script:FileEncoding = if ($PSVersionTable.PSVersion.Major -ge 6) { 'utf8BOM' } else { 'utf8' }

#----------------------------
# FUNCION: Get-ShortPath
# PROPOSITO: Muestra rutas relativas desde \Database_Passwords\ para evitar scroll
#----------------------------
function Get-ShortPath {
    param([Parameter(Mandatory=$true)][string]$FullPath)

    $folderName = Split-Path -Leaf $OutputDir
    $leaf = Split-Path -Leaf $FullPath
    return "\$folderName\$leaf"
}

#----------------------------
# FUNCION: Write-Ansi
#----------------------------
function Write-Ansi {
    param(
        [Parameter(Mandatory=$true)]
        [AllowEmptyString()]
        [string]$Message,
        [string]$Color = $script:Ansi.White,
        [switch]$NoNewline
    )

    if ($Silent) { return }

    $output = "$Color$Message$($script:Ansi.Reset)"
    if ($NoNewline) {
        Write-Host $output -NoNewline
    }
    else {
        Write-Host $output
    }
}

#----------------------------
# FUNCION: Write-LogEntry
#----------------------------
function Write-LogEntry {
    param([Parameter(Mandatory=$true)][string]$Message)

    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "[$ts] $Message" | Out-File -FilePath $script:LogFile -Encoding $script:FileEncoding -Append
}

#----------------------------
# FUNCION: Initialize-Environment
#----------------------------
function Initialize-Environment {
    param([string]$BaseDirectory)

    if (-not (Test-Path $BaseDirectory)) {
        try {
            New-Item -ItemType Directory -Path $BaseDirectory -Force | Out-Null
        }
        catch {
            Write-Ansi "[!] No se pudo crear el directorio: $($_.Exception.Message)" $script:Ansi.Red
            exit 1
        }
    }

    if (-not (Test-Path $script:LogFile)) {
        New-Item -ItemType File -Path $script:LogFile -Force | Out-Null
    }

    Write-LogEntry "Sesion iniciada por $env:USERNAME en $env:COMPUTERNAME"
}

#----------------------------
# FUNCION: Show-Banner
#----------------------------
function Show-Banner {
    if ($NoBanner) { return }

    $art = @"
         ,-.
        / \  `.  __..-,O
       :   \ --''_..-'.'
       |    . .-' `. '.
       :     .     .`.'
        \     `.  /  ..
         \      `.   ' .
          `,       `.   \
         ,|,`.        `-.\
        '.||  ``-...__..-`
         |  |
         |__|
         /||\
        //||\\
       // || \\
   __//__||__\\__
  '--------------'
"@

    Write-Ansi $art $script:Ansi.Cyan
    Write-Ansi "======================================================" $script:Ansi.Blue
    Write-Ansi "         HERRAMIENTA DE ANALISIS PERFILES WIFI" $script:Ansi.Green
    Write-Ansi "         [Network Profile Tool v$script:Version SHADOWNET]" $script:Ansi.Dim
    Write-Ansi "======================================================" $script:Ansi.Blue
    Write-Ansi " [#] Telegram: t.me/dZh0ni_dev | GitHub: dZh0ni" $script:Ansi.Yellow
    Write-Ansi "------------------------------------------------------" $script:Ansi.DarkGray
    Write-Ansi " "
}

#----------------------------
# FUNCION: Get-ActiveConnection
#----------------------------
function Get-ActiveConnection {
    try {
        $output = netsh wlan show interfaces 2>&1

        if ($DebugNetsh) {
            $debugIfPath = Join-Path $OutputDir "debug_netsh_interfaces.txt"
            $output | Out-File -FilePath $debugIfPath -Encoding $script:FileEncoding
        }

        foreach ($line in $output) {
            $trimmed = ([string]$line).Trim()

            if ($trimmed -match '^(?:SSID|Nombre de SSID)\s*:\s*(.+)$') {
                $value = $matches[1].Trim()
                if ($value -and $value -notmatch '(?i)^BSSID') {
                    return $value
                }
            }
        }
    }
    catch {
        return $null
    }

    return $null
}

#----------------------------
# FUNCION: Get-WiFiProfiles
#----------------------------
function Get-WiFiProfiles {
    param([string]$Filter = "*")

    try {
        $raw = netsh wlan show profiles 2>&1
        $exitCode = $LASTEXITCODE

        if ($DebugNetsh) {
            $debugPath = Join-Path $OutputDir "debug_netsh_profiles.txt"
            $raw | Out-File -FilePath $debugPath -Encoding $script:FileEncoding
            Write-Ansi " [*] Depuracion guardada en: $(Get-ShortPath $debugPath)" $script:Ansi.Yellow
        }

        if ($exitCode -ne 0) {
            throw "netsh devolvio el codigo de error $exitCode"
        }

        $profiles = @()

        foreach ($line in $raw) {
            $text = ([string]$line).Trim()

            if ([string]::IsNullOrWhiteSpace($text)) { continue }
            if ($text -match '^-+\s*$') { continue }

            if ($text -match '(?i)^(?:perfil|profile)\b.*?:\s*(.+)$') {
                $candidate = $matches[1].Trim()

                if ([string]::IsNullOrWhiteSpace($candidate)) { continue }
                if ($candidate -match '(?i)^(todos los usuarios|all user profiles?)$') { continue }
                if ($candidate -match '(?i)^(perfiles?|profiles?)\s*$') { continue }

                if ($candidate -like $Filter) {
                    $profiles += $candidate
                }
            }
        }

        return @($profiles | Select-Object -Unique)
    }
    catch {
        Write-Ansi " [!] Error al enumerar perfiles: $($_.Exception.Message)" $script:Ansi.Red
        return @()
    }
}

#----------------------------
# FUNCION: Check-ProfileExists
#----------------------------
function Check-ProfileExists {
    param(
        [Parameter(Mandatory=$true)]
        [string]$ProfileName,
        [Parameter(Mandatory=$true)]
        [string]$OutputFile
    )

    if (-not (Test-Path $OutputFile)) { return $false }

    $normalizedName = ($ProfileName -replace '\s+', ' ').Trim()
    $profileHeader = "Perfil: $normalizedName"

    $fileContent = Get-Content $OutputFile -ErrorAction SilentlyContinue
    if (-not $fileContent) { return $false }

    return [bool]($fileContent | Where-Object { $_.Trim() -eq $profileHeader })
}

#----------------------------
# FUNCION: Get-ProfileDetails
#----------------------------
function Get-ProfileDetails {
    param([string]$ProfileName)

    try {
        $safeName = $ProfileName -replace '"', '\"'
        $details = @(netsh wlan show profile name="$safeName" key=clear 2>&1)
        $exitCode = $LASTEXITCODE

        if ($DebugNetsh) {
            $safeFileName = ($ProfileName -replace '[\\/:*?"<>|]', '_')
            $debugProfilePath = Join-Path $OutputDir ("debug_perfil_{0}.txt" -f $safeFileName)
            $details | Out-File -FilePath $debugProfilePath -Encoding $script:FileEncoding
        }

        $password = "No encontrada"
        $security = "Desconocido"
        $actualSSID = $ProfileName
        $status = "ok"

        $keyLine = $details | Select-String -Pattern '(?i)(contenido de la clave|key content)' | Select-Object -First 1
        if ($keyLine) {
            $parts = $keyLine.ToString().Split(":", 2)
            if ($parts.Count -ge 2) {
                $value = $parts[1].Trim()
                $password = if ([string]::IsNullOrWhiteSpace($value)) { "Red abierta" } else { $value }
            }
        }

        $authLine = $details | Select-String -Pattern '(?i)(autenticaci[oó]n|authentication)' | Select-Object -First 1
        if ($authLine) {
            $parts = $authLine.ToString().Split(":", 2)
            if ($parts.Count -ge 2) {
                $security = $parts[1].Trim()
            }
        }

        $ssidLine = $details | Select-String -Pattern '(?i)(ssid name|nombre de ssid)' | Select-Object -First 1
        if ($ssidLine -and $ssidLine.ToString() -match '"([^"]+)"') {
            $actualSSID = $matches[1]
        }

        if ($exitCode -ne 0) {
            $status = "advertencia"
        }

        return [PSCustomObject]@{
            Name       = $ProfileName
            ActualSSID = $actualSSID
            Password   = $password
            Security   = $security
            Status     = $status
        }
    }
    catch {
        return [PSCustomObject]@{
            Name       = $ProfileName
            ActualSSID = $ProfileName
            Password   = "[Error]"
            Security   = "Desconocido"
            Status     = "error"
        }
    }
}

#----------------------------
# FUNCION: Get-TruncatedText
#----------------------------
function Get-TruncatedText {
    param(
        [string]$Text,
        [int]$Width
    )

    if ($null -eq $Text) { return "" }
    $t = [string]$Text
    if ($t.Length -le $Width) { return $t }
    if ($Width -le 3) { return $t.Substring(0, $Width) }
    return $t.Substring(0, $Width - 3) + "..."
}

#----------------------------
# FUNCION: Build-AsciiTable
# VISUAL 4.8.1: cabecera # / SSID / Password con separadores '=' de 83 chars
#----------------------------
function Build-AsciiTable {
    param([array]$Data)

    $wNum  = 4
    $wSSID = 34
    $wPwd  = 34

    $sep = "=" * 83

    $tableContent = @()

    $tableContent += " "
    $tableContent += $sep
    $tableContent += ("{0,-$wNum} | {1,-$wSSID} | {2}" -f "#", "SSID", "Password")
    $tableContent += $sep

    $i = 0
    foreach ($item in $Data) {
        $i++
        $num  = ("{0,2}" -f $i)
        $ssid = Get-TruncatedText -Text $item.Name     -Width $wSSID
        $pwd  = Get-TruncatedText -Text $item.Password -Width $wPwd

        $tableContent += ("{0}   | {1,-$wSSID} | {2}" -f $num, $ssid, $pwd)
    }

    $tableContent += $sep
    $tableContent += " Total: $($Data.Count) perfil(es)"
    $tableContent += $sep

    return $tableContent
}

#----------------------------
# FUNCION: Export-AllFormats
#----------------------------
function Export-AllFormats {
    param([array]$Data)

    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $baseName = Join-Path $OutputDir "auditoria_wifi_$timestamp"

    $txtLines = @()
    foreach ($item in $Data) {
        $normalizedName = ($item.Name -replace '\s+', ' ').Trim()
        $txtLines += "Perfil: $normalizedName"
        $txtLines += "SSID_real: $($item.ActualSSID)"
        $txtLines += "Password: $($item.Password)"
        $txtLines += "Auth: $($item.Security)"
        $txtLines += "Estado: $($item.Status)"
        $txtLines += "-----------------------------------"
    }
    $txtLines | Out-File -FilePath $script:DatabaseFile -Encoding $script:FileEncoding -Append

    $tableContent = Build-AsciiTable -Data $Data
    $tableContent | Out-File -FilePath $script:TableFile -Encoding $script:FileEncoding

    if ($ExportJson -or $Json) {
        $jsonPath = "$baseName.json"
        $Data | ConvertTo-Json -Depth 4 | Out-File -FilePath $jsonPath -Encoding $script:FileEncoding
        Write-Ansi " [+] Export JSON: $(Get-ShortPath $jsonPath)" $script:Ansi.Cyan
    }

    if ($ExportCsv) {
        $csvPath = "$baseName.csv"
        $Data | Export-Csv -Path $csvPath -NoTypeInformation -Encoding $script:FileEncoding
        Write-Ansi " [+] Export CSV: $(Get-ShortPath $csvPath)" $script:Ansi.Cyan
    }

    if ($ExportHtml) {
        $htmlPath = "$baseName.html"
        $html = @"
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<title>Auditoria ShadowNet</title>
<style>
body{background:#0c0c0c;color:#00ff88;font-family:Consolas,monospace;padding:20px}
h1{color:#00e5ff}
table{border-collapse:collapse;width:100%;margin-top:20px}
th,td{border:1px solid #00ff88;padding:8px;text-align:left}
th{background:#003300}
tr:nth-child(even){background:#001100}
.meta{color:#7fffd4}
</style>
</head>
<body>
<h1>Auditoria Wi-Fi ShadowNet</h1>
<p class="meta">Generado: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')</p>
<p class="meta">Operador: $env:USERNAME | Equipo: $env:COMPUTERNAME</p>
<table>
<tr><th>#</th><th>SSID</th><th>SSID real</th><th>Password</th><th>Estado</th></tr>
"@

        $idx = 0
        foreach ($item in $Data) {
            $idx++
            $eName = [System.Net.WebUtility]::HtmlEncode([string]$item.Name)
            $eSSID = [System.Net.WebUtility]::HtmlEncode([string]$item.ActualSSID)
            $ePwd  = [System.Net.WebUtility]::HtmlEncode([string]$item.Password)
            $eSta  = [System.Net.WebUtility]::HtmlEncode([string]$item.Status)
            $html += "<tr><td>$idx</td><td>$eName</td><td>$eSSID</td><td>$ePwd</td><td>$eSta</td></tr>`n"
        }

        $html += @"
</table>
</body>
</html>
"@

        $html | Out-File -FilePath $htmlPath -Encoding $script:FileEncoding
        Write-Ansi " [+] Export HTML: $(Get-ShortPath $htmlPath)" $script:Ansi.Cyan
    }
}

#----------------------------
# FUNCION: Show-SingleProfile
#----------------------------
function Show-SingleProfile {
    param([psobject]$Item)

    Write-Ansi " "
    Write-Ansi ("=" * 60) $script:Ansi.Blue
    Write-Ansi " [>] Detalle del perfil" $script:Ansi.Bold
    Write-Ansi ("=" * 60) $script:Ansi.Blue
    Write-Ansi " [*] SSID:       $($Item.Name)" $script:Ansi.Cyan
    Write-Ansi " [*] SSID real:  $($Item.ActualSSID)" $script:Ansi.Cyan
    Write-Ansi " [+] Password:   $($Item.Password)" $script:Ansi.Yellow
    Write-Ansi " [i] Estado:     $($Item.Status)" $script:Ansi.DarkGray
    Write-Ansi ("=" * 60) $script:Ansi.Blue
}

#----------------------------
# FUNCION: Show-AllTable
# VISUAL 4.8.1: cabecera # / SSID / Password con separadores '=' de 83 chars
#----------------------------
function Show-AllTable {
    param([array]$Data)

    $wNum  = 4
    $wSSID = 34
    $wPwd  = 34

    $sep = "=" * 83

    Write-Ansi " "
    Write-Ansi $sep $script:Ansi.Blue
    Write-Ansi ("{0,-$wNum} | {1,-$wSSID} | {2}" -f "#", "SSID", "Password") $script:Ansi.Bold
    Write-Ansi $sep $script:Ansi.Blue

    $i = 0
    foreach ($item in $Data) {
        $i++
        $num  = ("{0,2}" -f $i)
        $ssid = Get-TruncatedText -Text $item.Name     -Width $wSSID
        $pwd  = Get-TruncatedText -Text $item.Password -Width $wPwd

        Write-Ansi ("{0}   " -f $num) $script:Ansi.DarkGray -NoNewline
        Write-Ansi "| " $script:Ansi.DarkGray -NoNewline
        Write-Ansi ("{0,-$wSSID} " -f $ssid) $script:Ansi.White -NoNewline
        Write-Ansi "| " $script:Ansi.DarkGray -NoNewline
        Write-Ansi $pwd $script:Ansi.Green
    }

    Write-Ansi $sep $script:Ansi.Blue
    Write-Ansi " Total: $($Data.Count) perfil(es)" $script:Ansi.DarkGray
    Write-Ansi $sep $script:Ansi.Blue
}

#----------------------------
# FUNCION: Show-InteractiveMenu
#----------------------------
function Show-InteractiveMenu {
    param([array]$Results)

    $current = Get-ActiveConnection

    if ($current) {
        Write-Ansi " [>] Conectado actualmente a: $current" $script:Ansi.Green
        Write-Ansi " "
    }

    Write-Ansi " [#] Se encontraron $($Results.Count) perfil(es) de red:" $script:Ansi.Yellow
    Write-Ansi " "

    for ($i = 0; $i -lt $Results.Count; $i++) {
        $num = $i + 1
        $tag = ""

        if ($current -and (($Results[$i].Name -eq $current) -or ($Results[$i].ActualSSID -eq $current))) {
            $tag = " [CONECTADO]"
        }

        Write-Ansi ("  [{0,2}] " -f $num) $script:Ansi.DarkGray -NoNewline
        Write-Ansi ("{0}" -f $Results[$i].Name) $script:Ansi.White -NoNewline
        if ($tag) {
            Write-Ansi $tag $script:Ansi.Green
        } else {
            Write-Host ""
        }
    }

    Write-Ansi " "
    Write-Ansi (" [>] Selecciona un indice (1-{0}) o 'a' para todos: " -f $Results.Count) $script:Ansi.Yellow -NoNewline
    $choice = Read-Host

    if ($choice -eq 'a') {
        Show-AllTable -Data $Results
        return
    }

    try {
        $idx = [int]$choice - 1
        if ($idx -ge 0 -and $idx -lt $Results.Count) {
            Show-SingleProfile -Item $Results[$idx]
        }
        else {
            Write-Ansi " [!] Seleccion no valida." $script:Ansi.Red
        }
    }
    catch {
        Write-Ansi " [!] Entrada no valida." $script:Ansi.Red
    }
}

#----------------------------
# EJECUCION PRINCIPAL
#----------------------------
Initialize-Environment -BaseDirectory $OutputDir
Show-Banner

if (-not $Silent) {
    Write-Ansi " [*] Operador  : $env:USERNAME" $script:Ansi.Green
    Write-Ansi " [*] Equipo    : $env:COMPUTERNAME" $script:Ansi.Green
    Write-Ansi " [*] Version   : $script:Version (ShadowNet)" $script:Ansi.Green
    Write-Ansi " [*] Actualiza.: $script:UpdateDate" $script:Ansi.Green
    Write-Ansi " [*] Licencia  : MIT License" $script:Ansi.Green
    Write-Ansi " [i] Modo      : Nivel usuario (sin admin)" $script:Ansi.DarkGray
    Write-Ansi " "
}

Write-Ansi " [>] Buscando perfiles inalambricos con filtro: '$FilterSSID' ..." $script:Ansi.Yellow
$wifiProfiles = Get-WiFiProfiles -Filter $FilterSSID

if ($wifiProfiles.Count -eq 0) {
    Write-Ansi " [!] No se encontraron perfiles Wi-Fi." $script:Ansi.Red
    Write-Ansi " [i] Consejo: ejecuta con -DebugNetsh para guardar la salida de netsh." $script:Ansi.DarkGray
    Write-LogEntry "Sin perfiles Wi-Fi encontrados."
    exit 0
}

Write-Ansi " [+] Se encontraron $($wifiProfiles.Count) perfil(es)." $script:Ansi.Green
Write-Ansi " "

$results = @()

foreach ($profile in $wifiProfiles) {
    $profileClean = ($profile -replace '\s+', ' ').Trim()

    $info = Get-ProfileDetails -ProfileName $profileClean
    $results += $info

    if (Check-ProfileExists -ProfileName $profileClean -OutputFile $script:DatabaseFile) {
        Write-Ansi " [!] Perfil ya registrado: $profileClean" $script:Ansi.Red
    }
    else {
        Write-Ansi " [*] Perfil:     $($info.Name)" $script:Ansi.Green
        Write-Ansi " [+] Password:   $($info.Password)" $script:Ansi.Cyan
        Write-Ansi " -----------------------------------" $script:Ansi.DarkGray
    }
}

if ($results.Count -gt 0) {
    Export-AllFormats -Data $results
    Write-Ansi " "
    Write-Ansi " [+] Passwords Wi-Fi guardadas en $(Get-ShortPath $script:DatabaseFile)" $script:Ansi.Cyan
    Write-Ansi " [+] Tabla guardada correctamente en: $(Get-ShortPath $script:TableFile)" $script:Ansi.Cyan
}
else {
    Write-Ansi " [~] No hay resultados que exportar." $script:Ansi.DarkGray
}

if ($Json) {
    $results | ConvertTo-Json -Depth 4
}
elseif ($All) {
    Show-AllTable -Data $results
}
else {
    Show-InteractiveMenu -Results $results
}

Write-LogEntry "Sesion finalizada. Perfiles: $($results.Count)"

Write-Ansi " "
Write-Ansi " [+] Sesion ShadowNet completada. Logs: $(Get-ShortPath $script:LogFile)" $script:Ansi.Green
Write-Ansi " "