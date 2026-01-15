# Migration MySQL vers PostgreSQL

Projet simple pour migrer une base de données MySQL vers PostgreSQL avec pgloader.

## 🚀 Démarrage rapide

1. **Démarrer les services :**
   ```powershell
   .\start.ps1
   ```
   Ou manuellement :
   ```powershell
   docker-compose up -d
   ```

2. **Lancer la migration (automatique dans start.ps1) :**
   ```powershell
   docker exec pgloader-migration pgloader /migration/migrate.load
   ```

## 📋 Services

- **MySQL (source)** : `localhost:3307`
  - Base de données : `awr`
  - Utilisateur : `user` / `password`
  - Root : `root` / `rootpassword`

- **PostgreSQL (cible)** : `localhost:5432`
  - Base de données : `awr`
  - Utilisateur : `postgres` / `postgres`

- **pgAdmin** : http://localhost:5050
  - Login : `admin@admin.com` / `admin123`

## 🔧 Commandes utiles

```powershell

# Voir les logs
docker logs mysql-source
docker logs postgres-target
docker logs pgloader-migration

# Accéder aux bases de données
docker exec -it mysql-source mysql -u user -ppassword awr
docker exec -it postgres-target psql -U postgres -d awr

# Arrêter les services
docker-compose down

# Tout nettoyer (données comprises)
docker-compose down -v
```

## 📁 Structure

- `docker-compose.yml` : Configuration des services
- `migration/migrate.load` : Configuration pgloader
- `Dump20250602.sql` : Dump MySQL à importer
- `pgAdmin/servers.json` : Configuration pgAdmin
