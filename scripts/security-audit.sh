#!/usr/bin/env bash
# scripts/security-audit.sh
#
# Проверяет проект перед публикацией на GitHub:
# - нет email-адресов и личных данных
# - нет секретов в виде формальных паттернов (API-ключи, токены, приватные ключи)
# - нет запрещённых файлов (.env, .env.local, .claude/settings.local.json)
#
# Запуск:
#   bash scripts/security-audit.sh
#
# Код выхода: 0 - чисто, 1 - найдены проблемы.

set -u

FAIL=0
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

red()   { printf "\033[31m%s\033[0m\n" "$*"; }
green() { printf "\033[32m%s\033[0m\n" "$*"; }
hdr()   { printf "\n\033[1m=== %s ===\033[0m\n" "$*"; }

check() {
  local label="$1"
  shift
  local result
  result=$(grep -rnE "$@" . --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=scripts --exclude-dir=hooks 2>/dev/null)
  if [ -n "$result" ]; then
    red "FAIL: $label"
    echo "$result"
    FAIL=1
  else
    green "OK: $label"
  fi
}

hdr "1. Email-адреса"
check "email (gmail/yandex/mail/list/inbox)" \
  "[a-z0-9._+-]+@(gmail|yandex|mail|list|inbox)\.(com|ru)"

hdr "2. Формальные секреты"
check "API-ключи, токены в парах key=value" \
  -i "(api[_-]?key|secret|password|token|bearer)\s*[:=]\s*[\"'][^\"']{10,}"
check "Stripe / OpenAI / приватные ключи" \
  "sk-[a-zA-Z0-9]{20,}|sk_live_|sk_test_|ghp_[A-Za-z0-9]{20,}|BEGIN.*PRIVATE KEY"

hdr "3. Запрещённые файлы"
if [ -f .env ];                        then red "FAIL: .env present"; FAIL=1;                 else green "OK: no .env"; fi
if [ -f .env.local ];                  then red "FAIL: .env.local present"; FAIL=1;           else green "OK: no .env.local"; fi
if [ -f .claude/settings.local.json ]; then red "FAIL: .claude/settings.local.json"; FAIL=1; else green "OK: no settings.local.json"; fi

hdr "РЕЗУЛЬТАТ"
if [ $FAIL -eq 0 ]; then
  green "Все проверки пройдены - проект можно публиковать."
  exit 0
else
  red "Найдены проблемы - смотри выше. НЕ публикуй до исправления."
  exit 1
fi
