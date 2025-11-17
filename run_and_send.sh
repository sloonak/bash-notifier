#!/bin/bash

# Скрипт для выполнения команд и отправки результатов в Telegram бот
# Использование: ./run_and_send.sh "команда1" "команда2" ...

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Загрузка конфигурации
CONFIG_FILE="telegram_bot.conf"

if [ ! -f "$CONFIG_FILE" ]; then
    echo -e "${RED}Ошибка: Файл конфигурации $CONFIG_FILE не найден!${NC}"
    echo "Создайте файл $CONFIG_FILE со следующим содержимым:"
    echo "TELEGRAM_BOT_TOKEN=your_bot_token_here"
    echo "TELEGRAM_CHAT_ID=your_chat_id_here"
    exit 1
fi

# Загружаем конфигурацию
source "$CONFIG_FILE"

# Проверка наличия обязательных переменных
if [ -z "$TELEGRAM_BOT_TOKEN" ] || [ -z "$TELEGRAM_CHAT_ID" ]; then
    echo -e "${RED}Ошибка: TELEGRAM_BOT_TOKEN или TELEGRAM_CHAT_ID не установлены в $CONFIG_FILE${NC}"
    exit 1
fi

# Функция для отправки сообщения в Telegram
send_to_telegram() {
    local message="$1"
    local url="https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage"
    
    # Используем jq для правильного экранирования JSON, если доступен
    if command -v jq >/dev/null 2>&1; then
        # Используем jq для безопасного создания JSON
        json_data=$(jq -n \
            --arg chat_id "$TELEGRAM_CHAT_ID" \
            --arg text "$message" \
            '{chat_id: $chat_id, text: $text, parse_mode: "HTML"}')
        
        response=$(curl -s -w "\n%{http_code}" -X POST "$url" \
            -H "Content-Type: application/json" \
            -d "$json_data")
    else
        # Альтернативный метод: используем form-data вместо JSON (более надежно)
        # Создаем временный файл для сообщения
        local temp_file=$(mktemp)
        printf '%s' "$message" > "$temp_file"
        
        # Отправляем через form-data
        response=$(curl -s -w "\n%{http_code}" -X POST "$url" \
            -F "chat_id=${TELEGRAM_CHAT_ID}" \
            -F "text=<$temp_file" \
            -F "parse_mode=HTML")
        
        # Удаляем временный файл
        rm -f "$temp_file"
    fi
    
    # Извлекаем HTTP код и тело ответа
    http_code=$(echo "$response" | tail -n1)
    response_body=$(echo "$response" | sed '$d')
    
    # Проверяем ответ
    if [ "$http_code" = "200" ] && echo "$response_body" | grep -q '"ok":true'; then
        echo -e "${GREEN}✓ Сообщение отправлено в Telegram${NC}"
        return 0
    else
        echo -e "${RED}✗ Ошибка отправки в Telegram (HTTP $http_code): $response_body${NC}"
        return 1
    fi
}

# Функция для выполнения команды и отправки результата
execute_and_send() {
    local command="$1"
    local command_name="${2:-$command}"
    
    echo -e "${YELLOW}Выполняю команду: $command_name${NC}"
    
    # Выполняем команду и захватываем вывод и код возврата
    output=$(eval "$command" 2>&1)
    exit_code=$?
    
    # Формируем сообщение для Telegram
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local status_emoji="✅"
    local status_text="УСПЕШНО"
    
    if [ $exit_code -ne 0 ]; then
        status_emoji="❌"
        status_text="ОШИБКА (код: $exit_code)"
    fi
    
    # Обрезаем вывод до 4000 символов, если он слишком длинный
    local output_preview="$output"
    if [ ${#output} -gt 4000 ]; then
        output_preview=$(printf '%s' "$output" | head -c 4000)
        output_preview="${output_preview}
<i>(Вывод обрезан, первые 4000 символов из ${#output})</i>"
    fi
    
    # Экранируем HTML-специальные символы в выводе (но не в тегах)
    output_preview=$(printf '%s' "$output_preview" | sed 's/&/\&amp;/g' | sed 's/</\&lt;/g' | sed 's/>/\&gt;/g')
    
    local message="<b>$status_emoji Команда выполнена: $command_name</b>
<b>Время:</b> $timestamp
<b>Статус:</b> $status_text
<b>Код возврата:</b> $exit_code

<b>Вывод:</b>
<pre>$output_preview</pre>"
    
    # Отправляем в Telegram
    send_to_telegram "$message"
    
    # Выводим результат в консоль
    echo -e "${GREEN}Код возврата: $exit_code${NC}"
    echo "Вывод:"
    echo "$output"
    echo ""
    
    return $exit_code
}

# Проверка наличия аргументов
if [ $# -eq 0 ]; then
    echo -e "${YELLOW}Использование: $0 \"команда1\" \"команда2\" ...${NC}"
    echo ""
    echo "Примеры:"
    echo "  $0 \"ls -la\""
    echo "  $0 \"df -h\" \"free -m\""
    echo "  $0 \"git status\" \"git log --oneline -5\""
    exit 1
fi

# Выполняем все переданные команды
success_count=0
fail_count=0

for cmd in "$@"; do
    if execute_and_send "$cmd" "$cmd"; then
        ((success_count++))
    else
        ((fail_count++))
    fi
    echo "---"
done

# Отправляем итоговую статистику
if [ $# -gt 1 ]; then
    total=$#
    summary="<b>📊 Итоговая статистика</b>
<b>Всего команд:</b> $total
<b>Успешно:</b> $success_count ✅
<b>С ошибками:</b> $fail_count ❌"
    
    send_to_telegram "$summary"
fi

exit $fail_count

