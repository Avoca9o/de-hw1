CREATE SCHEMA IF NOT EXISTS weather;

CREATE TABLE IF NOT EXISTS weather.current_weather (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    city TEXT NOT NULL,
    lat DOUBLE PRECISION NOT NULL,
    lon DOUBLE PRECISION NOT NULL,
    dt TIMESTAMPTZ NOT NULL,
    temp DOUBLE PRECISION NOT NULL,
    feels_like DOUBLE PRECISION,
    pressure INTEGER,
    humidity SMALLINT,
    clouds SMALLINT,
    wind_speed DOUBLE PRECISION,
    weather_description TEXT,
    CONSTRAINT current_weather_city_dt_key UNIQUE (city, dt)
);
