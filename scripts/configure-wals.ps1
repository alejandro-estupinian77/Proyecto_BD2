Write-Host "=== CONFIGURANDO WAL ARCHIVING ===" -ForegroundColor Cyan

# 1. Crear directorio
mkdir ../primary/archive -Force

# 2. Configurar PostgreSQL en primary
docker exec primary bash -c "
echo 'wal_level = replica' >> /var/lib/postgresql/data/postgresql.conf
echo 'archive_mode = on' >> /var/lib/postgresql/data/postgresql.conf
echo 'archive_command = ''cp %p /wal_archive/%f''' >> /var/lib/postgresql/data/postgresql.conf
echo 'max_wal_senders = 10' >> /var/lib/postgresql/data/postgresql.conf
"

# 3. Reiniciar primary
Write-Host "Reiniciando primary..." -ForegroundColor Yellow
docker restart primary
Start-Sleep -Seconds 10

# 4. Verificar configuración
Write-Host "Verificando configuracion WAL..." -ForegroundColor Green
docker exec primary psql -U postgres -c "SELECT name, setting FROM pg_settings WHERE name LIKE 'archive%' OR name LIKE 'wal_level';"

# 5. Probar archiving
Write-Host "Probando archiving WAL..." -ForegroundColor Green
docker exec primary psql -U postgres -c "SELECT pg_switch_wal();"
Start-Sleep -Seconds 2

# 6. Ver archivos WAL
Write-Host "Archivos WAL creados:" -ForegroundColor Green
docker exec primary ls -la /wal_archive/

Write-Host "`nLISTO! WAL configurado" -ForegroundColor Green