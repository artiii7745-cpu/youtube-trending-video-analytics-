-- 05_data_cleaning_and_deduplication.sql
-- Database: youtube_analytics
-- Reconstructed documentation based on the confirmed table definitions and ETL notes.
-- Review each section before running. No tables are dropped or recreated.

USE youtube_analytics;

-- 1. Populate the cleaned DATE and DATETIME columns from the original text columns.
-- The source format for trending_date is YY.DD.MM (for example, 17.14.11).
-- Invalid/unparseable values remain NULL and are reported in the QA query below.
UPDATE clean_all_videos
SET
    trending_date_clean = STR_TO_DATE(trending_date, '%y.%d.%m'),
    publish_datetime = STR_TO_DATE(
        REPLACE(REPLACE(publish_time, 'T', ' '), 'Z', ''),
        '%Y-%m-%d %H:%i:%s'
    );

-- 2. Check parsing results. Investigate any non-NULL source values that parsed to NULL.
SELECT
    COUNT(*) AS total_rows,
    SUM(trending_date IS NOT NULL AND trending_date_clean IS NULL) AS unparsed_trending_dates,
    SUM(publish_time IS NOT NULL AND publish_datetime IS NULL) AS unparsed_publish_times
FROM clean_all_videos;

-- 3. Preview duplicate groups at the intended grain:
--    one row per country_code + video_id + cleaned trending date.
SELECT
    country_code,
    video_id,
    trending_date_clean,
    COUNT(*) AS duplicate_count
FROM clean_all_videos
GROUP BY country_code, video_id, trending_date_clean
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

-- 4. Preview the deterministic deduplication result.
--    Ranking prioritizes views, likes, comments, then publish datetime.
--    This is a documented reproducible rule; it may not be byte-for-byte
--    identical to the original historical Workbench query.
WITH ranked_rows AS (
    SELECT
        c.*,
        ROW_NUMBER() OVER (
            PARTITION BY c.country_code, c.video_id, c.trending_date_clean
            ORDER BY
                COALESCE(c.views, -1) DESC,
                COALESCE(c.likes, -1) DESC,
                COALESCE(c.comment_count, -1) DESC,
                c.publish_datetime DESC
        ) AS rn
    FROM clean_all_videos AS c
    WHERE c.video_id IS NOT NULL
      AND c.trending_date_clean IS NOT NULL
)
SELECT
    country_code, video_id, trending_date, trending_date_clean,
    title, channel_title, category_id, publish_time, publish_datetime,
    views, likes, dislikes, comment_count
FROM ranked_rows
WHERE rn = 1;

-- NOTE:
-- analytics_video_trending_dedup already exists and has the same columns
-- as clean_all_videos. Do not INSERT this preview into it without first
-- confirming whether it is empty; doing so could create duplicate rows.
-- The original project loaded the fact table through Python batch inserts.
