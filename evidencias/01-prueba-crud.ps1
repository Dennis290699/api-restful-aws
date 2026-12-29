<#
.SYNOPSIS
    Ejecuta pruebas funcionales CRUD completas contra la API RESTful desplegada detras del ALB.
.DESCRIPTION
    Valida Health Check, POST (201 y 400), GET listado (200), GET por ID (200),
    PUT (200), DELETE (204) y GET posterior a eliminacion (404), mostrando
    codigo HTTP, headers X-Instance-Hostname / X-Instance-IP y cuerpo JSON.
.EXAMPLE
    .\01-prueba-crud.ps1 -AlbUrl "http://mi-alb.us-east-1.elb.amazonaws.com"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, HelpMessage = "URL base o DNS del Application Load Balancer")]
    [string]$AlbUrl
)

$ErrorActionPreference = "Stop"

# Normalizar URL base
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

    try {
        $resp = Invoke-WebRequest @params
        $statusCode = [int]$resp.StatusCode
        $hostname = $resp.Headers["X-Instance-Hostname"]
        $privateIp = $resp.Headers["X-Instance-IP"]
        $rawContent = $resp.Content
    }
    catch {
        $webResp = $_.Exception.Response
        if ($null -eq $webResp) {
            throw
        }
        $statusCode = [int]$webResp.StatusCode
        $hostname = $webResp.Headers["X-Instance-Hostname"]
        $privateIp = $webResp.Headers["X-Instance-IP"]
        $stream = $webResp.GetResponseStream()
        $reader = New-Object System.IO.StreamReader($stream)
        $rawContent = $reader.ReadToEnd()
        $reader.Close()
    }

    return [PSCustomObject]@{
        Method      = $Method
        Uri         = $uri
        StatusCode  = $statusCode
        Hostname    = $hostname
        PrivateIp   = $privateIp
        RawContent  = $rawContent
    }
}

function Show-ApiResult {
    param(
        [string]$Title,
        [int]$ExpectedStatus,
        [PSCustomObject]$Result
    )

    $ok = ($Result.StatusCode -eq $ExpectedStatus)
    $color = if ($ok) { "Green" } else { "Red" }
    $badge = if ($ok) { "OK" } else { "ERROR (esperado $ExpectedStatus)" }

    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host " Request            : $($Result.Method) $($Result.Uri)"
    Write-Host " HTTP Status        : $($Result.StatusCode) [$badge]" -ForegroundColor $color
    Write-Host " X-Instance-Hostname: $($Result.Hostname)" -ForegroundColor Yellow
    Write-Host " X-Instance-IP      : $($Result.PrivateIp)" -ForegroundColor Yellow

    if ([string]::IsNullOrWhiteSpace($Result.RawContent)) {
        Write-Host " Body               : <vacio>" -ForegroundColor DarkGray
    }
    else {
        Write-Host " Body JSON:"
        try {
            $pretty = ($Result.RawContent | ConvertFrom-Json | ConvertTo-Json -Depth 6)
            Write-Host $pretty
        }
        catch {
            Write-Host $Result.RawContent
        }
    }
}

Write-Host "Iniciando pruebas funcionales CRUD contra: $baseUrl" -ForegroundColor White

# 1. Health Check Ready
$rHealth = Invoke-ApiRequest -Method "GET" -Path "/q/health/ready"
Show-ApiResult -Title "1. HEALTH CHECK (/q/health/ready)" -ExpectedStatus 200 -Result $rHealth

# 2. POST /productos (201 Created)
$nuevoProducto = @{
    nombre      = "Laptop Dell Latitude 5440"
    descripcion = "Portatil empresarial 16GB RAM 512GB SSD"
    precio      = 1299.99
    stock       = 15
    categoria   = "Tecnologia"
}
$rPost = Invoke-ApiRequest -Method "POST" -Path "/productos" -Body $nuevoProducto
Show-ApiResult -Title "2. POST /productos (Creacion valida)" -ExpectedStatus 201 -Result $rPost

if ($rPost.StatusCode -ne 201) {
    Write-Error "No se pudo crear el producto de prueba. Abortando secuencia CRUD."
    exit 1
}

$createdJson = $rPost.RawContent | ConvertFrom-Json
$productoId = $createdJson.data.id
Write-Host " -> ID creado para pruebas siguientes: $productoId" -ForegroundColor Green

# 3. POST /productos invalido (400 Bad Request)
$productoInvalido = @{
    nombre      = ""
    descripcion = "Prueba de validacion Bean Validation"
    precio      = -5
    stock       = -1
    categoria   = ""
}
$rPostBad = Invoke-ApiRequest -Method "POST" -Path "/productos" -Body $productoInvalido
Show-ApiResult -Title "3. POST /productos (Validacion invalida -> 400)" -ExpectedStatus 400 -Result $rPostBad

# 4. GET /productos (200 OK)
$rList = Invoke-ApiRequest -Method "GET" -Path "/productos"
Show-ApiResult -Title "4. GET /productos (Listado completo)" -ExpectedStatus 200 -Result $rList

# 5. GET /productos/{id} (200 OK)
$rGetOne = Invoke-ApiRequest -Method "GET" -Path "/productos/$productoId"
Show-ApiResult -Title "5. GET /productos/$productoId (Consulta por ID)" -ExpectedStatus 200 -Result $rGetOne

# 6. PUT /productos/{id} (200 OK)
$productoActualizado = @{
    nombre      = "Laptop Dell Latitude 5440 Pro"
    descripcion = "Actualizada a 32GB RAM 1TB NVMe"
    precio      = 1499.50
    stock       = 10
    categoria   = "Tecnologia"
}
$rPut = Invoke-ApiRequest -Method "PUT" -Path "/productos/$productoId" -Body $productoActualizado
Show-ApiResult -Title "6. PUT /productos/$productoId (Actualizacion)" -ExpectedStatus 200 -Result $rPut

# 7. DELETE /productos/{id} (204 No Content)
$rDel = Invoke-ApiRequest -Method "DELETE" -Path "/productos/$productoId"
Show-ApiResult -Title "7. DELETE /productos/$productoId (Eliminacion)" -ExpectedStatus 204 -Result $rDel

# 8. GET /productos/{id} despues de eliminar (404 Not Found)
$rGetAfterDel = Invoke-ApiRequest -Method "GET" -Path "/productos/$productoId"
Show-ApiResult -Title "8. GET /productos/$productoId (Verificacion 404 tras eliminar)" -ExpectedStatus 404 -Result $rGetAfterDel

Write-Host ""
Write-Host "Pruebas CRUD finalizadas." -ForegroundColor Green
