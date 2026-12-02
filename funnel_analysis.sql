-- =====================================================================
-- E-commerce Funnel Analysis: Where Do Shoppers Drop Off?
-- Data: 90,400 website visitors, Jan–Apr 2015 (public e-commerce funnel dataset)
-- Tables: user_table (user_id, date, device, sex)
--         home_page_table, search_page_table, payment_page_table,
--         payment_confirmation_table (user_id, page)
-- Engine: DuckDB (standard SQL). Run with: python run_analysis.py
-- =====================================================================

-- name: data_quality
-- Check for duplicate users in each table before analyzing.
SELECT 'user_table' AS tbl, COUNT(*) AS rows, COUNT(DISTINCT user_id) AS unique_users FROM user_table
UNION ALL SELECT 'home_page',    COUNT(*), COUNT(DISTINCT user_id) FROM home_page_table
UNION ALL SELECT 'search_page',  COUNT(*), COUNT(DISTINCT user_id) FROM search_page_table
UNION ALL SELECT 'payment_page', COUNT(*), COUNT(DISTINCT user_id) FROM payment_page_table
UNION ALL SELECT 'confirmation', COUNT(*), COUNT(DISTINCT user_id) FROM payment_confirmation_table;

-- name: journey
-- One row per user with a 0/1 flag for each step they reached.
CREATE OR REPLACE VIEW journey AS
SELECT
  u.user_id,
  CAST(u.date AS DATE) AS visit_date,
  u.device,
  u.sex,
  1 AS home,
  (s.user_id IS NOT NULL)::INT AS search,
  (p.user_id IS NOT NULL)::INT AS payment,
  (c.user_id IS NOT NULL)::INT AS purchase
FROM user_table u
LEFT JOIN (SELECT DISTINCT user_id FROM search_page_table)          s USING (user_id)
LEFT JOIN (SELECT DISTINCT user_id FROM payment_page_table)         p USING (user_id)
LEFT JOIN (SELECT DISTINCT user_id FROM payment_confirmation_table) c USING (user_id);

-- name: funnel
-- Overall funnel: users at each step and % who continue.
WITH totals AS (
  SELECT SUM(home) AS home, SUM(search) AS search, SUM(payment) AS payment, SUM(purchase) AS purchase
  FROM journey
),
steps AS (
  SELECT 1 AS step_order, 'Home page'    AS step, home     AS users FROM totals UNION ALL
  SELECT 2, 'Search page',   search   FROM totals UNION ALL
  SELECT 3, 'Payment page',  payment  FROM totals UNION ALL
  SELECT 4, 'Purchase',      purchase FROM totals
)
SELECT
  step_order, step, users,
  ROUND(100.0 * users / FIRST_VALUE(users) OVER (ORDER BY step_order), 2) AS pct_of_visitors,
  ROUND(100.0 * users / LAG(users) OVER (ORDER BY step_order), 1)         AS pct_from_previous_step
FROM steps
ORDER BY step_order;

-- name: by_device
-- Step-by-step conversion for Desktop vs Mobile.
SELECT
  device,
  COUNT(*)      AS visitors,
  SUM(search)   AS searched,
  SUM(payment)  AS reached_payment,
  SUM(purchase) AS purchased,
  ROUND(100.0 * SUM(search)   / COUNT(*), 1)           AS home_to_search_pct,
  ROUND(100.0 * SUM(payment)  / NULLIF(SUM(search),0), 1)  AS search_to_payment_pct,
  ROUND(100.0 * SUM(purchase) / NULLIF(SUM(payment),0), 1) AS payment_to_purchase_pct,
  ROUND(100.0 * SUM(purchase) / COUNT(*), 2)           AS overall_conversion_pct
FROM journey
GROUP BY device
ORDER BY visitors DESC;

-- name: by_sex
-- Does conversion differ by sex?
SELECT
  sex,
  COUNT(*) AS visitors,
  SUM(purchase) AS purchased,
  ROUND(100.0 * SUM(purchase) / COUNT(*), 2) AS overall_conversion_pct
FROM journey
GROUP BY sex
ORDER BY visitors DESC;

-- name: by_month_device
-- Did conversion change over time, and differently by device?
SELECT
  STRFTIME(DATE_TRUNC('month', visit_date), '%Y-%m') AS month,
  device,
  COUNT(*) AS visitors,
  ROUND(100.0 * SUM(search)   / COUNT(*), 1)              AS home_to_search_pct,
  ROUND(100.0 * SUM(payment)  / NULLIF(SUM(search),0), 1) AS search_to_payment_pct,
  ROUND(100.0 * SUM(purchase) / COUNT(*), 2)              AS overall_conversion_pct
FROM journey
GROUP BY month, device
ORDER BY month, device;

-- name: by_weekday
-- Do some days of the week convert better?
SELECT
  DAYNAME(visit_date) AS weekday,
  ISODOW(visit_date)  AS weekday_num,
  COUNT(*) AS visitors,
  ROUND(100.0 * SUM(purchase) / COUNT(*), 2) AS overall_conversion_pct
FROM journey
GROUP BY weekday, weekday_num
ORDER BY weekday_num;

-- name: before_after_march
-- Size of the March change: Jan–Feb vs Mar–Apr, by device.
SELECT
  device,
  CASE WHEN visit_date < DATE '2015-03-01' THEN '1) Jan–Feb' ELSE '2) Mar–Apr' END AS period,
  COUNT(*) AS visitors,
  ROUND(100.0 * SUM(search)   / COUNT(*), 1)              AS home_to_search_pct,
  ROUND(100.0 * SUM(payment)  / NULLIF(SUM(search),0), 1) AS search_to_payment_pct,
  ROUND(100.0 * SUM(purchase) / NULLIF(SUM(payment),0), 1) AS payment_to_purchase_pct,
  SUM(purchase) AS purchases,
  ROUND(100.0 * SUM(purchase) / COUNT(*), 2) AS overall_conversion_pct
FROM journey
GROUP BY device, period
ORDER BY device, period;
