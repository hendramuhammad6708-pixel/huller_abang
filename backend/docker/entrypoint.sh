#!/bin/sh
# Dijalankan setiap container start. Variabel opsional:
#   PORT            port yang didengarkan Apache (diisi otomatis oleh Render/Koyeb)
#   RUN_MIGRATIONS  "true" (default) menjalankan migrate --force
#   RUN_SEED        "true" menjalankan db:seed (cukup sekali, saat pertama deploy;
#                   OwnerSeeder menimpa password owner dengan OWNER_PASSWORD)
set -e

PORT="${PORT:-8080}"
sed -ri "s/Listen [0-9]+/Listen ${PORT}/" /etc/apache2/ports.conf
sed -ri "s/<VirtualHost \*:[0-9]+>/<VirtualHost *:${PORT}>/" /etc/apache2/sites-available/000-default.conf

if [ -z "${APP_KEY}" ]; then
    echo "APP_KEY belum diisi. Buat dengan: php artisan key:generate --show" >&2
    exit 1
fi

if [ "${APP_ENV}" = "production" ]; then
    php artisan config:cache
fi

if [ "${RUN_MIGRATIONS:-true}" = "true" ]; then
    php artisan migrate --force
fi

if [ "${RUN_SEED:-false}" = "true" ]; then
    php artisan db:seed --force
fi

exec apache2-foreground
