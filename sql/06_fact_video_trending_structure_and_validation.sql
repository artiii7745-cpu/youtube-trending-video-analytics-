-- 06_fact_video_trending_structure_and_validation.sql
-- Database: youtube_analytics
-- This file documents the confirmed existing fact table and validates it.
-- The table already exists. Do NOT run a DROP TABLE / CREATE TABLE replacement.

USE youtube_analytics;

-- 1. Confirm the existing table definition and indexes.
SHOW CREATE TABLE fact_video_trending;
SHOW INDEX FROM fact_video_trending;

-- 2. Row count and date coverage.
SELECT
    COUNT(*) AS fact_rows,
    COUNT(DISTINCT video_id) AS unique_video_ids,
    COUNT(DISTINCT country_code) AS country_count,
    MIN(trending_date) AS first_trending_date,
    MAX(trending_date) AS last_trending_date
FROM fact_video_trending;

-- 3. Validate the intended fact grain:
--    one record per country_code + video_id + trending_date.
SELECT
    country_code,
    video_id,
    trending_date,
    COUNT(*) AS row_count
FROM fact_video_trending
GROUP BY country_code, video_id, trending_date
HAVING COUNT(*) > 1;

-- 4. Check missing dimension references.
SELECT
    SUM(dc.country_code IS NULL) AS missing_country_mapping,
    SUM(dv.video_id IS NULL) AS missing_video_mapping,
    SUM(dch.channel_key IS NULL) AS missing_channel_mapping,
    SUM(dcat.category_id IS NULL) AS missing_category_mapping
FROM fact_video_trending AS f
LEFT JOIN dim_country AS dc
    ON f.country_code = dc.country_code
LEFT JOIN dim_video AS dv
    ON f.video_id = dv.video_id
LEFT JOIN dim_channel AS dch
    ON f.channel_key = dch.channel_key
LEFT JOIN dim_category AS dcat
    ON f.country_code = dcat.country_code
   AND f.category_id = dcat.category_id;

-- 5. Check nullable channel/category keys separately.
SELECT
    SUM(channel_key IS NULL) AS null_channel_keys,
    SUM(category_id IS NULL) AS null_category_ids
FROM fact_video_trending;

-- Loading note:
-- In this project, fact_video_trending was populated using the Python
-- batch-loading script (insert_fact_table.py), with batches of 1,000.
-- This SQL file intentionally does not recreate or reinsert fact rows.
