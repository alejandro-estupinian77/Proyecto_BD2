# 1. Verificar el estado de las réplicas
Write-Host "=== VERIFICACION COMPLETA DEL ESTADO ===" -ForegroundColor Cyan

Write-Host "`n1. Estado de replicación en PRIMARY:" -ForegroundColor Yellow
docker exec primary psql -U postgres -c "
SELECT 
    application_name,
    client_addr,
    state,
    sync_state,
    write_lag,
    replay_lag,
    sync_priority
FROM pg_stat_replication;"

Write-Host "`n2. Verificar si las réplicas están en modo recovery:" -ForegroundColor Yellow
Write-Host "Standby: " -NoNewline
docker exec standby psql -U postgres -c "SELECT pg_is_in_recovery();" -t

Write-Host "Read: " -NoNewline
docker exec read psql -U postgres -c "SELECT pg_is_in_recovery();" -t

Write-Host "`n3. Verificar logs de las réplicas:" -ForegroundColor Yellow
Write-Host "--- Logs Standby (últimas 10 líneas) ---" -ForegroundColor Green
docker logs standby --tail 10

Write-Host "`n--- Logs Read (últimas 10 líneas) ---" -ForegroundColor Green
docker logs read --tail 10