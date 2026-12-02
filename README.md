# Where Did the Sales Go? E-commerce Funnel Analysis (SQL + Python)

**Write-up (Google Doc):** https://docs.google.com/document/d/14sNafu1bqYtwoDFtarrh5hJKk4LhxQbv8sFsreSJ6es/edit

**Tools:** SQL (DuckDB), Python (pandas, Matplotlib)
**Data:** Public e-commerce funnel dataset: 90,400 website visitors from January–April 2015, with the pages each visitor reached (home → search → payment → purchase), plus device and sex.

## The question

Where in the shopping journey do visitors drop off, which visitors drop off most, and did anything change over time?

## What I did

1. Checked data quality (duplicates, unique users per table) in SQL
2. Built a one-row-per-visitor "journey" view joining all five tables
3. Measured the funnel overall, by device, by sex, by month and by weekday
4. Compared January–February with March–April to size a change I found
5. Charted the results in Python

All queries are in [`funnel_analysis.sql`](funnel_analysis.sql); [`run_analysis.py`](run_analysis.py) runs them and makes the charts.

## Key findings

### 1. The biggest drop is between search and payment
Half of visitors search, but **only 13.3% of searchers reach the payment page**. Overall, just **0.5% of visitors (452 of 90,400) buy**.

![Funnel](charts/1_funnel.png)

### 2. Sales fell 75% in March, with no change in traffic
January–February and March–April each had 45,200 visitors, but purchases dropped from **362 to 90 (−75%)**. Two separate problems started at the same time:

- **Mobile:** the share of visitors who used search fell from **80% to 20%**, while desktop stayed at about 50%.
- **Desktop:** the share of searchers who reached payment fell from **15.9% to 4.0%**, while mobile stayed at about 20%.

Everything else (payment → purchase, mobile search → payment, desktop home → search) stayed roughly the same. A change that hits one step on one device at one point in time looks like a **product or technical change**, such as a release that hid search on the mobile home page or broke search results on desktop, rather than a change in customer demand.

![Mobile search](charts/2_home_to_search_monthly.png)
![Desktop search to payment](charts/4_search_to_payment_monthly.png)

**Estimated impact:** if March–April had kept January–February conversion rates, the site would have made about **270 more purchases**, roughly 4× what it actually made in that period.

### 3. Mobile visitors convert about 4× better than desktop
Mobile converted at **1.00%** vs **0.25%** for desktop over the whole period. Mobile also does better at both later steps: 20% vs 10% from search to payment, and 10% vs 5% from payment to purchase.

![Conversion by month](charts/3_monthly_device.png)

### 4. Sex and day of week barely matter
Conversion was 0.53% for women vs 0.47% for men, and ranged from 0.42% to 0.59% across weekdays. These gaps are small compared with the device and timing effects, so they're not where I'd focus.

## Recommendations

1. **Investigate what shipped in early March.** Check releases to the mobile home page (search entry point) and the desktop search results page. Roll back or fix, then confirm the two step rates recover.
2. **Add step-level alerts by device.** A dashboard that flags when any step conversion drops sharply day over day would have caught this within days instead of months.
3. **Study why desktop payment completion is half of mobile's (5% vs 10%).** Look at desktop checkout length, form fields and payment options, then A/B test a simpler checkout.

**How I'd measure success:** step conversion by device (home → search on mobile, search → payment on desktop) back to January–February levels, and overall conversion compared between test and control groups for any checkout change.

## Limitations

- The dataset records which pages each visitor reached, not the order or time spent, so the funnel assumes visitors move through steps in order.
- Many rates are suspiciously round (exactly 50%, 20%, 10%), which suggests the dataset is simulated for practice. The findings show the method, not real company results.
- There's no revenue or product data, so impact is measured in purchases, not dollars.

## Files

- `funnel_analysis.sql`: all SQL queries
- `run_analysis.py`: runs the SQL with DuckDB, saves results and charts
- `data/`: the five source CSVs
- `results/`: query results as CSVs
- `charts/`: chart images
