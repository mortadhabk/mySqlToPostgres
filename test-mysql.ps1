# Script de test pour vérifier la connexion et les données MySQL
Write-Host "Test de connexion à MySQL..." -ForegroundColor Cyan

# Test de connexion
Write-Host "`n1. Test de connexion..." -ForegroundColor Yellow
try {
    $pingResult = docker exec mysql-source mysqladmin ping -h localhost -u user -ppassword 2>&1
    if ($pingResult -match "alive") {
        Write-Host "   [OK] MySQL est accessible" -ForegroundColor Green
    } else {
        Write-Host "   [ERREUR] MySQL n'est pas accessible" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "   [ERREUR] Impossible de se connecter à MySQL: $_" -ForegroundColor Red
    exit 1
}

# Lister les bases de données
Write-Host "`n2. Bases de données disponibles:" -ForegroundColor Yellow
docker exec mysql-source mysql -u user -ppassword -e "SHOW DATABASES;"

# Lister les tables dans la base 'awr'
Write-Host "`n3. Tables dans la base 'awr':" -ForegroundColor Yellow
docker exec mysql-source mysql -u user -ppassword -D awr -e "SHOW TABLES;"

# Compter les lignes dans chaque table
Write-Host "`n4. Nombre de lignes par table:" -ForegroundColor Yellow
$tables = docker exec mysql-source mysql -u user -ppassword -D awr -e "SHOW TABLES;" -s -N
foreach ($table in $tables) {
    if ($table -and $table.Trim() -ne "") {
        $count = docker exec mysql-source mysql -u user -ppassword -D awr -e "SELECT COUNT(*) FROM $table;" -s -N
        Write-Host "   $table : $count lignes" -ForegroundColor White
    }
}

# Afficher quelques exemples de données
Write-Host "`n5. Exemples de données (5 premières lignes de quelques tables):" -ForegroundColor Yellow

# Budget (si existe)
Write-Host "`n   Table 'budget':" -ForegroundColor Cyan
docker exec mysql-source mysql -u user -ppassword -D awr -e "SELECT * FROM budget LIMIT 5;" 2>$null

# Product (si existe)
Write-Host "`n   Table 'product' (si existe):" -ForegroundColor Cyan
docker exec mysql-source mysql -u user -ppassword -D awr -e "SELECT * FROM product LIMIT 5;" 2>$null

# Customer (si existe)
Write-Host "`n   Table 'customer' (si existe):" -ForegroundColor Cyan
docker exec mysql-source mysql -u user -ppassword -D awr -e "SELECT * FROM customer LIMIT 5;" 2>$null

Write-Host "`n[OK] Tests MySQL terminés" -ForegroundColor Green
