#!/usr/bin/env bash
set -u

PASS=0
FAIL=0

check() {
    local description="$1"
    shift

    if "$@" >/dev/null 2>&1; then
        echo "[ OK ] $description"
        ((PASS+=1))
    else
        echo "[FAIL] $description"
        ((FAIL+=1))
    fi
}

echo "=== Аудит конфигурации веб-сервера ==="
echo "[4] Веб-сервер"

check "Служба nginx активна" systemctl is-active --quiet nginx
check "Конфигурация nginx корректна" sudo nginx -t
check "Сертификат действителен ещё минимум 30 дней" openssl x509 -in /etc/ssl/certs/devops.crt -noout -checkend 2592000
check "Права каталога сайта безопасны, закрытый ключ имеет права 600" bash -c '! find /var/www/devops-site -perm -o+w -print -quit | grep -q . && [ "$(sudo stat -c "%a" /etc/ssl/private/devops.key)" = "600" ]'

echo
echo "Успешно: $PASS"
echo "Ошибок: $FAIL"

if [ "$FAIL" -eq 0 ]; then
    exit 0
else
    exit 1
fi
