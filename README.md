#  Beyond the Box Office — Bollywood Analytics

**Dashboard: "Beyond the Box Office"**

![Dashboard Preview](dashboard_screenshot.png)

> **SQL Case Study + Power BI Dashboard**  
> Analysing 1,284 Bollywood films (2001–2014) to uncover what actually drives commercial success.

---

## Project Overview

This project answers one core question: **What separates a Bollywood Blockbuster from a Disaster?**

Using a 3-table relational MySQL database and an interactive Power BI dashboard, I analysed genre performance, director consistency, sequel strategy, release timing, and decade-wise trends — translating raw hitFlop scores into actionable production strategy insights.

---

## Tools & Technologies

| Tool | Purpose |
|---|---|
| MySQL 8.0 | Database design, data import, 11 SQL queries |
| Power BI Desktop | Interactive dashboard, DAX measures, KPI cards |
| Power Query | Data transformation — splitting pipe-separated genre column |
| Kaggle | Dataset source |

---

## Repository Structure

```
bollywood-box-office-analytics/
│
├── bollywood_analysis.sql     # All SQL — database setup + 11 business queries
├── bollywoodDashboard.pbix    # Power BI dashboard file
├── README.md                  # This file
└── dashboard_screenshot.png   # Dashboard preview image
```

---

## Dataset

**Source:** [mitesh58/bollywood-movie-dataset — Kaggle](https://www.kaggle.com/datasets/mitesh58/bollywood-movie-dataset)

| File | Rows | Columns | Description |
|---|---|---|---|
| BollywoodMovieDetail.csv | 1,284 | 10 | Title, year, genre, actors, directors, sequel flag, hitFlop score |
| BollywoodActorRanking.csv | ~400 | 5 | Actor name, movie count, rating sum, Google hits |
| BollywoodDirectorRanking.csv | ~150 | 5 | Director name, movie count, rating sum, Google hits |

**hitFlop Scale (1–9):**
```
1 = Disaster  |  2 = Flop  |  3 = Below Average  |  4 = Average  |  5 = Semi Hit
6 = Hit  |  7 = Super Hit  |  8 = Blockbuster  |  9 = All-Time Blockbuster

Successful = hitFlop >= 6
```

---

## Key Business Findings

### Finding 1 — Sequels Outperform Originals by 5x
| Film Type | Total Films | Successful | Success Rate |
|---|---|---|---|
| Original | 1,237 | 99 | **8.0%** |
| Sequel | 43 | 18 | **41.9%** |

> **Why the gap exists:** Bollywood only greenlights sequels for proven hits — creating a selection bias. Sequels don't succeed because they're better; they're made *because* their originals already succeeded. This is survivorship bias in action.

---

### Finding 2 — Comedy is Bollywood's Safest Commercial Bet
| Genre | Hit Rate % |
|---|---|
| Comedy | **13.9%** |
| Romance | 13.7% |
| Adventure | 13.3% |
| Musical | 13.0% |
| Thriller | 7.3% (lowest) |

> **Note:** Minimum 50-film threshold applied. Biography showed a higher raw rate but with only 13 films — statistically unreliable. Comedy's 13.9% is backed by 447 data points.

---

### Finding 3 — April is Bollywood's Strongest Release Window
April showed the highest average hitFlop score across all release months — suggesting pre-summer releases capture stronger audience engagement than the widely assumed festive season (October/November).

---

### Finding 4 — Industry Success Rate is Only 9.1%
Only 1 in 11 Bollywood films achieves commercial success (hitFlop ≥ 6). 81% of all films fall into the Flop/Average category — Bollywood is a high-risk, low-hit-rate industry by the numbers.

---

### Finding 5 — 2010s Nearly Doubled Blockbuster Rate vs 2000s
| Decade | Total Films | Blockbusters | Blockbuster Rate |
|---|---|---|---|
| 2000s | 745 | 10 | 1.34% |
| 2010s | 539 | 14 | **2.60%** |

The 2010s produced more blockbusters (14 vs 10) from a smaller pool of films (539 vs 745) — suggesting market consolidation around proven commercial formulas rather than volume-based production.

---

## SQL Highlights

The project uses 11 business-driven queries across 3 complexity levels:

**Key SQL concepts used:**
- `CASE WHEN` aggregations for hit rate calculations
- `CTEs` for multi-step director consistency analysis
- `UNION ALL` for pipe-separated genre column handling
- `SUBSTRING_INDEX` + `TRIM` for string parsing
- `HAVING` for minimum sample size filtering
- `FLOOR()` for decade bucketing
- `MONTH()` for release timing analysis

**Sample Query — Director Consistency (CTE):**
```sql
WITH director_scores AS (
    SELECT
        TRIM(SUBSTRING_INDEX(directors, '|', 1)) AS primary_director,
        COUNT(*)                                  AS total_movies,
        ROUND(AVG(hitFlop), 2)                    AS avg_hitflop,
        SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) AS hits
    FROM movie_detail
    WHERE directors IS NOT NULL
      AND hitFlop   IS NOT NULL
    GROUP BY primary_director
    HAVING COUNT(*) >= 3
)
SELECT *, ROUND(hits * 100.0 / total_movies, 2) AS hit_rate_pct
FROM director_scores
ORDER BY avg_hitflop DESC
LIMIT 10;
```

---

## Power BI Dashboard

**Dashboard: "Beyond the Box Office"**

**4 KPI Cards:**
- Total Movies Analysed: **1,284**
- Total Blockbusters: **24**
- Industry Success Rate: **9.1%**
- Sequel Success Rate: **41.9%**

**5 Charts:**
- Genre Hit Rate — Horizontal Bar Chart
- Movie Distribution by Verdict — Donut Chart
- Year-over-Year Success Trends — Line Chart
- Sequel vs Original Performance — Bar Chart
- Blockbuster Rate by Decade — Column Chart

**3 Slicers:** Genre Type · Decade · Verdict

---

##  Data Challenge — Multi-Value Genre Column

The genre column stored multiple values per row using pipe separation (e.g. `"Action | Drama | Comedy"`).

**SQL approach:** Used `UNION ALL` with `LIKE` pattern matching per genre — filtering each genre separately since `GROUP BY genre` would not work on multi-value cells.

**Power BI approach:** Used Power Query Split Column → By Delimiter (`|`) → Unpivot — converting one row per movie into one row per genre per movie, enabling proper `GROUP BY` in visuals.

---

##  Analytical Note on Biography Genre

Raw analysis showed Biography with the highest hit rate (~69%). This was flagged and excluded from final findings — Biography had only 13 films in the dataset. Applying a minimum 50-film threshold revealed Comedy as the statistically reliable top genre. This sample size correction is documented to demonstrate data quality awareness over surface-level reporting.

---

##  How to Run

**SQL:**
1. Install MySQL 8.0 + MySQL Workbench
2. Run `bollywood_analysis.sql` — creates database, tables, and all queries
3. Import CSVs via Table Data Import Wizard in Workbench

**Power BI:**
1. Open `bollywoodDashboard.pbix` in Power BI Desktop
2. Update data source path to your local MySQL connection
3. Refresh data

---

*Dataset covers 2001–2014. Analysis is for portfolio demonstration purposes.*
