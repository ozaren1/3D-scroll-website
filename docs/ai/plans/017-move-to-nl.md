# 017 — Переезд на сервер в Нидерландах, сборка образов на Mac
Статус: done · Дата: 2026-12-10

## Цель и границы
Перенести сайт со старого VPS (`91.218.246.140`, РФ) на новый (`193.7.203.191`, Нидерланды: 1 ядро, 1 ГБ RAM, 39 ГБ). На 1 ГБ Next.js не собирается, поэтому образы собираются на Mac. Не входит: VPN на сервере, очистка старого сервера (после того как DNS разойдётся, с подтверждения владельца).

## Решения
- Ключ `~/.ssh/portfolio_nl` (ed25519, только для нового сервера). SSH: `PermitRootLogin prohibit-password`, `PasswordAuthentication no`; ufw 22/80/443; swap 2 ГБ, `swappiness=10`; Docker 29 из репозитория Docker, логи 10 МБ × 3.
- `compose.yaml`: вместо `build` — `image: portfolio-{web,api}:latest`, `pull_policy: never`; лимиты памяти web 450m, api 300m, caddy 150m.
- `deploy.sh`: собирает `git archive HEAD` через `buildx --platform linux/amd64`, отправляет только изменившиеся образы (`docker save | gzip | ssh docker load`), прежние остаются как `:prev` (откат — README), на сервер едет только папка `deploy`. `remote-update.sh`: `up --force-recreate`, прогрев, удаление старых тегов.
- Данные: снимок SQLite через `db.backup` в контейнере старого API, `data/`, `uploads/`, `.env` переданы потоком сервер → сервер (через Mac, без промежуточных файлов). Cron бэкапа БД в 04:00 UTC.

## Шаги
- [x] 1. [infra] Ключ, вход только по ключу, ufw, swap, Docker
- [x] 2. [infra] `compose.yaml`, `deploy.sh`, `remote-update.sh`, README
- [x] 3. [infra] Перенос данных, первая выкладка 993e58f, проверка по IP (все страницы, API, видео)
- [x] 4. [infra] DNS владелец переключил сам до проверки — сайт пару минут не открывался по HTTPS; `.env` с доменом, Caddy получил сертификаты Let's Encrypt для домена и `www`
- [x] 5. Старый сервер очищен 2026-12-10 по подтверждению владельца: контейнеры, образы, тома, Portainer, `/opt/portfolio`, cron бэкапа. Последняя копия `data/` и `uploads/` — на Mac, `~/portfolio-old-server-2026-12-10.tar.gz`. Docker и ключ `zotov_vps` оставлены (ключ — единственный вход по SSH).

## Проверено
`https://scramble-videoedit.ru` → 193.7.203.191: `/`, `/works`, `/about`, `/api/health` 200, `/no-such-page` 404, `www` → 301, http → 308, HSTS, сертификат до 10.03.2027, AAAA у домена нет; в браузере консоль без ошибок. Память: ~380 МБ из 957 МБ.
