# Fortune Pies

Учебный API на Rust, Axum и PostgreSQL для лабораторных №6–9. Запрос `GET /pie`
возвращает случайное предсказание в JSON с полями `id`, `prediction` и `created_at`.

## Запуск

Нужен devenv версии 2.4 или новее. В подготовленной виртуальной машине учебное хранилище
паролей уже настраивается локально. В свежей копии создай или выбери учебный ключ GPG,
затем выполни из каталога проекта:

```bash
devenv shell
pass init GPG_KEY_ID
secretspec set PGPASSWORD --profile development
secretspec set PGPASSWORD --profile staging
secretspec check --profile development
secretspec check --profile staging
exit
```

Профиль `staging` используется для упражнения с отдельным паролем. API подключается к
локальной базе с паролем профиля `development`. Локальная копия хранит значения в
зашифрованном `pass`. Файл `secretspec.toml` описывает профили и имена переменных.

```bash
devenv up -d
devenv processes wait --timeout 180
devenv shell -- bash -c 'curl -fsS "$API_URL/pie"'
devenv processes down
```

На Linux прокси на порту 80 может запросить `sudo`. Чтобы запускать его на порту 8180,
задай `DEVENV_PROXY_LISTEN=127.0.0.1:8180` перед `devenv up` и открой адрес из `API_URL`
с `:8180` перед `/pie`. У каждой копии проекта свой каталог базы, свои порты и своё имя
`.localhost`.

## Разработка

```bash
devenv shell -- direnv allow
devenv shell -- prek install
devenv shell -- fmt
SQLX_OFFLINE=true devenv shell -- chk
SQLX_OFFLINE=true devenv shell -- cargo test --locked
```

Для автоматического входа в окружение нужен hook direnv в пользовательском shell. После
изменения SQL-запросов запусти PostgreSQL и обнови метаданные:

```bash
devenv shell -- secretspec run --profile development -- cargo sqlx prepare -- --all-targets
```

## Резервная копия

Внутри `devenv shell`, при запущенном PostgreSQL:

```bash
PGUSER=pies GPG_RECIPIENT=GPG_KEY_ID secretspec run --profile development -- \
  scripts/db-backup.sh backups/fortune-pies.sql.zst.gpg

createdb --host "$PGSOCKET" prediction_pies_restore
set -o pipefail
gpg --decrypt backups/fortune-pies.sql.zst.gpg \
  | zstd --decompress \
  | psql -X --host "$PGSOCKET" --set ON_ERROR_STOP=on --dbname prediction_pies_restore
```

Для демонстрации расширения установи `scripts/pass-fzf.bash` как `fzf.bash` в
`.extensions` учебного хранилища `pass`. Затем выполни
`PASSWORD_STORE_ENABLE_EXTENSIONS=true pass fzf` в графической сессии. Выбранное
значение попадёт в буфер обмена.
