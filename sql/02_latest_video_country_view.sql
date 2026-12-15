-- YouTube Trending Video Analytics
-- Latest snapshot per country + video.
-- Reconstructed from the confirmed project view logic.
-- Database: youtube_analytics | MySQL 8.0
USE youtube_analytics;

CREATE OR REPLACE VIEW vw_latest_video_country AS
SELECT
    fact_id,
    country_code,
    video_id,
    channel_key,
    category_id,
    trending_date,
    views,
    likes,
    dislikes,
    comment_count,
    comments_disabled,
    ratings_disabled,
    video_error_or_removed
FROM (
    SELECT
        f.*,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending f
) ranked
WHERE rn = 1;

-- Expected validated row count from the project: 207,143.
SELECT COUNT(*) AS latest_video_country_records
FROM vw_latest_video_country;
