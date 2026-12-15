-- YouTube Trending Video Analytics
-- Validation queries reconstructed from confirmed project schema and results.
-- Database: youtube_analytics | MySQL 8.0
-- Run after the fact and dimension tables have been populated.
USE youtube_analytics;

-- 1. Overall fact-table validation
SELECT
    COUNT(*) AS fact_records,
    COUNT(DISTINCT video_id) AS unique_video_ids,
    COUNT(DISTINCT channel_key) AS unique_channels,
    COUNT(DISTINCT country_code) AS countries,
    MIN(trending_date) AS first_trending_date,
    MAX(trending_date) AS last_trending_date
FROM fact_video_trending;

-- 2. Duplicate check at the intended fact grain:
-- one row per country_code + video_id + trending_date
SELECT
    country_code,
    video_id,
    trending_date,
    COUNT(*) AS duplicate_count
FROM fact_video_trending
GROUP BY country_code, video_id, trending_date
HAVING COUNT(*) > 1;

-- 3. Country dimension mapping check
SELECT COUNT(*) AS missing_country_mappings
FROM fact_video_trending f
LEFT JOIN dim_country c
    ON f.country_code = c.country_code
WHERE c.country_code IS NULL;

-- 4. Video dimension mapping check
SELECT COUNT(*) AS missing_video_mappings
FROM fact_video_trending f
LEFT JOIN dim_video v
    ON f.video_id = v.video_id
WHERE v.video_id IS NULL;

-- 5. Channel dimension mapping check
SELECT COUNT(*) AS missing_channel_mappings
FROM fact_video_trending f
LEFT JOIN dim_channel ch
    ON f.channel_key = ch.channel_key
WHERE ch.channel_key IS NULL;

-- 6. Category mapping check.
-- Country code is included because category IDs are country-specific.
SELECT COUNT(*) AS missing_category_mappings
FROM fact_video_trending f
LEFT JOIN dim_category cat
    ON f.country_code = cat.country_code
   AND f.category_id = cat.category_id
WHERE cat.category_id IS NULL;

-- 7. Country-level row counts
SELECT
    country_code,
    COUNT(*) AS snapshot_records,
    COUNT(DISTINCT video_id) AS unique_videos
FROM fact_video_trending
GROUP BY country_code
ORDER BY snapshot_records DESC;
