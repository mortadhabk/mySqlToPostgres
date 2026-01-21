# MySQL → PostgreSQL Migration

🚀 **Automated Docker-based migration** using pgloader. One-click setup with health checks and monitoring.

## Quick Start

```powershell
# 1. Add your dump file to sql-dump/dump.sql
# 2. Configure docker-compose.yml and migration/migrate.load  
# 3. Run migration
.\start.ps1
```

## Architecture
```
MySQL:3307 → pgloader → PostgreSQL:5433 + pgAdmin:5050
```

## Configuration

**`docker-compose.yml`** - Database credentials and dump file path  
**`migration/migrate.load`** - Connection strings and casting rules

| Service | Port | Credentials |
|---------|------|-------------|
| MySQL | 3307 | `user` / `password` |
| PostgreSQL | 5433 | `postgres` / `postgres` |
| pgAdmin | 5050 | `admin@admin.com` / `admin123` |

## Manual Commands

```powershell
# Run migration
docker exec pgloader-migration pgloader /migration/migrate.load

# Access databases
docker exec -it mysql-source mysql -u user -ppassword your_db
docker exec -it postgres-target psql -U postgres -d your_db

# View logs
docker logs pgloader-migration

# Stop
docker-compose down
```

## Data Type Casting

Customize in `migrate.load`:
```sql
CAST type datetime to timestamptz drop default using zero-dates-to-null,
     type tinyint to boolean using tinyint-to-boolean
```

## Performance Tuning

```sql
WITH workers = 8, concurrency = 1, rows per range = 50000
SET PostgreSQL PARAMETERS maintenance_work_mem to '256MB'
```