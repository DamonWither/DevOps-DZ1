#!/bin/bash

set -e
cd "$(dirname "$0")"

docker rm -f babanov-04-web babanov-04-db 2>/dev/null || true

docker build --build-arg VERSION=2.0 \
    -t babanov-04/probe:2.0 .

docker volume create babanov-04-data

docker run -d \
    --name babanov-04-db \
    -p 8014:3306 \
    -e MARIADB_ROOT_PASSWORD=lab \
    -e MARIADB_DATABASE=lab \
    -v babanov-04-data:/var/lib/mysql \
    mariadb:11

docker run -d \
    --name babanov-04-web \
    -p 8012:5004 \
    -e APP_PORT=5004 \
    --add-host host.docker.internal:host-gateway \
    -e DATABASE_URL=mysql://root:lab@host.docker.internal:8014/lab \
    babanov-04/probe:2.0

SECONDS=0
until curl -sf -m 3 localhost:8012/notes > /dev/null; do
    if [ "$SECONDS" -ge 60 ]; then
        echo "Database connection timeout"
        exit 1
    fi
    sleep 2
done

curl -s localhost:8012/notes | python3 -m json.tool --no-ensure-ascii
