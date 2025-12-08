# Script para configurar Render MCP Server en Cursor
# Ejecutar: .\configurar_render_mcp.ps1

Write-Host "🔧 Configurando Render MCP Server en Cursor...`n" -ForegroundColor Cyan

# Ruta del archivo de configuración
$mcpConfigPath = "$env:USERPROFILE\.cursor\mcp.json"
$cursorDir = Split-Path $mcpConfigPath

# Crear directorio si no existe
if (-not (Test-Path $cursorDir)) {
    Write-Host "📁 Creando directorio .cursor..." -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $cursorDir -Force | Out-Null
}

# Pedir API key
Write-Host "🔑 Necesito tu API Key de Render" -ForegroundColor Yellow
Write-Host "   1. Ve a: https://dashboard.render.com" -ForegroundColor White
Write-Host "   2. Account Settings > API Keys > Create API Key" -ForegroundColor White
Write-Host ""
$apiKey = Read-Host "   Ingresa tu API Key de Render"

if ([string]::IsNullOrWhiteSpace($apiKey)) {
    Write-Host "❌ API Key no puede estar vacía" -ForegroundColor Red
    exit 1
}

# Crear configuración
$config = @{
    mcpServers = @{
        render = @{
            url = "https://mcp.render.com/mcp"
            headers = @{
                Authorization = "Bearer $apiKey"
            }
        }
    }
} | ConvertTo-Json -Depth 10

# Guardar configuración
try {
    $config | Out-File -FilePath $mcpConfigPath -Encoding UTF8 -Force
    Write-Host "`n✅ Configuración guardada en: $mcpConfigPath" -ForegroundColor Green
    Write-Host "`n📋 Configuración creada:" -ForegroundColor Cyan
    Write-Host $config -ForegroundColor White
    Write-Host "`n⚠️  IMPORTANTE:" -ForegroundColor Yellow
    Write-Host "   1. REINICIA Cursor para que cargue la configuración" -ForegroundColor White
    Write-Host "   2. Después de reiniciar, puedes pedirme cosas como:" -ForegroundColor White
    Write-Host "      - 'Lista mis servicios de Render'" -ForegroundColor Gray
    Write-Host "      - 'Crea un servicio web llamado la-tienda-server'" -ForegroundColor Gray
    Write-Host "      - 'Agrega GEMINI_API_KEY a mi servicio'" -ForegroundColor Gray
    Write-Host "`n✨ ¡Listo! Reinicia Cursor y podrás gestionar Render desde aquí." -ForegroundColor Green
} catch {
    Write-Host "❌ Error al guardar configuración: $_" -ForegroundColor Red
    exit 1
}

