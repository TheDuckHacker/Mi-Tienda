# Script para desplegar en Vercel
# Ejecuta este script después de autenticarte con: vercel login

Write-Host "`n🚀 Desplegando en Vercel...`n" -ForegroundColor Cyan

# Verificar autenticación
Write-Host "Verificando autenticación..." -ForegroundColor Yellow
$whoami = vercel whoami 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ No estás autenticado en Vercel" -ForegroundColor Red
    Write-Host "`nPor favor, ejecuta primero:" -ForegroundColor Yellow
    Write-Host "   vercel login`n" -ForegroundColor White
    exit 1
}

Write-Host "✅ Autenticado correctamente`n" -ForegroundColor Green

# Desplegar
Write-Host "Desplegando proyecto..." -ForegroundColor Yellow
vercel deploy --yes --prod

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n✅ ¡Despliegue completado!`n" -ForegroundColor Green
    Write-Host "Tu página web está disponible en la URL que Vercel mostró arriba.`n" -ForegroundColor Cyan
} else {
    Write-Host "`n❌ Error en el despliegue. Revisa los mensajes arriba.`n" -ForegroundColor Red
}

