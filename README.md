# ai-funnel-monitor

An AI agent that flags real conversion drops in an e-commerce funnel and posts a summary to Slack.

**Status:** in progress. The funnel, the week-on-week comparison and the drop detection are built and validated; the AI summary and Slack delivery are next.

## How it works

1. **SQL (BigQuery):** builds one row per day and device with the number of sessions reaching each funnel step.
2. **Compare (Python):** joins each day with the same weekday last week, so a Friday is only compared with a Friday.
3. **Detect:** a two-proportion z-test flags a step when its drop is statistically real (z ≤ −1.96, 95% confidence) **and** at least 10% below last week, so alerts point to changes worth acting on.
4. **Summarise (next):** an LLM turns the flags into a short plain-language summary with context (for example, "this is Christmas week").
5. **Deliver (next):** the summary is posted to Slack.

## Repository

```
ai-funnel-monitor/
├── README.md
├── sql/
│   └── daily_funnel.sql           # builds funnel.daily_funnel in BigQuery
└── notebooks/
    └── ai_funnel_monitor.ipynb    # comparison, significance test and validation
```

## Data

- **Source:** Google Analytics 4 sample e-commerce data (`bigquery-public-data.ga4_obfuscated_sample_ecommerce`), a public BigQuery dataset
- **Period:** 1 Nov 2020 to 31 Jan 2021
- **Base table:** `funnel.daily_funnel`, one row per day and device, built by [`sql/daily_funnel.sql`](sql/daily_funnel.sql)

## Funnel definitions

A **session** is `user_pseudo_id` + `ga_session_id`. Each session is counted once per step, however often the event fires.

Steps are counted as a **strict funnel**: a session counts at a checkout step only if it also reached every checkout step before it. GA4 lets sessions skip steps (for example, adding payment info without shipping info), which otherwise produces rates above 100%.

| Step | Events | Definition |
|---|---|---|
| Sessions | `session_start` | Every session |
| Item Viewed Reach | `view_item` / `session_start` | % of sessions with at least one item viewed |
| Add-to-Cart Reach | `add_to_cart` / `session_start` | % of sessions with at least one add-to-cart event |
| Checkout Commenced | `begin_checkout` / `session_start` | % of sessions with at least one checkout commenced |
| Checkout to Shipping | `add_shipping_info` / `begin_checkout` | Of sessions that commenced checkout, % that also added shipping info |
| Shipping to Payment | `add_payment_info` / `add_shipping_info` | Of sessions that added shipping info, % that also added payment info |
| Payment to Order | `purchase` / `add_payment_info` | Of sessions that added payment info, % that also made a purchase (`paid_order_sessions`) |
| Conversion rate (CVR) | `purchase` / `session_start` | % of all sessions with a purchase (`order_sessions`) |

## Data checks

### 1. Desktop sessions

Sessions reaching each step on desktop, Black Friday (27 Nov 2020):

| day | device | sessions | view_item_sessions | atc_sessions | checkout_sessions | shipping_sessions | payment_sessions | order_sessions |
|---|---|--:|--:|--:|--:|--:|--:|--:|
| 2020-11-27 | desktop | 2,301 | 508 | 190 | 121 | 121 | 72 | 52 |

The same day as funnel rates:

| Step | Rate |
|---|--:|
| Item Viewed Reach | 22.1% |
| Add-to-Cart Reach | 8.3% |
| Checkout Commenced | 5.3% |
| Checkout to Shipping | 100.0% |
| Shipping to Payment | 59.5% |
| Payment to Order | 72.2% |
| **Overall conversion (orders / sessions)** | **2.3%** |

### 2. Daily sessions

Sessions per day, all devices, 1 Nov 2020 to 31 Jan 2021 (92 days, 360,974 sessions).

| Month | Days | Sessions | Average per day |
|---|--:|--:|--:|
| November 2020 | 30 | 108,688 | 3,623 |
| December 2020 | 31 | 133,668 | 4,312 |
| January 2021 | 31 | 118,618 | 3,826 |
| **Total** | **92** | **360,974** | **3,924** |

What stands out:

- **Weekly pattern:** weekdays average 4,307 sessions, weekends 3,000 (about 30% lower). Any drop check has to compare like with like, for example this Friday with last Friday.
- **Highest day:** Tuesday 8 Dec 2020, with 7,588 sessions.
- **Lowest day:** Sunday 8 Nov 2020, with 2,170 sessions.
- **Holidays:** traffic falls from 24 Dec and only returns to normal weekday levels on 5 Jan.
- **Black Friday (27 Nov 2020):** 3,985 sessions. That is below the previous Friday (4,141) and the days before it (4,619 on Wednesday 25 Nov), so Black Friday did not bring a traffic peak in this data.

<details>
<summary>Show all 92 days</summary>

| day | weekday | sessions |
|---|---|--:|
| 2020-11-01 | Sun | 2,625 |
| 2020-11-02 | Mon | 3,731 |
| 2020-11-03 | Tue | 5,356 |
| 2020-11-04 | Wed | 4,344 |
| 2020-11-05 | Thu | 3,846 |
| 2020-11-06 | Fri | 3,332 |
| 2020-11-07 | Sat | 2,283 |
| 2020-11-08 | Sun | 2,170 |
| 2020-11-09 | Mon | 3,282 |
| 2020-11-10 | Tue | 3,835 |
| 2020-11-11 | Wed | 3,820 |
| 2020-11-12 | Thu | 3,702 |
| 2020-11-13 | Fri | 3,347 |
| 2020-11-14 | Sat | 2,369 |
| 2020-11-15 | Sun | 2,214 |
| 2020-11-16 | Mon | 3,541 |
| 2020-11-17 | Tue | 4,079 |
| 2020-11-18 | Wed | 4,133 |
| 2020-11-19 | Thu | 4,197 |
| 2020-11-20 | Fri | 4,141 |
| 2020-11-21 | Sat | 3,198 |
| 2020-11-22 | Sun | 2,689 |
| 2020-11-23 | Mon | 3,968 |
| 2020-11-24 | Tue | 4,441 |
| 2020-11-25 | Wed | 4,619 |
| 2020-11-26 | Thu | 4,190 |
| 2020-11-27 | Fri | 3,985 |
| 2020-11-28 | Sat | 3,396 |
| 2020-11-29 | Sun | 3,262 |
| 2020-11-30 | Mon | 4,593 |
| 2020-12-01 | Tue | 5,000 |
| 2020-12-02 | Wed | 4,814 |
| 2020-12-03 | Thu | 5,200 |
| 2020-12-04 | Fri | 4,725 |
| 2020-12-05 | Sat | 3,510 |
| 2020-12-06 | Sun | 3,339 |
| 2020-12-07 | Mon | 5,461 |
| 2020-12-08 | Tue | 7,588 |
| 2020-12-09 | Wed | 6,290 |
| 2020-12-10 | Thu | 6,011 |
| 2020-12-11 | Fri | 5,617 |
| 2020-12-12 | Sat | 4,143 |
| 2020-12-13 | Sun | 3,710 |
| 2020-12-14 | Mon | 5,106 |
| 2020-12-15 | Tue | 5,759 |
| 2020-12-16 | Wed | 5,542 |
| 2020-12-17 | Thu | 5,356 |
| 2020-12-18 | Fri | 4,843 |
| 2020-12-19 | Sat | 3,595 |
| 2020-12-20 | Sun | 3,296 |
| 2020-12-21 | Mon | 4,017 |
| 2020-12-22 | Tue | 3,848 |
| 2020-12-23 | Wed | 3,448 |
| 2020-12-24 | Thu | 2,804 |
| 2020-12-25 | Fri | 2,648 |
| 2020-12-26 | Sat | 2,677 |
| 2020-12-27 | Sun | 2,680 |
| 2020-12-28 | Mon | 3,358 |
| 2020-12-29 | Tue | 3,439 |
| 2020-12-30 | Wed | 3,215 |
| 2020-12-31 | Thu | 2,629 |
| 2021-01-01 | Fri | 2,311 |
| 2021-01-02 | Sat | 2,734 |
| 2021-01-03 | Sun | 2,791 |
| 2021-01-04 | Mon | 3,373 |
| 2021-01-05 | Tue | 4,495 |
| 2021-01-06 | Wed | 6,002 |
| 2021-01-07 | Thu | 4,668 |
| 2021-01-08 | Fri | 4,266 |
| 2021-01-09 | Sat | 3,268 |
| 2021-01-10 | Sun | 3,005 |
| 2021-01-11 | Mon | 3,958 |
| 2021-01-12 | Tue | 4,730 |
| 2021-01-13 | Wed | 4,577 |
| 2021-01-14 | Thu | 4,374 |
| 2021-01-15 | Fri | 3,941 |
| 2021-01-16 | Sat | 3,183 |
| 2021-01-17 | Sun | 2,991 |
| 2021-01-18 | Mon | 3,616 |
| 2021-01-19 | Tue | 4,190 |
| 2021-01-20 | Wed | 4,818 |
| 2021-01-21 | Thu | 4,697 |
| 2021-01-22 | Fri | 4,101 |
| 2021-01-23 | Sat | 3,144 |
| 2021-01-24 | Sun | 2,977 |
| 2021-01-25 | Mon | 3,919 |
| 2021-01-26 | Tue | 4,099 |
| 2021-01-27 | Wed | 4,606 |
| 2021-01-28 | Thu | 4,228 |
| 2021-01-29 | Fri | 3,799 |
| 2021-01-30 | Sat | 2,908 |
| 2021-01-31 | Sun | 2,849 |

</details>

### 3. Conversion rate by device

Conversion rate (CVR) = order sessions / sessions, per device, for the full period.

| device | CVR |
|---|--:|
| mobile | 1.39% |
| desktop | 1.31% |
| tablet | 1.30% |

The three devices convert within 0.1 percentage points of each other, so device mix alone does not explain changes in overall conversion.

## Validation

- **Fake tests:** halving orders is flagged (z ≈ −2.97); one order fewer is not (z ≈ −0.1); a day with no base is skipped.
- **Maths:** the z-test matches `statsmodels.proportions_ztest` exactly.
- **Direction:** flags fire only on drops, never on rises.
- **Volume:** later steps flag 3–5% of days (near the 2.5% chance level); CVR about 9.5%; the top of the funnel 14–17%.
- **Hypothesis tested:** were the extra top-of-funnel flags tiny shifts made significant by large samples? A minimum 10% drop removed none of them, so they are big, real drops. The 10% rule stays as a safeguard.
- **Timing:** 64–77% of flags fall in December, matching the holiday season; outside December the flag stays quiet.
- **Data quirk:** checkout to shipping is close to 100% almost every day in this sample, so it is rarely testable.
- **AI number check**: every number in the AI's message must appear in the day's data (rounded); if not, the message is regenerated once, then replaced by a plain template. First run: 1 of 10 failed (4 Dec), but the flagged "1" was list numbering, not an invented figure. After the check learned to ignore list numbers and the prompt asked for bullets, 0 of 10 failed. Limit: it catches invented numbers, not a real number attached to the wrong device or step.

## Black Friday 2020 replay

Replaying 23 Nov – 6 Dec 2020, the monitor flagged 18 drops on 9 of 14 days ([full table](results/bf2020_replay.csv)).

| Days | What fired | Reading |
|---|---|---|
| 23–25 Nov | Add-to-cart reach at 0% (desktop, mobile, tablet) | Tracking gap, not a real drop: conversion held, so orders kept coming without add-to-cart events |
| 26–29 Nov (Thanksgiving to Black Friday weekend) | Share of sessions viewing a product down 15–24% (desktop, mobile) | Likely deal traffic browsing without opening products; conversion held |
| 23 Nov, 26 Nov, 2 Dec | Shipping to payment down 26–32% | Possible checkout friction: the signal most worth investigating |
| 4 Dec | Checkout commenced down (desktop −25%, tablet −78% on 105 sessions) | Desktop worth a look; tablet is likely noise from a small sample |

The biggest lesson: a statistical flag can't tell a real drop from broken tracking. Add-to-cart reach fell to 0% on 23–24 Nov while conversion held, which only happens when the event stops firing. On Black Friday itself conversion wasn't flagged; the alerts were about browsing, which fits promotional traffic. Cyber Monday week, compared with the peak week, raised only three flags. Next step: a tracking check that labels a step at 0% (with later steps still converting) as a data issue, not a drop.


Tracking check: a step is a tracking issue, not a drop, when it has 0 sessions or is 90%+ below the same weekday last week while orders keep coming in. These rows are reported as data problems and kept out of the drop alerts.

What it found: add_to_cart is missing for most of November 2020 in the GA4 sample (0 sessions on 2–15 and 21–24 Nov while checkouts and orders continued), so the 23–24 Nov add-to-cart "drops" in the Black Friday replay are tracking gaps. Limits: the rule can't check the first week (no last week to compare with), misses gaps longer than a week (19–20 Nov are near 0 but compared with a broken week), and over-reacts on tiny counts (tablet on 12 Dec: 1 add-to-cart vs 10 the week before). A baseline from healthy days and a minimum volume (e.g. at least 20 sessions at the step last week) would fix these.

## Key findings

- Conversion collapses between 18 and 30 December, after the last Christmas delivery dates: up to 74% below the same weekday the week before.
- 7 December is flagged against Cyber Monday week: a drop after a peak, which an alert should explain.
- The strongest flag outside the holidays is **27 January 2021, desktop** (−67%, z = −4.3): worth investigating.

## How to run

1. Run [`sql/daily_funnel.sql`](sql/daily_funnel.sql) in BigQuery. Create the `funnel` dataset in the **US** multi-region first, because the public GA4 data lives in the US.
2. Open [`notebooks/ai_funnel_monitor.ipynb`](notebooks/ai_funnel_monitor.ipynb) in Google Colab, set your project ID in the first cell, and choose **Runtime → Run all**.

## Tools

BigQuery (SQL) · Python (pandas, statsmodels) · Google Colab · GitHub

## Next steps

- AI summary of each day's flags, with context such as holidays and peak weeks
- Daily delivery to Slack
- A short write-up of the results
