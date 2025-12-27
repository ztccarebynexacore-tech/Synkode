#!/bin/bash
set -e

echo "🚀 Updating Synkode-POS..."

# Step 0: Backup database
echo "📦 Creating database backup..."
docker compose exec app ./db-backup.sh || true

# Step 1: Stop containers
echo "🛑 Stopping containers..."
docker compose down

# Step 2: Pull latest code
echo "⬇️ Pulling latest code from GitHub..."
sudo chown -R $(whoami):$(whoami) storage bootstrap/cache || true
git reset --hard
git pull origin docker   # change to main if Docker moves there later

# Step 3: Rebuild app container
echo "🔨 Rebuilding app container..."
docker compose build app

# Step 4: Start containers
echo "🐳 Starting containers..."
docker compose up -d

# Step 5: Fix permissions (prevent .env and storage errors)
echo "🔐 Fixing file and folder permissions..."
docker compose exec app sh -c "
    chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache /var/www/html/.env || true
    chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache || true
    chmod 664 /var/www/html/.env || true
"

# Step 6: Run safe migrations
echo "📂 Running database migrations (safe mode)..."
docker compose exec app php artisan migrate --force || true

# Step 7: Run all safe seeders (without data loss)
echo "🌱 Running safe seeders..."
docker compose exec app php artisan db:seed --force || true

# Step 8: (Optional) run VersionSeeder if new version exists
echo "🔢 Updating version info..."
docker compose exec app php artisan db:seed --class=VersionSeeder --force || true

# Step 9: Clear caches
echo "🧹 Clearing Laravel caches..."
docker compose exec app php artisan optimize:clear
docker compose exec app php artisan config:cache
docker compose exec app php artisan route:cache
docker compose exec app php artisan view:clear

# Step 10: Final permission check (extra safety)
echo "✅ Final permission check..."
docker compose exec app sh -c "
    chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache /var/www/html/.env || true
"

echo "✅ Update complete! POS is ready at http://localhost/login"
