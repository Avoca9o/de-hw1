# ДЗ-1.

Кратко: разовый ETL-пайплайн — извлечение данных из источника и загрузка в целевую БД.

## 1. Описание источника

|                   |                                                                                                                                                                                                      |
| :---------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Название**      | [openweathermap.org](http://openweathermap.org)                                                                                                                                                      |
| **Тип**           | REST API                                                                                                                                                                                             |
| **Что за данные** | _API для получения информации о текущей или исторической погоде в любых точках мира_                                                                                                                 |
| **Объём**         | _Конкретно в нашем случае будем работать с 30 популярными городами, в теории утверждается, API предоставляет доступ к историческим и текущим данным о погоде в любой точке мира за последние 45 лет_ |
| **Почему выбран** | - Выполнить условие по REST API - Хороший учебный пример, часто используется в обучающих материалах по ML/DL - Достаточные бесплатные лимиты - Стабильный API для получения данных                   |
| **Ссылка**        | [https://openweathermap.org/api/one-call-4?collection=one_call_api](https://openweathermap.org/api/one-call-4?collection=one_call_api)                                                               |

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
https://api.openweathermap.org/data/4.0/onecall/current?lat=52.2297&lon=21.0122&units=metric&lang=en&appid={API key}
```

Пример ответа

```json
{
  "lat": 51.5,
  "lon": -0.1,
  "timezone": "Europe/London",
  "timezone_offset": 3600,
  "data": [
    {
      "dt": 1777449371,
      "sunrise": 1777437375,
      "sunset": 1777490344,
      "temp": 286.42,
      "feels_like": 285.32,
      "pressure": 1024,
      "humidity": 58,
      "dew_point": 278.34,
      "uvi": 1.55,
      "clouds": 0,
      "visibility": 10000,
      "wind_speed": 8.23,
      "wind_deg": 70,
      "weather": [
        {
          "id": 800,
          "main": "Clear",
          "description": "sky is clear",
          "icon": "01d"
        }
      ],
      "alerts": [
        "8B46C632-DCA7-44D7-8BDF-02445621BAFF",
        "29F58A35-BB91-4A73-9F46-9FC64BDF604F"
      ]
    }
  ]
}
```

Со схемами запроса/ответа можно ознакомиться прямо в документации: [https://openweathermap.org/api/one-call-4?collection=one_call_api#current](https://openweathermap.org/api/one-call-4?collection=one_call_api#current) 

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

Уникальность наблюдения: `UNIQUE (city, dt)`. Повторная загрузка той же пары не создаёт дубль, а заменяет текущую информацию.

## 4. Архитектура пайплайна

```mermaid
flowchart LR
    source["openweathermap"] --> notebook["notebooks/etl.ipynb"]
    notebook --> db["PostgreSQL"]
```

## 5. Как запустить



## 6. Результат



## 7. Что можно улучшить

- _Автоматизировать выгрузки для обновления данных раз в 3 часа_
- _Собрать какой-нибудь аналитический дашборд_
