# Script pour demarrer les services et lancer la migration automatiquement
Write-Host "Demarrage des services de migration..." -ForegroundColor Green

# Demarrer tous les services
docker-compose up -d

Write-Host "`nAttente que les services soient prets..." -ForegroundColor Yellow

# Fonction pour attendre qu'un service soit pret
function Wait-ForService {
    param($ServiceName, $TestCommand, $Description)
    
    Write-Host "   Attente de $Description..." -ForegroundColor Gray
    $maxAttempts = 60
    $attempt = 0
    
    do {
        Start-Sleep -Seconds 3
        $attempt++
        try {
            $result = Invoke-Expression $TestCommand 2>$null
            if ($result -and ($result -match "alive" -or $result -match "accepting")) {
                Write-Host "   [OK] $Description est pret" -ForegroundColor Green
                return $true
            }
        }
        catch {
            # Continue trying
        }
        
        if ($attempt % 10 -eq 0) {
            Write-Host "   ... tentative $attempt/$maxAttempts" -ForegroundColor Gray
        }
    } while ($attempt -lt $maxAttempts)
    
    Write-Host "   [ERREUR] Timeout pour $Description" -ForegroundColor Red
    return $false
}

# Fonction pour attendre le chargement complet du dump MySQL
function Wait-ForMySQLDump {
    Write-Host "   Attente du chargement complet du dump MySQL..." -ForegroundColor Gray
    
    $maxAttempts = 120  # 10 minutes max
    $attempt = 0
    $expectedTables = 26
    $expectedBudgetRows = 1000000  # Au moins 1M de lignes dans budget
    
    do {
        Start-Sleep -Seconds 5
        $attempt++
        
        try {
            # Compter les tables
            $tableCount = docker exec mysql-source mysql -u user -ppassword -D awr -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='awr';" -s -N 2>$null
            $tableCount = if ($tableCount) { [int]$tableCount.Trim() } else { 0 }
            
            # Compter les lignes dans budget (si la table existe)
            $budgetCount = 0
            try {
                $budgetCountStr = docker exec mysql-source mysql -u user -ppassword -D awr -e "SELECT COUNT(*) FROM budget;" -s -N 2>$null
                if ($budgetCountStr -and $budgetCountStr.Trim() -ne "") {
                    $budgetCount = [int]$budgetCountStr.Trim()
                }
            }
            catch {
                # Table budget n'existe pas encore
            }
            
            # Verifier les processus MySQL actifs
            $processes = docker exec mysql-source mysql -u user -ppassword -e "SHOW PROCESSLIST;" 2>$null
            $hasImportProcess = $processes -match "dump\.sql" -or $processes -match "LOAD DATA" -or $processes -match "INSERT"
            
            if ($attempt % 6 -eq 0) {
                # Afficher toutes les 30 secondes
                $status = if ($hasImportProcess) { "processus d'import actif" } else { "aucun processus d'import" }
                Write-Host "   ... $tableCount tables, $budgetCount lignes budget, $status" -ForegroundColor Gray
            }
            
            # Conditions pour considerer que l'import est termine
            if ($tableCount -ge $expectedTables -and $budgetCount -ge $expectedBudgetRows -and -not $hasImportProcess) {
                Write-Host "   [OK] Import termine: $tableCount tables, $budgetCount lignes budget" -ForegroundColor Green
                return $true
            }
            
        }
        catch {
            if ($attempt % 12 -eq 0) {
                # Afficher toutes les minutes
                Write-Host "   ... MySQL pas encore accessible, tentative $attempt/$maxAttempts" -ForegroundColor Gray
            }
        }
        
    } while ($attempt -lt $maxAttempts)
    
    Write-Host "   [ATTENTION] Timeout atteint, mais continuons avec $tableCount tables" -ForegroundColor Yellow
    return $true  # Continuer même si timeout
}

# Attendre MySQL et le chargement du dump
$mysqlReady = Wait-ForService "mysql-source" "docker exec mysql-source mysqladmin ping -h localhost -u user -ppassword" "MySQL"

# Attendre PostgreSQL
$postgresReady = Wait-ForService "postgres-target" "docker exec postgres-target pg_isready -U postgres" "PostgreSQL"

if ($mysqlReady -and $postgresReady) {
    Write-Host "`nAttente du chargement complet du dump..." -ForegroundColor Cyan
    
    # Attendre que le dump soit completement charge
    $dumpReady = Wait-ForMySQLDump
    
    if ($dumpReady) {
        Write-Host "`nLancement de la migration pgloader..." -ForegroundColor Cyan
        Write-Host "   Commande: docker exec pgloader-migration pgloader /migration/migrate.load" -ForegroundColor Gray
        
        # Lancer la migration
        docker exec pgloader-migration pgloader /migration/migrate.load
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "`n[SUCCES] Migration terminee avec succes !" -ForegroundColor Green
        }
        else {
            Write-Host "`n[ERREUR] Erreur lors de la migration" -ForegroundColor Red
        }
    }
    else {
        Write-Host "`n[ERREUR] Impossible d'attendre le chargement du dump" -ForegroundColor Red
    }
}
else {
    Write-Host "`n[ERREUR] Impossible de demarrer les services requis" -ForegroundColor Red
}

Write-Host "`nServices disponibles :" -ForegroundColor Cyan
Write-Host "- MySQL (source): localhost:3307" -ForegroundColor White
Write-Host "- PostgreSQL (cible): localhost:5432" -ForegroundColor White
Write-Host "- pgAdmin: http://localhost:5050" -ForegroundColor White
Write-Host "  Login: admin@admin.com / admin123" -ForegroundColor Gray

Write-Host "`nPour relancer la migration manuellement :" -ForegroundColor Yellow
Write-Host "docker exec pgloader-migration pgloader /migration/migrate.load" -ForegroundColor White

Write-Host "`nPour executer le post-migration manuellement :" -ForegroundColor Yellow
Write-Host "docker exec postgres-target psql -U postgres -d awr -f /migration/post-migration.sql" -ForegroundColor White

Write-Host "`nPour tester la nouvelle structure :" -ForegroundColor Yellow
Write-Host "docker exec postgres-target psql -U postgres -d awr -c ""\dn""" -ForegroundColor White
Write-Host "docker exec postgres-target psql -U postgres -d awr -c ""SELECT schemaname, tablename FROM pg_tables WHERE schemaname IN ('business', 'app_core') ORDER BY schemaname, tablename;""" -ForegroundColor White

Write-Host "`nPour voir les logs :" -ForegroundColor Yellow
Write-Host "docker logs mysql-source" -ForegroundColor White
Write-Host "docker logs postgres-target" -ForegroundColor White
Write-Host "docker logs pgloader-migration" -ForegroundColor White

Write-Host "`nPour arreter :" -ForegroundColor Yellow
Write-Host "docker-compose down" -ForegroundColor White
