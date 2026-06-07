#!/bin/bash

# ============================================================
# Скрипт: Генератор случайных паролей
# Описание: Генерирует пароль заданной длины из букв (верхний/нижний регистр),
#           цифр и специальных символов.
# Версия: 1.1 (исправленная)
# ============================================================

# Функция отображения справки
show_help() {
    cat << EOF
Использование: $0 [ОПЦИИ] [ДЛИНА]

Генератор случайного пароля.

Аргументы:
  ДЛИНА               Длина пароля (по умолчанию 12)

Опции:
  -h, --help          Показать эту справку
  -l, --length N      Задать длину пароля (переопределяет позиционный аргумент)

Примеры:
  $0                   # Сгенерировать пароль длиной 12 символов
  $0 16                # Сгенерировать пароль длиной 16 символов
  $0 -l 20             # Тоже самое, используя опцию

Требования: /dev/urandom, tr, grep (стандартные утилиты Linux)
EOF
}

# Функция генерации пароля
# Аргумент: длина пароля
# Вывод: строка-пароль
generate_password() {
    local length=$1
    
    # Набор символов: A-Z a-z 0-9 и спецсимволы
    local charset='A-Za-z0-9!@#$%^&*()-_=+[]{}?/,'
    
    # Генерация пароля через /dev/urandom
    local password
    password=$(tr -dc "$charset" < /dev/urandom 2>/dev/null | head -c "$length")
    
    # Проверка: если пароль пустой или короче запрошенной длины
    if [[ ${#password} -lt $length ]]; then
        # Fallback: используем встроенный $RANDOM
        echo "Предупреждение: /dev/urandom недоступен, используется fallback-метод" >&2
        password=$(generate_password_fallback "$length")
    fi
    
    echo "$password"
}

# Fallback-генератор с использованием $RANDOM
generate_password_fallback() {
    local length=$1
    local charset_array=(
        {A..Z} {a..z} {0..9} 
        '!' '@' '#' '$' '%' '^' '&' '*' '(' ')' '-' '_' '='
        '+' '[' ']' '{' '}' '?' '/' ','
    )
    local charset_size=${#charset_array[@]}
    local password=""
    
    for ((i=0; i<length; i++)); do
        random_index=$((RANDOM % charset_size))
        password="${password}${charset_array[$random_index]}"
    done
    
    echo "$password"
}

# Функция проверки качества пароля (ИСПРАВЛЕННАЯ)
check_password_strength() {
    local password=$1
    local score=0
    
    # Проверка длины
    if [[ ${#password} -ge 12 ]]; then
        ((score++))
    fi
    
    # Проверка наличия цифр
    if [[ "$password" =~ [0-9] ]]; then
        ((score++))
    fi
    
    # Проверка наличия символов в верхнем регистре
    if [[ "$password" =~ [A-Z] ]]; then
        ((score++))
    fi
    
    # Проверка наличия символов в нижнем регистре
    if [[ "$password" =~ [a-z] ]]; then
        ((score++))
    fi
    
    # Проверка наличия спецсимволов (ИСПРАВЛЕНО)
    # Используем POSIX класс [:punct:] который включает все знаки пунктуации
    if [[ "$password" =~ [[:punct:]] ]]; then
        ((score++))
    fi
    
    # Оценка
    case $score in
        0|1) echo "Очень слабый" ;;
        2|3) echo "Слабый" ;;
        4)   echo "Средний" ;;
        5)   echo "Сильный" ;;
        *)   echo "Неизвестно" ;;
    esac
}

# ==================== ОСНОВНАЯ ПРОГРАММА ====================

# Параметры по умолчанию
DEFAULT_LENGTH=12
PASSWORD_LENGTH=$DEFAULT_LENGTH

# Обработка аргументов командной строки
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -l|--length)
            if [[ -z "$2" ]] || [[ "$2" =~ ^- ]]; then
                echo "Ошибка: опция -l/--length требует аргумент" >&2
                exit 1
            fi
            PASSWORD_LENGTH="$2"
            shift 2
            ;;
        -*)
            echo "Ошибка: неизвестная опция $1" >&2
            show_help
            exit 1
            ;;
        *)
            # Позиционный аргумент - длина пароля
            if [[ $PASSWORD_LENGTH -eq $DEFAULT_LENGTH ]]; then
                PASSWORD_LENGTH="$1"
            else
                echo "Ошибка: слишком много аргументов" >&2
                show_help
                exit 1
            fi
            shift
            ;;
    esac
done

# Проверка: длина должна быть положительным целым числом
if ! [[ "$PASSWORD_LENGTH" =~ ^[1-9][0-9]*$ ]]; then
    echo "Ошибка: длина пароля должна быть положительным целым числом (получено: '$PASSWORD_LENGTH')" >&2
    exit 1
fi

# Ограничение максимальной длины
MAX_LENGTH=256
if [[ $PASSWORD_LENGTH -gt $MAX_LENGTH ]]; then
    echo "Ошибка: максимальная длина пароля - $MAX_LENGTH символов" >&2
    exit 1
fi

# Генерация пароля
echo "Генерация пароля (длина: $PASSWORD_LENGTH)..." >&2
PASSWORD=$(generate_password "$PASSWORD_LENGTH")

# Проверка успешности генерации
if [[ -z "$PASSWORD" ]]; then
    echo "Ошибка: не удалось сгенерировать пароль" >&2
    exit 1
fi

# Вывод результата
echo "================================="
echo "Сгенерированный пароль:"
echo "$PASSWORD"
echo "================================="
echo "Длина: ${#PASSWORD} символов"
echo "Качество: $(check_password_strength "$PASSWORD")"
echo "================================="

exit 0
