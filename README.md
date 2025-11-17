# Скрипт для выполнения команд и отправки результатов в Telegram

Этот bash скрипт позволяет выполнять команды и автоматически отправлять результаты их выполнения в Telegram бот.

## Установка

1. Сделайте скрипт исполняемым:
```bash
chmod +x run_and_send.sh
```

2. Создайте конфигурационный файл:
```bash
cp telegram_bot.conf.example telegram_bot.conf
```

3. Отредактируйте `telegram_bot.conf` и укажите:
   - `TELEGRAM_BOT_TOKEN` - токен вашего бота (получите у [@BotFather](https://t.me/BotFather))
   - `TELEGRAM_CHAT_ID` - ID чата, куда отправлять сообщения (можно узнать у [@userinfobot](https://t.me/userinfobot))

## Использование

### Базовое использование
```bash
./run_and_send.sh "команда"
```

### Несколько команд
```bash
./run_and_send.sh "ls -la" "df -h" "free -m"
```

### Примеры

```bash
# Проверка статуса Git
./run_and_send.sh "git status"

# Мониторинг системы
./run_and_send.sh "df -h" "free -m" "uptime"

# Проверка логов
./run_and_send.sh "tail -n 50 /var/log/syslog"

# Выполнение Laravel команд
./run_and_send.sh "php artisan migrate:status"
```

## Как получить токен бота

1. Откройте Telegram и найдите [@BotFather](https://t.me/BotFather)
2. Отправьте команду `/newbot`
3. Следуйте инструкциям для создания бота
4. Скопируйте полученный токен в файл `telegram_bot.conf`

## Как узнать Chat ID

1. Откройте Telegram и найдите [@userinfobot](https://t.me/userinfobot)
2. Отправьте команду `/start`
3. Бот вернет ваш Chat ID
4. Скопируйте ID в файл `telegram_bot.conf`

## Особенности

- Скрипт отправляет результаты выполнения команд в Telegram
- Показывает код возврата команды
- Обрезает длинный вывод до 4000 символов (лимит Telegram)
- При выполнении нескольких команд отправляет итоговую статистику
- Выводит результаты также в консоль для локального просмотра

## Требования

- `bash`
- `curl` (для отправки запросов в Telegram API)
- Доступ к интернету для отправки сообщений

