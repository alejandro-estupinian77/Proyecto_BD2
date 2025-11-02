# Backup específico para la base de datos sanjuanero
$BACKUP_DIR = "backups"
$DATE = Get-Date -Format "yyyyMMdd_HHmmss"
$BACKUP_FILE = "$BACKUP_DIR\sanjuanero_backup_$DATE.sql"

Write-Host "=== BACKUP BASE DE DATOS SANJUANERO ===" -ForegroundColor Cyan

# Crear directorio
if (!(Test-Path $BACKUP_DIR)) {
    New-Item -ItemType Directory -Path $BACKUP_DIR -Force
}

Write-Host "Conectando a PostgreSQL..." -ForegroundColor Yellow

# Verificar que la base de datos existe
$dbExists = docker exec primary psql -U postgres -d sanjuanero -c "SELECT 1;" 2>&1

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ La base de datos 'sanjuanero' no existe o no se puede acceder" -ForegroundColor Red
    Write-Host "Creando la base de datos primero..." -ForegroundColor Yellow
    docker exec primary psql -U postgres -c "CREATE DATABASE sanjuanero;"
}

# Verificar tablas en la base de datos
Write-Host "`nTablas en la base de datos:" -ForegroundColor Yellow
docker exec primary psql -U postgres -d sanjuanero -c "
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
ORDER BY table_name;" -t

# Crear backup
Write-Host "`nCreando backup..." -ForegroundColor Green
docker exec primary pg_dump -U postgres -d sanjuanero --verbose > $BACKUP_FILE

if ($LASTEXITCODE -eq 0) {
    $file = Get-Item $BACKUP_FILE
    $size = [math]::Round($file.Length/1024, 2)
    
    Write-Host "`n✅ BACKUP EXITOSO" -ForegroundColor Green
    Write-Host "   Base de datos: sanjuanero" -ForegroundColor White
    Write-Host "   Archivo: $($file.Name)" -ForegroundColor White
    Write-Host "   Tamaño: $size KB" -ForegroundColor White
    
    # Verificar contenido
    $lineCount = (Get-Content $BACKUP_FILE).Count
    Write-Host "   Líneas: $lineCount" -ForegroundColor White
    
    if ($lineCount -gt 10) {
        Write-Host "`nMuestra del contenido:" -ForegroundColor Yellow
        Get-Content $BACKUP_FILE -Head 3 | ForEach-Object { Write-Host "   $_" -ForegroundColor Gray }
        Write-Host "   ..." -ForegroundColor Gray
        Get-Content $BACKUP_FILE -Tail 2 | ForEach-Object { Write-Host "   $_" -ForegroundColor Gray }
    }
} else {
    Write-Host "`n❌ ERROR EN EL BACKUP" -ForegroundColor Red
}

Write-Host "`n=== BACKUP COMPLETADO ===" -ForegroundColor Cyan