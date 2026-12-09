-- Представление: туры с названием страны и туроператора
CREATE OR REPLACE VIEW public.tour_services_view AS
SELECT
    s.id            AS service_id,
    s.name          AS service_name,
    c.name          AS country_name,
    t.name          AS tour_operator_name,
    s.description
FROM service s
JOIN country c       ON c.id = s.country_id
JOIN tour_operator t ON t.id = s.tour_operator_id
WHERE s.service_type = 'tour';
-- Представление-отчёт: сводка по заказам (для аналитика)
CREATE OR REPLACE VIEW public.order_summary_report AS
SELECT
    co.id                       AS order_id,
    (cl.full_name).last_name    AS client_last_name,
    (cl.full_name).first_name   AS client_first_name,
    (e.full_name).last_name     AS employee_last_name,
    os.name                     AS status_name,
    co.total_amount,
    co.created_at,
    co.paid_at
FROM customer_order co
JOIN client        cl ON cl.id = co.client_id
JOIN employee      e  ON e.id  = co.employee_id
JOIN order_status  os ON os.id = co.status_id;


-- Листинг 1 — Версия сервера PostgreSQL
SELECT version();

-- Листинг 2 — Подключение к исходной базе
SELECT current_database(), session_user, current_user;

-- Листинг 3 — Количество строк в исходных таблицах
SELECT
  (SELECT count(*) FROM public.country)        AS country,
  (SELECT count(*) FROM public.city)           AS city,
  (SELECT count(*) FROM public.hotel)          AS hotel,
  (SELECT count(*) FROM public.client)         AS client,
  (SELECT count(*) FROM public.employee)       AS employee,
  (SELECT count(*) FROM public.service)        AS service,
  (SELECT count(*) FROM public.customer_order) AS customer_order,
  (SELECT count(*) FROM public.payment)        AS payment,
  (SELECT count(*) FROM public.purchase)       AS purchase,
  (SELECT count(*) FROM public.order_item)     AS order_item;

-- Листинг 4 — Представление туров в исходной базе
SELECT * FROM public.tour_services_view ORDER BY service_id;

-- Листинг 5 — Отчёт по заказам в исходной базе
SELECT * FROM public.order_summary_report ORDER BY order_id;


-- Листинг 9 — Создание владельца новой базы
CREATE ROLE travel_owner
  LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE
  PASSWORD 'Travel2026_Owner!42';

-- Листинг 10 — Создание новой базы
CREATE DATABASE travel_access OWNER travel_owner;

-- Листинг 11 — Владелец новой базы
SELECT datname AS database_name,
       pg_get_userbyid(datdba) AS owner
FROM pg_database
WHERE datname = 'travel_access';




-- Листинг 30 — Создание групповых ролей
CREATE ROLE travel_read   NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE INHERIT;
CREATE ROLE travel_write  NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE INHERIT;
CREATE ROLE travel_report NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE INHERIT;


-- Листинг 31 — Создание пользователей
CREATE ROLE travel_reader
  LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE INHERIT
  PASSWORD 'Travel2026_Reader!42';
CREATE ROLE travel_operator
  LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE INHERIT
  PASSWORD 'Travel2026_Operator!42';
CREATE ROLE travel_analyst
  LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE INHERIT
  PASSWORD 'Travel2026_Analyst!42';

-- Листинг 32 — Включение пользователей в группы
GRANT travel_read TO travel_reader;
GRANT travel_read TO travel_write;
GRANT travel_write TO travel_operator;
GRANT travel_report TO travel_analyst;

-- Листинг 33 — Search_path для новых пользовательских подключений
ALTER ROLE travel_reader   IN DATABASE travel_access SET search_path = travel, public;
ALTER ROLE travel_operator IN DATABASE travel_access SET search_path = travel, public;
ALTER ROLE travel_analyst  IN DATABASE travel_access SET search_path = travel, public;

-- Листинг 34 — Атрибуты созданных ролей
SELECT rolname, rolcanlogin, rolsuper, rolcreatedb, rolcreaterole, rolinherit
FROM pg_roles
WHERE rolname IN (
  'travel_owner','travel_read','travel_write',
  'travel_report','travel_reader','travel_operator','travel_analyst'
)
ORDER BY rolname;

-- Листинг 35 — Членство в групповых ролях
SELECT parent.rolname AS group_role,
       child.rolname  AS member_role
FROM pg_auth_members AS m
JOIN pg_roles AS parent ON parent.oid = m.roleid
JOIN pg_roles AS child  ON child.oid  = m.member
WHERE parent.rolname IN ('travel_read','travel_write','travel_report')
ORDER BY group_role, member_role;

-- Листинг 79 — Отзыв членства читателя
REVOKE travel_read FROM travel_reader;

-- Листинг 80 — Права читателя после исключения из группы
SELECT
  pg_has_role('travel_reader', 'travel_read', 'MEMBER') AS is_member,
  has_database_privilege('travel_reader', 'travel_access', 'CONNECT') AS can_connect;

-- Листинг 81 — Возврат членства читателю
GRANT travel_read TO travel_reader;
