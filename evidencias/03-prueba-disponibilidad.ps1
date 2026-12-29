<#
.SYNOPSIS
    Ejecuta un bucle continuo de peticiones contra el ALB para demostrar
    alta disponibilidad mientras se detiene temporalmente una instancia EC2.
.DESCRIPTION
    Envia peticiones GET /productos cada IntervalSeconds segundos mostrando hora,
    codigo HTTP, X-Instance-Hostname, X-Instance-IP y latencia en milisegundos.
    Presiona Ctrl+C para detener y ver el resumen final de disponibilidad.
.EXAMPLE
    .\03-prueba-disponibilidad.ps1 -AlbUrl "http://mi-alb.us-east-1.elb.amazonaws.com"
    .\03-prueba-disponibilidad.ps1 -AlbUrl "http://mi-alb.us-east-1.elb.amazonaws.com" -IntervalSeconds 2 -DurationSeconds 120
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, HelpMessage = "URL base o DNS del Application Load Balancer")]
    [string]$AlbUrl,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 30)]
    [int]$IntervalSeconds = 2,

    [Parameter(Mandatory = $false, HelpMessage = "Duracion en segundos (0 = infinito hasta Ctrl+C)")]
    [ValidateRange(0, 3600)]
    [int]$DurationSeconds = 0,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 30)]
    [int]$TimeoutSec = 5
)

$baseUrl = $AlbUrl.Trim().TrimEnd("/")
if ($baseUrl -notmatch "^https?://") {
    $baseUrl = "http://$baseUrl"
}

$endpoint = "$baseUrl/productos"

Write-Host "================================================================" -ForegroundColor Cyan
Write-Host " PRUEBA DE ALTA DISPONIBILIDAD (CONTINUIDAD ANTE CAIDA DE 1 EC2)" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host " Endpoint  : $endpoint"
Write-Host " Intervalo : cada $IntervalSeconds s | Timeout: $TimeoutSec s"
Write-Host " Instruccion: Deten temporalmente 1 instancia EC2 en AWS Console" -ForegroundColor Yellow
Write-Host "              (EC2 -> Instances -> Stop instance) o con AWS CLI:" -ForegroundColor Yellow
Write-Host "              aws ec2 stop-instances --instance-ids <INSTANCE_ID>" -ForegroundColor Yellow
Write-Host " Presiona Ctrl+C para finalizar y ver el resumen." -ForegroundColor White
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan

$total = 0
$okCount = 0
$failCount = 0
$porInstancia = @{}
$inicio = Get-Date

try {
    while ($true) {
        if ($DurationSeconds -gt 0 -and ((Get-Date) - $inicio).TotalSeconds -ge $DurationSeconds) {
            break
        }

        $total++
        $hora = (Get-Date).ToString("HH:mm:ss")
        $sw = [System.Diagnostics.Stopwatch]::StartNew()

        try {
            $resp = Invoke-WebRequest -Uri $endpoint -Method GET -UseBasicParsing -TimeoutSec $TimeoutSec
            $sw.Stop()

            $status = [int]$resp.StatusCode
            $hostname = $resp.Headers["X-Instance-Hostname"]
            $ip = $resp.Headers["X-Instance-IP"]
            $key = "$hostname|$ip"

            if (-not $porInstancia.ContainsKey($key)) {
                $porInstancia[$key] = 0
            }
            $porInstancia[$key]++
            $okCount++

            Write-Host ("[{0}] #{1:D3} | HTTP {2} | {3,-26} | {4,-14} | {5,4} ms" -f $hora, $total, $status, $hostname, $ip, $sw.ElapsedMilliseconds) -ForegroundColor Green
        }
        catch {
            $sw.Stop()
            $failCount++

            $statusText = "ERROR"
            if ($null -ne $_.Exception.Response) {
                $statusText = "HTTP $([int]$_.Exception.Response.StatusCode)"
            }
            Write-Host ("[{0}] #{1:D3} | {2,-8} | {3} ({4} ms)" -f $hora, $total, $statusText, $_.Exception.Message, $sw.ElapsedMilliseconds) -ForegroundColor Red
        }

        Start-Sleep -Seconds $IntervalSeconds
    }
}
finally {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Yellow
    Write-Host " RESUMEN DE DISPONIBILIDAD" -ForegroundColor Yellow
    Write-Host "================================================================" -ForegroundColor Yellow

    $pct = if ($total -gt 0) { [math]::Round(($okCount / $total) * 100, 2) } else { 0 }
    Write-Host " Total de peticiones : $total"
    Write-Host " Exitosas (200 OK)   : $okCount" -ForegroundColor Green
    Write-Host " Fallidas            : $failCount" -ForegroundColor $(if ($failCount -eq 0) { "Green" } else { "Red" })
    Write-Host " Disponibilidad      : $pct %" -ForegroundColor Cyan

    if ($porInstancia.Count -gt 0) {
        Write-Host ""
        Write-Host " Respuestas por instancia EC2:" -ForegroundColor White
        $resumen = foreach ($k in ($porInstancia.Keys | Sort-Object)) {
            $parts = $k -split "\|"
            [PSCustomObject]@{
                Hostname   = $parts[0]
                PrivateIP  = $parts[1]
                Peticiones = $porInstancia[$k]
            }
        }
        $resumen | Format-Table -AutoSize
    }
}
