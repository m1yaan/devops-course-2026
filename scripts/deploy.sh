
#!/usr/bin/env bash
# Доставка статического ресурса на devops-vm
# Использование: scripts/deploy.sh [--dry-run]
set -euo pipefail

REMOTE="devops"
REMOTE_DIR="/var/www/devops-site"
SITE_URL="https://devops.local"
CA_CERT="${HOME}/devops.crt"
REPO_ROOT="$(git rev-parse --show-toplevel)"
LOCAL_DIR="${REPO_ROOT}/site/"

# Разбор аргументов
DRY_RUN=false
if [[ $# -gt 1 ]]; then
    echo "Использование: $0 [--dry-run]" >&2
    exit 1
fi

if [[ $# -eq 1 ]]; then
    if [[ "$1" == "--dry-run" ]]; then
        DRY_RUN=true
    else
        echo "Неизвестный аргумент: $1" >&2
        exit 1
    fi
fi

# Проверка наличия главной страницы
if [[ ! -f "${LOCAL_DIR}index.html" ]]; then
    echo "Ошибка: ${LOCAL_DIR}index.html не найден" >&2
    exit 1
fi

# Проверка чистоты Git
if [[ -n "$(git -C "$REPO_ROOT" status --porcelain)" ]]; then
    echo "Ошибка: обнаружены незакоммиченные изменения" >&2
    exit 1
fi

# Проверка сертификата для HTTPS
if [[ ! -f "$CA_CERT" ]]; then
    echo "Ошибка: сертификат не найден: $CA_CERT" >&2
    exit 1
fi

# Синхронизация. Один SSH-сеанс для rsync.
RSYNC_SSH="ssh -o BatchMode=yes -o ConnectTimeout=5"

if [[ "$DRY_RUN" == true ]]; then
    echo "План доставки (dry-run):"
    rsync -avz --delete --chmod=D755,F644 \
        --dry-run -e "$RSYNC_SSH" \
        "$LOCAL_DIR" "${REMOTE}:${REMOTE_DIR}/"
    exit 0
fi

rsync -avz --delete --chmod=D755,F644 \
    -e "$RSYNC_SSH" \
    "$LOCAL_DIR" "${REMOTE}:${REMOTE_DIR}/"

# Проверка доступности HTTPS с проверкой сертификата
if ! curl --fail --silent --show-error \
    --cacert "$CA_CERT" "$SITE_URL" > /dev/null; then
    echo "Ошибка: сайт недоступен после доставки" >&2
    exit 1
fi

# Короткий хеш доставленного коммита
COMMIT="$(git -C "$REPO_ROOT" rev-parse --short HEAD)"
echo "Доставка успешно выполнена. Коммит: $COMMIT"
