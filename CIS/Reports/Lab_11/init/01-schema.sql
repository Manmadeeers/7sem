CREATE TABLE IF NOT EXISTS public."Контрагенты"
(
    "Код" VARCHAR(10) PRIMARY KEY,
    "Наименование" VARCHAR(100) NOT NULL,
    "ИНН" VARCHAR(12),
    "КПП" VARCHAR(9),
    "ЮрАдрес" VARCHAR(200),
    "ДатаИзменения" TIMESTAMP NOT NULL DEFAULT date_trunc('second', CURRENT_TIMESTAMP AT TIME ZONE 'Europe/Minsk')
);

CREATE TABLE IF NOT EXISTS public."Товары"
(
    "Код" VARCHAR(10) PRIMARY KEY,
    "Наименование" VARCHAR(100) NOT NULL,
    "Цена" NUMERIC(10, 2) NOT NULL DEFAULT 0
);

INSERT INTO public."Контрагенты"
(
    "Код",
    "Наименование",
    "ИНН",
    "КПП",
    "ЮрАдрес"
)
VALUES
(
    '000001',
    'ООО "Ромашка"',
    '7701234567',
    '770101001',
    'г. Минск, ул. Цветочная, 1'
),
(
    '000002',
    'ЗАО "Берёзка"',
    '7707654321',
    '770102002',
    'г. Минск, ул. Лесная, 10'
),
(
    '000003',
    'ИП Иванов',
    '7712345678',
    NULL,
    'г. Минск, ул. Ленина, 5'
)
ON CONFLICT ("Код") DO NOTHING;

INSERT INTO public."Товары"
(
    "Код",
    "Наименование",
    "Цена"
)
VALUES
    ('Т-001', 'Ноутбук', 45000),
    ('Т-002', 'Мышь', 1200),
    ('Т-003', 'Клавиатура', 2500)
ON CONFLICT ("Код") DO NOTHING;

UPDATE public."Контрагенты"
SET "Наименование" = 'ЗАО "Берёзка Плюс"',
    "ДатаИзменения" = date_trunc('second', CURRENT_TIMESTAMP AT TIME ZONE 'Europe/Minsk')
WHERE "Код" = '000002' AND "Наименование" = 'ЗАО "Берёзка"';
