-- Builds funnel.daily_funnel: one row per day and device, Nov 2020 – Jan 2021
-- Source: GA4 sample e-commerce data (bigquery-public-data)
-- Steps are counted as a strict funnel: a session counts at a step only if it
-- also reached every earlier checkout step.

CREATE OR REPLACE TABLE funnel.daily_funnel AS

-- 1. one row per event, with its day, device and session
WITH ev AS (
  SELECT
    PARSE_DATE('%Y%m%d', event_date) AS day,
    device.category AS device,
    CONCAT(user_pseudo_id, '-', CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
    event_name
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),

-- 2. one row per session: did it ever reach each step? (true/false)
s AS (
  SELECT day, device, session_id,
    LOGICAL_OR(event_name = 'view_item')         AS viewed,
    LOGICAL_OR(event_name = 'add_to_cart')       AS carted,
    LOGICAL_OR(event_name = 'begin_checkout')    AS checkout,
    LOGICAL_OR(event_name = 'add_shipping_info') AS shipping,
    LOGICAL_OR(event_name = 'add_payment_info')  AS payment,
    LOGICAL_OR(event_name = 'purchase')          AS ordered
  FROM ev
  WHERE session_id IS NOT NULL
  GROUP BY day, device, session_id
)

-- 3. count sessions per day and device; later steps require the earlier ones
SELECT
  day, device,
  COUNT(*)                                              AS sessions,
  COUNTIF(viewed)                                       AS view_item_sessions,
  COUNTIF(carted)                                       AS atc_sessions,
  COUNTIF(checkout)                                     AS checkout_sessions,
  COUNTIF(checkout AND shipping)                        AS shipping_sessions,
  COUNTIF(checkout AND shipping AND payment)            AS payment_sessions,
  COUNTIF(ordered)                                      AS order_sessions,
  COUNTIF(checkout AND shipping AND payment AND ordered) AS paid_order_sessions
FROM s
GROUP BY day, device
ORDER BY day, device