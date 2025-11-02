Write-Host "=== CONFIGURANDO REPLICAS ===" -ForegroundColor Cyan

# Parámetros
$NetworkName = "proyecto_bd2_ranjuanero_net"
$ReplicationUser = "replication_user"
$ReplicationPassword = "replica123"

try {
    # 1. Verificar que primary esté funcionando
    Write-Host "1. Verificando primary..." -ForegroundColor Yellow
    docker exec primary psql -U postgres -c "SELECT 1;" 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Primary no está respondiendo"
    }

    # 2. Detener y limpiar réplicas
    Write-Host "2. Limpiando réplicas anteriores..." -ForegroundColor Yellow
    docker stop standby read 2>$null
    Start-Sleep -Seconds 3
    Remove-Item -Recurse -Force "standby/data/*", "read/data/*" -ErrorAction SilentlyContinue

    # 3. Configurar standby CON CONTRASEÑA
    Write-Host "3. Creando standby..." -ForegroundColor Green
    docker run --rm --network $NetworkName `
        -v "${pwd}/standby/data:/var/lib/postgresql/data" `
        -e "PGPASSWORD=$ReplicationPassword" `
        postgres:15 `
        pg_basebackup -h primary -p 5432 -U $ReplicationUser -D /var/lib/postgresql/data -Fp -Xs -R -P -v

    if ($LASTEXITCODE -ne 0) { 
        throw "Error creando standby. Código: $LASTEXITCODE" 
    }

    # 4. Configurar read replica CON CONTRASEÑA
    Write-Host "4. Creando read replica..." -ForegroundColor Green
    docker run --rm --network $NetworkName `
        -v "${pwd}/read/data:/var/lib/postgresql/data" `
        -e "PGPASSWORD=$ReplicationPassword" `
        postgres:15 `
        pg_basebackup -h primary -p 5432 -U $ReplicationUser -D /var/lib/postgresql/data -Fp -Xs -R -P -v

    if ($LASTEXITCODE -ne 0) { 
        throw "Error creando read replica. Código: $LASTEXITCODE" 
    }

    # 5. Iniciar réplicas
    Write-Host "5. Iniciando réplicas..." -ForegroundColor Yellow
    docker-compose up -d standby read

    # 6. Verificar
    Write-Host "6. Verificando estado..." -ForegroundColor Green
    Start-Sleep -Seconds 10
    
    Write-Host "`n--- CONTENEDORES ---" -ForegroundColor Cyan
    docker-compose ps
    
    Write-Host "`n--- ESTADO REPLICACION ---" -ForegroundColor Cyan
    docker exec primary psql -U postgres -c "SELECT client_addr, application_name, state, sync_state FROM pg_stat_replication;"

    Write-Host "`n=== CONFIGURACION EXITOSA ===" -ForegroundColor Green

} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}