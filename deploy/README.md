# Деплой на VPS

Сервер (с декабря 2026): Ubuntu 22.04, Нидерланды, `root@193.7.203.191`, 1 ядро, 1 ГБ RAM + 2 ГБ swap, диск 39 ГБ; домен `scramble-videoedit.ru`, вход по ключу `~/.ssh/portfolio_nl`. Docker Compose: `web` (Next standalone), `api` (Nest), `caddy` (вход 80/443). Образы собираются на Mac: сервер с 1 ГБ памяти Next.js не соберёт.

Старый сервер `91.218.246.140` (ключ `~/.ssh/zotov_vps`) работает до переключения DNS, потом его можно выключать. На нём сборка шла на самом сервере: новый `deploy.sh` к нему не подходит.

Всё на одном адресе: Caddy отдаёт `/media/*` прямо с диска, `/api/*` проксирует в API, остальное — в Next. Браузер ходит на свой же origin (`NEXT_PUBLIC_API_URL` пустой), поэтому CORS не нужен.

## Где что лежит на сервере
| Путь | Что |
|---|---|
| `/opt/portfolio/app/deploy` | `compose.yaml`, `Caddyfile`, скрипты (код живёт только в образах) |
| `/opt/portfolio/.env` | секреты и адрес сайта (права 600; в git не попадает) |
| `/opt/portfolio/data` | SQLite (`portfolio.db`), `backups/` — ежедневные копии БД |
| `/opt/portfolio/uploads` | медиа из админки (~60 ГБ) |

`.env`: `SITE_ADDRESS` (`:80` или `домен.ru, www.домен.ru`), `SITE_URL`, `CORS_ORIGINS`, `JWT_SECRET`, `JWT_EXPIRES_IN`, `MAX_VIDEO_MB`, `MIN_FREE_MB`, `ADMIN_EMAIL`, `ADMIN_PASSWORD_HASH` (в одинарных кавычках).

## Выкладка новой версии
С Mac, из корня репозитория, после коммита, при запущенном Docker Desktop:
```bash
deploy/deploy.sh
```
Скрипт собирает `HEAD` в образы `linux/amd64` (через эмуляцию, 5–10 минут), отправляет на сервер только изменившиеся (`docker save | gzip | ssh docker load`), обновляет папку `deploy` и перезапускает контейнеры. Данные (`data`, `uploads`, `.env`) не трогаются. Лимиты памяти: web 450 МБ, api 300 МБ, caddy 150 МБ.

Откат на предыдущую версию (на сервере):
```bash
cd /opt/portfolio/app/deploy && for n in web api; do docker tag portfolio-$n:prev portfolio-$n:latest; done && docker compose --env-file /opt/portfolio/.env up -d --force-recreate
```

## Админка: e-mail и пароль
На сервере (пароль вводится там и в чат/историю не попадает):
```bash
bash /opt/portfolio/app/deploy/set-admin.sh
```

## Домен и HTTPS
1. A-записи домена (и `www`) → `193.7.203.191`.
2. В `/opt/portfolio/.env`: `SITE_ADDRESS=домен.ru`, `REDIRECT_ADDRESS=www.домен.ru` (301 на основной адрес), `SITE_URL=https://домен.ru`, `CORS_ORIGINS=https://домен.ru`. AAAA-записи у домена быть не должно, если у сервера нет IPv6: иначе Let's Encrypt проверяет чужой адрес.
3. `cd /opt/portfolio/app/deploy && docker compose --env-file /opt/portfolio/.env up -d` — Caddy сам получит сертификаты Let's Encrypt.

## Обслуживание
- Логи: `docker compose --env-file /opt/portfolio/.env logs -f api` (из `/opt/portfolio/app/deploy`).
- Бэкап БД: `deploy/backup-db.sh` по cron в 04:00, хранится 14 дней. Это копии на том же диске; для защиты от потери сервера нужен внешний бэкап `data/` и `uploads/` (снапшоты у хостера или restic в другое хранилище).
- Файрвол (ufw): открыты 22, 80, 443. Docker публикует порты в обход ufw, поэтому порты служебных контейнеров привязывать к `127.0.0.1`.
- SSH: только по ключу (`/etc/ssh/sshd_config.d/00-custom-root.conf`: `PermitRootLogin prohibit-password`, `PasswordAuthentication no`), пароль root работает лишь в веб-консоли хостера.
- Логи Docker ограничены (`/etc/docker/daemon.json`: 10 МБ × 3 файла на контейнер). Caddy журнал посещений не ведёт.
- Portainer на новом сервере не ставился.
