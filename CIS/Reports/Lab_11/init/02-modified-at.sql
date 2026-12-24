-- 1C stores a local date/time with second precision. Match it in the external DB.
ALTER TABLE public."Контрагенты"
    ALTER COLUMN "ДатаИзменения" SET DEFAULT date_trunc('second', CURRENT_TIMESTAMP AT TIME ZONE 'Europe/Minsk');

CREATE OR REPLACE FUNCTION public.lab11_touch_counterparty()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW."ДатаИзменения" IS NOT DISTINCT FROM OLD."ДатаИзменения"
       AND (NEW."Наименование", NEW."ИНН", NEW."КПП", NEW."ЮрАдрес")
           IS DISTINCT FROM (OLD."Наименование", OLD."ИНН", OLD."КПП", OLD."ЮрАдрес") THEN
        NEW."ДатаИзменения" := date_trunc('second', CURRENT_TIMESTAMP AT TIME ZONE 'Europe/Minsk');
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS lab11_touch_counterparty ON public."Контрагенты";
CREATE TRIGGER lab11_touch_counterparty
BEFORE UPDATE ON public."Контрагенты"
FOR EACH ROW EXECUTE FUNCTION public.lab11_touch_counterparty();
