# Script para subir el proyecto a GitHub
# Ejecutar: .\SUBIR_A_GITHUB.ps1

Write-Host "🚀 Preparando proyecto para GitHub..." -ForegroundColor Cyan

# Verificar que estamos en un repositorio git
if (-not (Test-Path .git)) {
    Write-Host "❌ Error: No se encontró un repositorio git. Ejecuta 'git init' primero." -ForegroundColor Red
    exit 1
}

# Verificar estado
Write-Host "`n📋 Verificando estado del repositorio..." -ForegroundColor Yellow
git status --short

# Preguntar si continuar
$continuar = Read-Host "`n¿Deseas continuar con el commit? (S/N)"
if ($continuar -ne "S" -and $continuar -ne "s") {
    Write-Host "❌ Operación cancelada." -ForegroundColor Red
    exit 0
}

# Agregar todos los archivos
Write-Host "`n📦 Agregando archivos al staging..." -ForegroundColor Yellow
git add .

# Hacer commit
Write-Host "💾 Creando commit..." -ForegroundColor Yellow
$mensaje = "Initial commit: La Tienda El Jichi - Aplicación completa con panel web y móvil"
git commit -m $mensaje

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Commit creado exitosamente!" -ForegroundColor Green
    
    # Verificar si ya existe el remote
    $remote = git remote get-url origin 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "`n🔗 Configurando repositorio remoto..." -ForegroundColor Yellow
        git remote add origin https://github.com/TheDuckHacker/Mi-Tienda.git
    } else {
        Write-Host "`n🔗 Repositorio remoto ya configurado: $remote" -ForegroundColor Yellow
    }
    
    # Cambiar a rama main
    Write-Host "`n🌿 Configurando rama main..." -ForegroundColor Yellow
    git branch -M main
    
    # Preguntar si hacer push
    $hacerPush = Read-Host "`n¿Deseas subir el código a GitHub ahora? (S/N)"
    if ($hacerPush -eq "S" -or $hacerPush -eq "s") {
        Write-Host "`n⬆️  Subiendo código a GitHub..." -ForegroundColor Yellow
        git push -u origin main
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "`n✅ ¡Código subido exitosamente a GitHub!" -ForegroundColor Green
            Write-Host "`n📝 Próximos pasos:" -ForegroundColor Cyan
            Write-Host "   1. Ve a https://github.com/TheDuckHacker/Mi-Tienda" -ForegroundColor White
            Write-Host "   2. Haz el repositorio privado (Settings > Danger Zone)" -ForegroundColor White
            Write-Host "   3. Sigue las instrucciones en RENDER_SETUP.md para desplegar" -ForegroundColor White
        } else {
            Write-Host "`n❌ Error al subir el código. Verifica tus credenciales de GitHub." -ForegroundColor Red
        }
    } else {
        Write-Host "`n📝 Para subir el código más tarde, ejecuta:" -ForegroundColor Cyan
        Write-Host "   git push -u origin main" -ForegroundColor White
    }
} else {
    Write-Host "❌ Error al crear el commit." -ForegroundColor Red
}

Write-Host "`n✨ Proceso completado!" -ForegroundColor Cyan

