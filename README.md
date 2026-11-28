# ДЗ-1.

Кратко: разовый ETL-пайплайн — извлечение данных из источника и загрузка в целевую БД.

## 1. Описание источника

|                   |                                                                                                                                                                                    |
| :---------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Название**      | [openweathermap.org](http://openweathermap.org)                                                                                                                                    |
| **Тип**           | REST API                                                                                                                                                                           |
| **Что за данные** | Текущая погода в выбранных городах: температура, влажность, ветер, облачность и текстовое описание.                                                                                |
| **Объём**         | Конкретно в нашем ноутбуке мы будем получать только текущее значение для 30 городов. Однако сам сайт содержит и исторические данные по любой точке планеты за последние 45 лет.    |
| **Ссылка**        | [https://openweathermap.org/api/current?collection=current_forecast#one](https://openweathermap.org/api/current?collection=current_forecast#one) |

Почему выбран:

- Выполнить условие по REST API
- Хороший учебный пример, часто используется в обучающих материалах по ML/DL
- Достаточные бесплатные лимиты
- Стабильный API для получения данных

## 2. Схема данных источника

Данные забираются в два шага: сначала координаты города, затем текущая погода по этим координатам.

Список городов, с которым будем работать: Tokyo, Paris, New York, Istanbul, Sydney, Barcelona, Cairo, Seoul, Buenos Aires, Amsterdam, Dubai, Rome, Toronto, Bangkok, London, Mexico City, Lisbon, Singapore, Berlin, Cape Town, Rio de Janeiro, Prague, Mumbai, Los Angeles, Vienna, Hong Kong, Copenhagen, Shanghai, Nairobi, Athens

### Шаг 1. Координаты города

По названию города запрашиваем широту и долготу.

```http
http://api.openweathermap.org/geo/1.0/direct?q=London&limit=5&appid={API key}
```

Пример ответа

```json
{
  "zip": "90210",
  "name": "Beverly Hills",
  "lat": 34.0901,
  "lon": -118.4065,
  "country": "US"
}
```

### Шаг 2. Текущая погода

По координатам запрашиваем температуру и остальные поля, которые пойдут в загрузку.

```http
https://api.openweathermap.org/data/2.5/weather?lat=51.5073&lon=-0.1276&units=metric&lang=en&appid={API key}
```

Пример ответа

```json
{
  "coord": { "lon": -0.1276, "lat": 51.5073 },
  "weather": [
    {
      "id": 800,
      "main": "Clear",
      "description": "clear sky",
      "icon": "01d"
    }
  ],
  "main": {
    "temp": 15.2,
    "feels_like": 14.6,
    "pressure": 1018,
    "humidity": 72
  },
  "wind": { "speed": 3.6, "deg": 250 },
  "clouds": { "all": 0 },
  "dt": 1777449371,
  "name": "London",
  "cod": 200
}
```

В загрузку попадают `main.temp`, `main.feels_like`, `main.pressure`, `main.humidity`, `clouds.all`, `wind.speed`, `weather[0].description` и `dt`.

Схема запроса и ответа: [https://openweathermap.org/api/current?collection=current_forecast#one](https://openweathermap.org/api/current?collection=current_forecast#one). 

## 3. Схема целевой таблицы

Целевая БД: PostgreSQL. Таблица: `weather.current_weather`. Одна строка — текущая погода в одном городе на момент `dt`.

| Поле | Тип | NULL | Описание |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT GENERATED ALWAYS AS IDENTITY` | нет | Суррогатный первичный ключ |
| `city` | `TEXT` | нет | Название города из списка запроса |
| `lat` | `DOUBLE PRECISION` | нет | Широта, градусы |
| `lon` | `DOUBLE PRECISION` | нет | Долгота, градусы |
| `dt` | `TIMESTAMPTZ` | нет | Время наблюдения. В источнике Unix time (UTC), при загрузке приводится к `timestamptz` |
| `temp` | `DOUBLE PRECISION` | нет | Температура, °C (`units=metric`) |
| `feels_like` | `DOUBLE PRECISION` | да | Ощущаемая температура, °C |
| `pressure` | `INTEGER` | да | Атмосферное давление, гПа |
| `humidity` | `SMALLINT` | да | Влажность, % |
| `clouds` | `SMALLINT` | да | Облачность, % |
| `wind_speed` | `DOUBLE PRECISION` | да | Скорость ветра, м/с |
| `weather_description` | `TEXT` | да | Текстовое описание из `weather[0].description`, например `sky is clear` |

Уникальность наблюдения: `UNIQUE (city, dt)`. Перед загрузкой ноутбук очищает таблицу (`TRUNCATE`), затем вставляет строки заново, поэтому повторный запуск не оставляет старые данные, а обновляет их.

## 4. Архитектура пайплайна

```mermaid
flowchart LR
    source["openweathermap"] --> notebook["notebooks/etl.ipynb"]
    notebook --> db["PostgreSQL"]
```

## 5. Как запустить

Docker и Compose:

```bash
sudo apt-get update
sudo apt-get install -y docker.io docker-compose-v2
sudo usermod -aG docker "$USER"
```

После `usermod` зайдите в систему заново, чтобы группа `docker` применилась.

Из корня репозитория:

```bash
cp .env.example .env
sudo docker compose up -d
```

В `.env` укажите пароль Postgres и ключ OpenWeatherMap:

```text
POSTGRES_USER=de_hw1
POSTGRES_PASSWORD=пароль_из_docker
POSTGRES_DB=de_hw1
POSTGRES_HOST=127.0.0.1
POSTGRES_PORT=5432
OPENWEATHER_API_KEY=ваш_ключ
```

Бесплатный ключ берётся в кабинете [API keys](https://home.openweathermap.org/api_keys). Новый ключ может заработать не сразу: обычно хватает нескольких минут, иногда до двух часов. Бесплатный план открывает геокодинг и Current Weather (`/data/2.5/weather`), около 60 запросов в минуту.

Проверка, что таблица создана. Пароль — `POSTGRES_PASSWORD` из `.env`:

```bash
psql -h 127.0.0.1 -p 5432 -U de_hw1 -d de_hw1
```

```text
de_hw1=# \dt weather.*
             List of relations
 Schema  |      Name       | Type  | Owner
---------+-----------------+-------+--------
 weather | current_weather | table | de_hw1
(1 row)

de_hw1=# \d weather.current_weather
                               Table "weather.current_weather"
       Column        |           Type           | Collation | Nullable |           Default
---------------------+--------------------------+-----------+----------+------------------------------
 id                  | bigint                   |           | not null | generated always as identity
 city                | text                     |           | not null |
 lat                 | double precision         |           | not null |
 lon                 | double precision         |           | not null |
 dt                  | timestamp with time zone |           | not null |
 temp                | double precision         |           | not null |
 feels_like          | double precision         |           |          |
 pressure            | integer                  |           |          |
 humidity            | smallint                 |           |          |
 clouds              | smallint                 |           |          |
 wind_speed          | double precision         |           |          |
 weather_description | text                     |           |          |
Indexes:
    "current_weather_pkey" PRIMARY KEY, btree (id)
    "current_weather_city_dt_key" UNIQUE CONSTRAINT, btree (city, dt)
```

Окружение и ноутбук:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
jupyter notebook notebooks/etl.ipynb
```

Если `python3 -m venv` недоступен: `sudo apt-get install -y python3-venv python3-pip`.

Ноутбук запускайте сверху вниз. Повторный прогон очищает `weather.current_weather` и заливает строки заново.

## 6. Результат

После прогона всего ноутбука сделали запрос к базе и получили ряды для всех 30 городов.

И вывели 5 первых.

Скриншот:

[report.png](report.png)

## 7. Что можно улучшить

- _Автоматизировать выгрузки для обновления данных раз в 3 часа_
- _Собрать какой-нибудь аналитический дашборд_
