-- ============================================================
--  PROJECT : Bollywood Box Office — SQL Case Study
--  Author  : [Your Name]
--  Tool    : MySQL 8.0
--  Dataset : mitesh58/bollywood-movie-dataset (Kaggle)
--  Files   : BollywoodMovieDetail.csv
--            BollywoodActorRanking.csv
--            BollywoodDirectorRanking.csv
--
--  hitFlop Scale (1–9):
--    1 = Disaster       | 2 = Flop          | 3 = Below Average
--    4 = Average        | 5 = Semi Hit      | 6 = Hit
--    7 = Super Hit      | 8 = Blockbuster   | 9 = All-Time Blockbuster
--
--  Rule used throughout: hitFlop >= 6 = Successful film
-- ============================================================


-- ============================================================
-- SECTION 1 : DATABASE & TABLE SETUP
-- ============================================================

CREATE DATABASE IF NOT EXISTS bollywood_db;
USE bollywood_db;

DROP TABLE IF EXISTS movie_detail;
DROP TABLE IF EXISTS actor_ranking;
DROP TABLE IF EXISTS director_ranking;


-- Main movie table
-- Source: BollywoodMovieDetail.csv
CREATE TABLE movie_detail (
    imdbId       VARCHAR(20)  PRIMARY KEY,
    title        VARCHAR(300),
    releaseYear  INT,               -- e.g. 2012
    releaseDate  DATE,              -- e.g. 2012-07-06
    genre        VARCHAR(200),      -- pipe-separated: "Action | Drama"
    writers      VARCHAR(500),
    actors       VARCHAR(500),      -- pipe-separated: "Aamir Khan | Kareena Kapoor"
    directors    VARCHAR(300),      -- pipe-separated: "Rajkumar Hirani | ..."
    sequel       TINYINT,           -- 0 = original film, 1 = sequel
    hitFlop      INT                -- 1 (Disaster) → 9 (All-Time Blockbuster)
);

-- Actor rankings table
-- Source: BollywoodActorRanking.csv
CREATE TABLE actor_ranking (
    actorId    INT PRIMARY KEY,
    actorName  VARCHAR(200),
    movieCount INT,
    ratingSum  INT,
    googleHits BIGINT
);

-- Director rankings table
-- Source: BollywoodDirectorRanking.csv
CREATE TABLE director_ranking (
    directorId   INT PRIMARY KEY,
    directorName VARCHAR(200),
    movieCount   INT,
    ratingSum    INT,
    googleHits   BIGINT
);

-- -------------------------------------------------------
-- HOW TO IMPORT:
-- MySQL Workbench → right-click table → Table Data Import Wizard
-- Import order: movie_detail → actor_ranking → director_ranking
-- releaseDate must be in YYYY-MM-DD format in your CSV
-- Skip/unmap the normalized columns during import — not needed
-- -------------------------------------------------------


-- ============================================================
-- SECTION 2 : DATA QUALITY CHECKS
-- Run all of these before touching any analysis
-- ============================================================

-- 2.1 Row count per table
SELECT 'movie_detail'      AS table_name, COUNT(*) AS total_rows FROM movie_detail
UNION ALL
SELECT 'actor_ranking',    COUNT(*) FROM actor_ranking
UNION ALL
SELECT 'director_ranking', COUNT(*) FROM director_ranking;

-- 2.2 NULL check on columns we will actually use
SELECT
    SUM(CASE WHEN title       IS NULL THEN 1 ELSE 0 END) AS null_title,
    SUM(CASE WHEN releaseYear IS NULL THEN 1 ELSE 0 END) AS null_year,
    SUM(CASE WHEN genre       IS NULL THEN 1 ELSE 0 END) AS null_genre,
    SUM(CASE WHEN actors      IS NULL THEN 1 ELSE 0 END) AS null_actors,
    SUM(CASE WHEN directors   IS NULL THEN 1 ELSE 0 END) AS null_directors,
    SUM(CASE WHEN hitFlop     IS NULL THEN 1 ELSE 0 END) AS null_hitflop
FROM movie_detail;

-- 2.3 Quick preview
SELECT * FROM movie_detail LIMIT 10;

-- 2.4 hitFlop distribution — run this first, understand your data
SELECT
    hitFlop,
    CASE hitFlop
        WHEN 1 THEN 'Disaster'              WHEN 2 THEN 'Flop'
        WHEN 3 THEN 'Below Average'         WHEN 4 THEN 'Average'
        WHEN 5 THEN 'Semi Hit'              WHEN 6 THEN 'Hit'
        WHEN 7 THEN 'Super Hit'             WHEN 8 THEN 'Blockbuster'
        WHEN 9 THEN 'All-Time Blockbuster'
    END      AS verdict_label,
    COUNT(*) AS movie_count
FROM movie_detail
WHERE hitFlop IS NOT NULL
GROUP BY hitFlop
ORDER BY hitFlop;

-- 2.5 Year range of data
SELECT MIN(releaseYear) AS from_year, MAX(releaseYear) AS to_year
FROM movie_detail;


-- ============================================================
-- SECTION 3 : ANALYSIS — 11 BUSINESS QUESTIONS
-- ============================================================


-- -----------------------------------------------
-- Q1: All-Time Blockbusters and Biggest Disasters
-- Complexity : Basic
-- Concepts   : WHERE, ORDER BY, CASE WHEN
-- Business Q : Which films sit at the extreme ends of Bollywood's success scale?
-- -----------------------------------------------

-- Blockbusters (hitFlop 8 or 9)
SELECT
    title,
    releaseYear,
    hitFlop,
    CASE hitFlop
        WHEN 8 THEN 'Blockbuster'
        WHEN 9 THEN 'All-Time Blockbuster'
    END AS verdict
FROM movie_detail
WHERE hitFlop >= 8
ORDER BY hitFlop DESC, releaseYear DESC;

-- Disasters (hitFlop = 1)
SELECT title, releaseYear, hitFlop,
case hitFlop 
when 1 then 'Disaster' 
end 
AS verdict 
FROM movie_detail
where hitFlop = 1
ORDER BY releaseYear DESC
limit 5;


-- Q2: Year-wise Commercial Performance Trend
-- Business Q : Is Bollywood producing more hits over time, or fewer?

SELECT
    releaseYear,
    COUNT(*) AS total_movies,
    ROUND(AVG(hitFlop), 2) AS avg_hitflop_score,
    SUM(
		CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END
        ) AS successful_movies,
    ROUND(
        SUM(
			CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2
            ) AS success_rate_pct
    
FROM movie_detail
WHERE releaseYear IS NOT NULL
  AND hitFlop     IS NOT NULL
GROUP BY releaseYear
ORDER BY releaseYear
limit 3;


-- -----------------------------------------------
-- Q3: Decade-wise Overview
-- Complexity : Medium
-- Concepts   : FLOOR() for decade bucketing, GROUP BY, CASE WHEN aggregation
-- Business Q : Which decade produced the most blockbusters per film made?
-- -----------------------------------------------
SELECT
    CONCAT(FLOOR(releaseYear / 10) * 10, 's') AS decade,
    
    COUNT(*) AS total_movies,
    
    ROUND(AVG(hitFlop), 2) AS avg_hitflop,
    
    SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) AS successful_movies,
    
    SUM(CASE WHEN hitFlop >= 8 THEN 1 ELSE 0 END) AS blockbusters,
    
    ROUND(
        SUM(CASE WHEN hitFlop >= 8 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2
    )  AS blockbuster_rate_pct
FROM movie_detail
WHERE releaseYear IS NOT NULL
  AND hitFlop     IS NOT NULL
GROUP BY decade
ORDER BY decade;


-- -----------------------------------------------
-- Q4: Genre-wise Hit Rate
-- Complexity : Medium
-- Concepts   : UNION ALL, LIKE for pattern matching, HAVING
-- Business Q : Which genre gives producers the best chance of commercial success?
-- Why UNION ALL: genre column stores multiple genres per row ("Action | Drama")
--               so GROUP BY genre would not work — we check each genre separately
-- -----------------------------------------------
SELECT 'Action'    AS genre, COUNT(*) AS total_movies,
    SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) AS successful,
    ROUND(SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS hit_rate_pct
FROM movie_detail WHERE genre LIKE '%Action%'   AND hitFlop IS NOT NULL
UNION ALL
SELECT 'Drama',    COUNT(*), SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)
FROM movie_detail WHERE genre LIKE '%Drama%'    AND hitFlop IS NOT NULL
UNION ALL
SELECT 'Comedy',   COUNT(*), SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)
FROM movie_detail WHERE genre LIKE '%Comedy%'   AND hitFlop IS NOT NULL
UNION ALL
SELECT 'Romance',  COUNT(*), SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)
FROM movie_detail WHERE genre LIKE '%Romance%'  AND hitFlop IS NOT NULL
UNION ALL
SELECT 'Thriller', COUNT(*), SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END),
    ROUND(SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)
FROM movie_detail WHERE genre LIKE '%Thriller%' AND hitFlop IS NOT NULL
ORDER BY hit_rate_pct DESC;


-- -----------------------------------------------
-- Q5: Best Month to Release a Film
-- Complexity : Medium
-- Concepts   : MONTH() date function, GROUP BY, AVG
-- Business Q : Does releasing during Eid / Diwali / Christmas actually help?
-- -----------------------------------------------
SELECT
    MONTH(releaseDate)     AS release_month,
    CASE MONTH(releaseDate)
        WHEN 1  THEN 'January'    WHEN 2  THEN 'February'
        WHEN 3  THEN 'March'      WHEN 4  THEN 'April'
        WHEN 5  THEN 'May'        WHEN 6  THEN 'June'
        WHEN 7  THEN 'July'       WHEN 8  THEN 'August'
        WHEN 9  THEN 'September'  WHEN 10 THEN 'October'
        WHEN 11 THEN 'November'   WHEN 12 THEN 'December'
    END                    AS month_name,
    COUNT(*)               AS movies_released,
    ROUND(AVG(hitFlop), 2) AS avg_hitflop_score,
    SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) AS successful_releases
FROM movie_detail
WHERE releaseDate IS NOT NULL
  AND hitFlop     IS NOT NULL
GROUP BY release_month, month_name
ORDER BY avg_hitflop_score DESC;

-- -----------------------------------------------
-- Q6: Sequel vs Original — Does the Franchise Strategy Pay Off?
-- Complexity : Medium
-- Concepts   : CASE WHEN on a binary column, GROUP BY, aggregation
-- Business Q : Are sequels a safer commercial bet than original stories?
-- -----------------------------------------------
SELECT
    CASE sequel
        WHEN 1 THEN 'Sequel'
        ELSE        'Original'
    END                                                                          AS film_type,
    COUNT(*)                                                                     AS total_movies,
    ROUND(AVG(hitFlop), 2)                                                       AS avg_hitflop_score,
    SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END)                               AS successful_movies,
    ROUND(
        SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2
    )                                                                            AS success_rate_pct,
    SUM(CASE WHEN hitFlop >= 8 THEN 1 ELSE 0 END)                               AS blockbusters
FROM movie_detail
WHERE hitFlop IS NOT NULL
GROUP BY film_type;


-- -----------------------------------------------
-- Q7: Full Verdict Breakdown by Year
-- Complexity : Medium
-- Concepts   : Multiple CASE WHEN aggregations (pivot-style), GROUP BY
-- Business Q : Exactly how many Blockbusters vs Flops did each year produce?
-- -----------------------------------------------
SELECT
    releaseYear,
    SUM(CASE WHEN hitFlop = 9 THEN 1 ELSE 0 END) AS all_time_blockbuster,
    SUM(CASE WHEN hitFlop = 8 THEN 1 ELSE 0 END) AS blockbuster,
    SUM(CASE WHEN hitFlop = 7 THEN 1 ELSE 0 END) AS super_hit,
    SUM(CASE WHEN hitFlop = 6 THEN 1 ELSE 0 END) AS hit,
    SUM(CASE WHEN hitFlop = 5 THEN 1 ELSE 0 END) AS semi_hit,
    SUM(CASE WHEN hitFlop = 4 THEN 1 ELSE 0 END) AS average_film,
    SUM(CASE WHEN hitFlop = 3 THEN 1 ELSE 0 END) AS below_average,
    SUM(CASE WHEN hitFlop = 2 THEN 1 ELSE 0 END) AS flop,
    SUM(CASE WHEN hitFlop = 1 THEN 1 ELSE 0 END) AS disaster,
    COUNT(*)                                       AS total_movies
FROM movie_detail
WHERE releaseYear IS NOT NULL
  AND hitFlop     IS NOT NULL
GROUP BY releaseYear
ORDER BY releaseYear;


-- -----------------------------------------------
-- Q8: Top 10 Actors by Movies + Ratings
-- Complexity : Basic-Medium
-- Concepts   : ORDER BY, LIMIT, simple arithmetic column
-- Business Q : Who are the most prolific actors and how do ratings compare?
-- -----------------------------------------------
SELECT
    actorName,
    movieCount,
    ratingSum,
    googleHits,
    ROUND(ratingSum * 1.0 / movieCount, 2)  AS avg_rating_per_movie
FROM actor_ranking
WHERE movieCount >= 5           -- only actors with enough films to be meaningful
ORDER BY movieCount DESC
LIMIT 10;


-- -----------------------------------------------
-- Q9: Top Directors by Google Popularity
-- Complexity : Basic-Medium
-- Concepts   : ORDER BY, WHERE, LIMIT, simple arithmetic
-- Business Q : Who are Bollywood's most searched directors?
-- -----------------------------------------------
SELECT
    directorName,
    movieCount,
    ratingSum,
    googleHits,
    ROUND(ratingSum * 1.0 / movieCount, 2)  AS avg_rating_per_movie
FROM director_ranking
WHERE movieCount >= 3
ORDER BY googleHits DESC
LIMIT 10;


-- -----------------------------------------------
-- Q10: Most Consistent Directors — Avg hitFlop Score (CTE)
-- Complexity : Medium
-- Concepts   : CTE (WITH clause), GROUP BY inside CTE, HAVING, aggregation
-- Business Q : Which director delivers the most reliable commercial results?
-- Why CTE    : First calculate director-level stats, then filter on top of them.
--              Cleaner and more readable than nesting everything in a subquery.
-- -----------------------------------------------
WITH director_scores AS (
    SELECT
        -- SUBSTRING_INDEX extracts the first director name before the pipe symbol
        TRIM(SUBSTRING_INDEX(directors, '|', 1))    AS primary_director,
        COUNT(*)                                     AS total_movies,
        ROUND(AVG(hitFlop), 2)                       AS avg_hitflop,
        SUM(CASE WHEN hitFlop >= 6 THEN 1 ELSE 0 END) AS hits,
        SUM(CASE WHEN hitFlop >= 8 THEN 1 ELSE 0 END) AS blockbusters
    FROM movie_detail
    WHERE directors IS NOT NULL
      AND hitFlop   IS NOT NULL
    GROUP BY primary_director
    HAVING COUNT(*) >= 3        -- minimum 3 films for consistency to mean something
)
SELECT
    primary_director,
    total_movies,
    avg_hitflop,
    hits,
    blockbusters,
    ROUND(hits * 100.0 / total_movies, 2)  AS hit_rate_pct
FROM director_scores
ORDER BY avg_hitflop DESC
LIMIT 10;


-- -----------------------------------------------
-- Q11: Directors with Highest Blockbuster Rate (CTE)
-- Complexity : Medium
-- Concepts   : CTE, HAVING with multiple conditions, percentage calculation
-- Business Q : Who consistently delivers blockbusters — not just occasional hits?
-- -----------------------------------------------
WITH director_blockbuster AS (
    SELECT
        TRIM(SUBSTRING_INDEX(directors, '|', 1))      AS primary_director,
        COUNT(*)                                       AS total_movies,
        SUM(CASE WHEN hitFlop >= 8 THEN 1 ELSE 0 END) AS blockbusters,
        ROUND(AVG(hitFlop), 2)                         AS avg_hitflop
    FROM movie_detail
    WHERE directors IS NOT NULL
      AND hitFlop   IS NOT NULL
    GROUP BY primary_director
    HAVING COUNT(*) >= 3
       AND SUM(CASE WHEN hitFlop >= 8 THEN 1 ELSE 0 END) > 0
)
SELECT
    primary_director,
    total_movies,
    blockbusters,
    avg_hitflop,
    ROUND(blockbusters * 100.0 / total_movies, 2)  AS blockbuster_rate_pct
FROM director_blockbuster
ORDER BY blockbuster_rate_pct DESC
LIMIT 10;




-- ============================================================
-- END OF CASE STUDY
--
-- Next steps:
-- 1. Run Section 2 first — fix any NULL/import issues before analysis
-- 2. Run Q1 through Q11 one by one
-- 3. Screenshot each result table
-- 4. Write 1-line business insight per screenshot in README
-- 5. Push to GitHub with clean folder structure
-- ============================================================
