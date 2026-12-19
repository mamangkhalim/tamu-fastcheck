param(
    [int]$Port = 8080,
    [int]$LocalHttpPort = 8081,
    [switch]$Https
)

$ErrorActionPreference = 'Stop'
$RootDir = $PSScriptRoot
$IndexPath = Join-Path $RootDir 'index.html'
$DataPath = Join-Path $RootDir 'event_data.json'

if (-not (Test-Path $IndexPath)) {
    Write-Host "ERROR: index.html tidak ditemukan di $RootDir" -ForegroundColor Red
    exit 1
}

$ipList = @()
try {
    $netIps = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction Stop |
        Where-Object { $_.IPAddress -ne '127.0.0.1' -and $_.IPAddress -notlike '169.254.*' }
    $ipList = @($netIps)
} catch {
    $ips = [System.Net.Dns]::GetHostAddresses([System.Net.Dns]::GetHostName()) |
        Where-Object { $_.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork -and $_.ToString() -ne '127.0.0.1' }
    foreach ($ip in $ips) {
        $ipList += [PSCustomObject]@{ IPAddress = $ip.ToString(); InterfaceAlias = 'LAN' }
    }
}

$Cert = $null
if ($Https) {
    $sanNames = @('localhost', '127.0.0.1') + ($ipList | ForEach-Object { $_.IPAddress })
    $Cert = Get-ChildItem -Path 'Cert:\CurrentUser\My' |
        Where-Object { $_.FriendlyName -eq 'FastCheckLocalHTTPS' -and $_.NotAfter -gt (Get-Date).AddDays(7) -and $_.HasPrivateKey -and $_.SignatureAlgorithm.FriendlyName -eq 'sha256RSA' } |
        Select-Object -First 1

    if (-not $Cert) {
        Write-Host "Membuat sertifikat HTTPS lokal (SHA256)..." -ForegroundColor Yellow
        $Cert = New-SelfSignedCertificate -DnsName $sanNames -CertStoreLocation 'Cert:\CurrentUser\My' -Provider 'Microsoft RSA SChannel Cryptographic Provider' -KeySpec KeyExchange -KeyLength 2048 -HashAlgorithm SHA256 -NotAfter (Get-Date).AddYears(2) -FriendlyName 'FastCheckLocalHTTPS'
    }
}

$Proto = if ($Https) { 'https' } else { 'http' }
$Listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $Port)
$Listener.Start()

$LocalHttpListener = $null
if ($Https) {
    try {
        $LocalHttpListener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $LocalHttpPort)
        $LocalHttpListener.Start()
    } catch {
        $LocalHttpListener = $null
    }
}

Clear-Host
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  TAMU-FASTCHECK VERSI 2 - SERVER LOKAL WINDOWS ($($Proto.ToUpper()))" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""
if ($LocalHttpListener) {
    Write-Host "  Akses di laptop ini : http://localhost:$LocalHttpPort  (Tanpa Peringatan SSL)" -ForegroundColor Green
} else {
    Write-Host "  Akses di laptop ini : ${Proto}://localhost:$Port" -ForegroundColor Green
}
foreach ($n in $ipList) {
    Write-Host "  Akses dari HP/Lain  : ${Proto}://$($n.IPAddress):$Port  ($($n.InterfaceAlias))" -ForegroundColor Yellow
}
if ($Https) {
    Write-Host ""
    Write-Host "  [INFO HTTPS HP] Jika muncul peringatan sertifikat di HP:" -ForegroundColor Magenta
    Write-Host "  Klik 'Lanjutan / Advanced' -> 'Lanjutkan ke situs (tidak aman)'." -ForegroundColor Magenta
}
Write-Host ""
Write-Host "  Data tersimpan di   : $DataPath" -ForegroundColor Gray
Write-Host "  Tekan Ctrl+C atau tutup jendela ini untuk menghentikan server." -ForegroundColor Gray
Write-Host "============================================================" -ForegroundColor Cyan

function Send-Response {
    param(
        [System.IO.Stream]$Stream,
        [int]$StatusCode,
        [string]$StatusText,
        [string]$ContentType,
        [byte[]]$BodyBytes
    )
    $header = "HTTP/1.1 $StatusCode $StatusText`r`n" +
              "Content-Type: $ContentType`r`n" +
              "Content-Length: $($BodyBytes.Length)`r`n" +
              "Cache-Control: no-store`r`n" +
              "Connection: close`r`n`r`n"
    $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
    $Stream.Write($headerBytes, 0, $headerBytes.Length)
    if ($BodyBytes.Length -gt 0) {
        $Stream.Write($BodyBytes, 0, $BodyBytes.Length)
    }
    $Stream.Flush()
}

function Handle-Client {
    param(
        [System.Net.Sockets.TcpClient]$Client,
        [bool]$UseSsl
    )
    try {
        $rawStream = $Client.GetStream()
        $rawStream.ReadTimeout = 5000

        if ($UseSsl) {
            $sslStream = [System.Net.Security.SslStream]::new($rawStream, $false)
            $sslStream.AuthenticateAsServer($Cert, $false, [System.Security.Authentication.SslProtocols]::Tls12, $false)
            $stream = $sslStream
        } else {
            $stream = $rawStream
        }

        $buffer = New-Object byte[] 65536
        $ms = New-Object System.IO.MemoryStream
        $headerEnd = -1

        while ($true) {
            $read = $stream.Read($buffer, 0, $buffer.Length)
            if ($read -le 0) { break }
            $ms.Write($buffer, 0, $read)
            $rawText = [System.Text.Encoding]::ASCII.GetString($ms.GetBuffer(), 0, [int]$ms.Length)
            $idx = $rawText.IndexOf("`r`n`r`n")
            if ($idx -ge 0) {
                $headerEnd = $idx + 4
                break
            }
        }

        if ($headerEnd -lt 0) { return }

        $allBytes = $ms.ToArray()
        $headerStr = [System.Text.Encoding]::ASCII.GetString($allBytes, 0, $headerEnd)
        $lines = $headerStr -split "`r`n"
        $reqParts = $lines[0] -split ' '
        $method = $reqParts[0]
        $rawUrl = if ($reqParts.Length -gt 1) { $reqParts[1] } else { '/' }
        $path = ($rawUrl -split '\?')[0]

        $contentLength = 0
        foreach ($line in $lines) {
            if ($line -match '^(?i)Content-Length:\s*(\d+)') {
                $contentLength = [int]$matches[1]
            }
        }

        if ($contentLength -gt 0) {
            $already = $allBytes.Length - $headerEnd
            while ($already -lt $contentLength) {
                $read = $stream.Read($buffer, 0, $buffer.Length)
                if ($read -le 0) { break }
                $ms.Write($buffer, 0, $read)
                $already += $read
            }
            $allBytes = $ms.ToArray()
        }

        if ($method -eq 'GET' -and ($path -eq '/' -or $path -eq '/index.html')) {
            $bytes = [System.IO.File]::ReadAllBytes($IndexPath)
            Send-Response -Stream $stream -StatusCode 200 -StatusText 'OK' -ContentType 'text/html; charset=utf-8' -BodyBytes $bytes
        }
        elseif ($method -eq 'GET' -and $path -eq '/api/state') {
            if (Test-Path $DataPath) {
                $bytes = [System.IO.File]::ReadAllBytes($DataPath)
            } else {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes('{}')
            }
            Send-Response -Stream $stream -StatusCode 200 -StatusText 'OK' -ContentType 'application/json; charset=utf-8' -BodyBytes $bytes
        }
        elseif ($method -eq 'POST' -and $path -eq '/api/state') {
            $bodyLen = [Math]::Min($contentLength, $allBytes.Length - $headerEnd)
            $bodyStr = [System.Text.Encoding]::UTF8.GetString($allBytes, $headerEnd, $bodyLen)
            [System.IO.File]::WriteAllText($DataPath, $bodyStr, (New-Object System.Text.UTF8Encoding($false)))
            $okBytes = [System.Text.Encoding]::UTF8.GetBytes('{"ok":true}')
            Send-Response -Stream $stream -StatusCode 200 -StatusText 'OK' -ContentType 'application/json; charset=utf-8' -BodyBytes $okBytes
        }
        else {
            $nf = [System.Text.Encoding]::UTF8.GetBytes('Not Found')
            Send-Response -Stream $stream -StatusCode 404 -StatusText 'Not Found' -ContentType 'text/plain' -BodyBytes $nf
        }
    } catch {
        # Abaikan error koneksi / handshake client
    } finally {
        $Client.Close()
    }
}

try {
    while ($true) {
        if ($Listener.Pending()) {
            Handle-Client -Client $Listener.AcceptTcpClient() -UseSsl ([bool]$Https)
        }
        elseif ($LocalHttpListener -and $LocalHttpListener.Pending()) {
            Handle-Client -Client $LocalHttpListener.AcceptTcpClient() -UseSsl $false
        }
        else {
            Start-Sleep -Milliseconds 15
        }
    }
} finally {
    $Listener.Stop()
    if ($LocalHttpListener) { $LocalHttpListener.Stop() }
}
