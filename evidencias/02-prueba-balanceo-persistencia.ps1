<#
.SYNOPSIS
    Verifica el balanceo de carga (round-robin) entre las 3 instancias EC2
    y la persistencia compartida en Amazon RDS PostgreSQL.
.DESCRIPTION
    1) Crea un producto mediante POST /productos y registra la instancia EC2 que lo atendio.
    2) Consulta ese mismo producto mediante GET /productos/{id} varias veces hasta
       comprobar que las otras instancias EC2 tambien leen el mismo registro desde RDS.
    3) Ejecuta un lote de peticiones GET /productos y muestra el conteo por instancia
       para evidenciar la distribucion entre las 3 EC2.
.EXAMPLE
    .\02-prueba-balanceo-persistencia.ps1 -AlbUrl "http://mi-alb.us-east-1.elb.amazonaws.com"
    .\02-prueba-balanceo-persistencia.ps1 -AlbUrl "http://mi-alb.us-east-1.elb.amazonaws.com" -TotalRequests 15
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, HelpMessage = "URL base o DNS del Application Load Balancer")]
    [string]$AlbUrl,

    [Parameter(Mandatory = $false)]
    [ValidateRange(6, 100)]
    [int]$TotalRequests = 12,

    [Parameter(Mandatory = $false)]
    [switch]$KeepTestProduct
)

$ErrorActionPreference = "Stop"

$baseUrl = $AlbUrl.Trim().TrimEnd("/")
if ($baseUrl -notmatch "^https?://") {
    $baseUrl = "http://$baseUrl"
}

function Invoke-ApiRequest {
    param(
        [string]$Method,
        [string]$Path,
        [object]$Body = $null
    )

    $uri = "$baseUrl$Path"
    $params = @{
        Uri             = $uri
        Method          = $Method
        UseBasicParsing = $true
        TimeoutSec      = 15
    }

    if ($null -ne $Body) {
        $params["ContentType"] = "application/json; charset=utf-8"
        $params["Body"] = ($Body | ConvertTo-Json -Depth 5)
    }

    $resp = Invoke-WebRequest @params
    return [PSCustomObject]@{
        StatusCode = [int]$resp.StatusCode
        Hostname   = $resp.Headers["X-Instance-Hostname"]
        PrivateIp  = $resp.Headers["X-Instance-IP"]
        Content    = $resp.Content
    }
}

Write-Host "================================================================" -ForegroundColor Cyan
Write-Host " PARTE A: PERSISTENCIA COMPARTIDA ENTRE INSTANCIAS (STATELESS)" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan

$payload = @{
    nombre      = "Monitor LG UltraWide 34"
    descripcion = "Producto creado para validar persistencia compartida en RDS"
    precio      = 549.00
    stock       = 8
    categoria   = "Monitores"
}

$postResp = Invoke-ApiRequest -Method "POST" -Path "/productos" -Body $payload
$postJson = $postResp.Content | ConvertFrom-Json
$productoId = $postJson.data.id
$creatorKey = "$($postResp.Hostname) ($($postResp.PrivateIp))"

Write-Host (" [POST /productos] HTTP {0} | ID={1} | Atendido por: {2}" -f $postResp.StatusCode, $productoId, $creatorKey) -ForegroundColor Green

$instanciasLectura = @{}
$otrasInstancias = @{}

Write-Host ""
Write-Host " Consultando GET /productos/$productoId a traves del ALB para leer desde otras EC2..." -ForegroundColor White

for ($i = 1; $i -le 12; $i++) {
    $getResp = Invoke-ApiRequest -Method "GET" -Path "/productos/$productoId"
    $getJson = $getResp.Content | ConvertFrom-Json
    $key = "$($getResp.Hostname) ($($getResp.PrivateIp))"

    $instanciasLectura[$key] = $true
    if ($key -ne $creatorKey) {
        $otrasInstancias[$key] = $true
    }

    $marker = if ($key -eq $creatorKey) { "MISMA instancia creadora" } else { "OTRA instancia (RDS compartida)" }
    $color = if ($key -eq $creatorKey) { "DarkYellow" } else { "Green" }

    Write-Host ("  #{0:D2} | HTTP {1} | {2,-42} | Producto='{3}' | {4}" -f $i, $getResp.StatusCode, $key, $getJson.data.nombre, $marker) -ForegroundColor $color

    if ($otrasInstancias.Count -ge 2) {
        Write-Host " -> Confirmado: el producto creado en $creatorKey fue leido desde las otras 2 instancias EC2." -ForegroundColor Green
        break
    }
}

Write-Host ""
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host " PARTE B: BALANCEO DE CARGA ($TotalRequests PETICIONES GET /productos)" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan

$conteo = @{}

for ($i = 1; $i -le $TotalRequests; $i++) {
    $resp = Invoke-ApiRequest -Method "GET" -Path "/productos"
    $key = "$($resp.Hostname)|$($resp.PrivateIp)"

    if (-not $conteo.ContainsKey($key)) {
        $conteo[$key] = 0
    }
    $conteo[$key]++

    Write-Host ("  Peticion #{0:D2} | HTTP {1} | Hostname: {2,-26} | IP Privada: {3}" -f $i, $resp.StatusCode, $resp.Hostname, $resp.PrivateIp)
}

Write-Host ""
Write-Host "-------------------- RESUMEN DE DISTRIBUCION -------------------" -ForegroundColor Yellow

$tabla = foreach ($k in ($conteo.Keys | Sort-Object)) {
    $parts = $k -split "\|"
    [PSCustomObject]@{
        Hostname   = $parts[0]
        PrivateIP  = $parts[1]
        Peticiones = $conteo[$k]
    }
}
$tabla | Format-Table -AutoSize

$distintas = $conteo.Keys.Count
if ($distintas -ge 3) {
    Write-Host "RESULTADO: OK - Trafico distribuido entre $distintas instancias EC2 distintas." -ForegroundColor Green
}
else {
    Write-Host "ADVERTENCIA: Solo respondieron $distintas instancia(s) distinta(s). Verifique que los 3 targets esten 'healthy' en el Target Group." -ForegroundColor Red
}

# Limpieza del producto de prueba (salvo que se indique -KeepTestProduct)
if (-not $KeepTestProduct) {
    $delResp = Invoke-ApiRequest -Method "DELETE" -Path "/productos/$productoId"
    Write-Host ""
    Write-Host ("Limpieza: DELETE /productos/{0} -> HTTP {1} (atendido por {2} / {3})" -f $productoId, $delResp.StatusCode, $delResp.Hostname, $delResp.PrivateIp) -ForegroundColor DarkGray
}
