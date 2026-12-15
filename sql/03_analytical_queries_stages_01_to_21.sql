-- YouTube Trending Video Analytics: reconstructed interview-reference queries
-- Database: youtube_analytics | MySQL 8.0
-- IMPORTANT: These analytical statements are reconstructed from retained project
-- context/results. Compare with your original Workbench SQL history before treating
-- them as verbatim originals. Run one query at a time.
USE youtube_analytics;

-- 01. Overall dataset KPIs
SELECT
    COUNT(*) AS total_snapshot_records,
    COUNT(DISTINCT video_id) AS unique_videos,
    COUNT(DISTINCT channel_key) AS unique_channels,
    COUNT(DISTINCT country_code) AS total_countries,
    MIN(trending_date) AS first_trending_date,
    MAX(trending_date) AS last_trending_date
FROM fact_video_trending;

-- 02. Country-wise distribution
SELECT
    dc.country_name,
    COUNT(*) AS snapshot_records,
    COUNT(DISTINCT f.video_id) AS unique_videos,
    COUNT(DISTINCT f.channel_key) AS unique_channels
FROM fact_video_trending f
JOIN dim_country dc
    ON f.country_code = dc.country_code
GROUP BY dc.country_code, dc.country_name
ORDER BY snapshot_records DESC;

-- 03. Country-wise latest snapshot performance
WITH latest_video AS (
    SELECT
        country_code, video_id, views, likes, dislikes, comment_count,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending
)
SELECT
    dc.country_name,
    COUNT(*) AS unique_videos,
    SUM(lv.views) AS total_latest_views,
    SUM(lv.likes) AS total_latest_likes,
    SUM(lv.dislikes) AS total_latest_dislikes,
    SUM(lv.comment_count) AS total_latest_comments,
    ROUND(AVG(lv.views), 0) AS avg_views_per_video
FROM latest_video lv
JOIN dim_country dc
    ON lv.country_code = dc.country_code
WHERE lv.rn = 1
GROUP BY dc.country_code, dc.country_name
ORDER BY total_latest_views DESC;

-- 04. Country-wise engagement rates
WITH latest_video AS (
    SELECT country_code, video_id, views, likes, dislikes, comment_count,
           ROW_NUMBER() OVER (
               PARTITION BY country_code, video_id
               ORDER BY trending_date DESC
           ) AS rn
    FROM fact_video_trending
)
SELECT
    dc.country_name,
    ROUND(SUM(lv.likes) * 100.0 / NULLIF(SUM(lv.views), 0), 2) AS like_rate,
    ROUND(SUM(lv.dislikes) * 100.0 / NULLIF(SUM(lv.views), 0), 2) AS dislike_rate,
    ROUND(SUM(lv.comment_count) * 100.0 / NULLIF(SUM(lv.views), 0), 2) AS comment_rate,
    ROUND(SUM(lv.likes + lv.comment_count) * 100.0 /
          NULLIF(SUM(lv.views), 0), 2) AS engagement_rate
FROM latest_video lv
JOIN dim_country dc ON lv.country_code = dc.country_code
WHERE lv.rn = 1
GROUP BY dc.country_code, dc.country_name
ORDER BY engagement_rate DESC;

-- 05. Category-wise performance
WITH latest_video AS (
    SELECT country_code, video_id, category_id, views, likes, comment_count,
           ROW_NUMBER() OVER (
               PARTITION BY country_code, video_id
               ORDER BY trending_date DESC
           ) AS rn
    FROM fact_video_trending
)
SELECT
    cat.category_name,
    COUNT(*) AS video_country_records,
    SUM(lv.views) AS total_views,
    ROUND(AVG(lv.views), 0) AS avg_views_per_record,
    SUM(lv.likes) AS total_likes,
    SUM(lv.comment_count) AS total_comments
FROM latest_video lv
JOIN dim_category cat
    ON lv.country_code = cat.country_code
   AND lv.category_id = cat.category_id
WHERE lv.rn = 1
GROUP BY cat.category_name
ORDER BY total_views DESC;

-- 06. Category-wise engagement
WITH latest_video AS (
    SELECT country_code, video_id, category_id, views, likes, dislikes, comment_count,
           ROW_NUMBER() OVER (
               PARTITION BY country_code, video_id
               ORDER BY trending_date DESC
           ) AS rn
    FROM fact_video_trending
)
SELECT
    cat.category_name,
    COUNT(*) AS video_country_records,
    ROUND(SUM(lv.likes) * 100.0 / NULLIF(SUM(lv.views), 0), 2) AS like_rate,
    ROUND(SUM(lv.dislikes) * 100.0 / NULLIF(SUM(lv.views), 0), 2) AS dislike_rate,
    ROUND(SUM(lv.comment_count) * 100.0 / NULLIF(SUM(lv.views), 0), 2) AS comment_rate,
    ROUND(SUM(lv.likes + lv.comment_count) * 100.0 /
          NULLIF(SUM(lv.views), 0), 2) AS engagement_rate
FROM latest_video lv
JOIN dim_category cat
    ON lv.country_code = cat.country_code
   AND lv.category_id = cat.category_id
WHERE lv.rn = 1
GROUP BY cat.category_name
ORDER BY engagement_rate DESC;

-- 07. Top channels by latest-snapshot views
WITH latest_video AS (
    SELECT country_code, video_id, channel_key, views, likes, comment_count,
           ROW_NUMBER() OVER (
               PARTITION BY country_code, video_id
               ORDER BY trending_date DESC
           ) AS rn
    FROM fact_video_trending
)
SELECT
    ch.channel_title,
    COUNT(*) AS video_country_records,
    COUNT(DISTINCT lv.video_id) AS unique_videos,
    SUM(lv.views) AS total_views,
    ROUND(AVG(lv.views), 0) AS avg_views_per_record,
    SUM(lv.likes) AS total_likes,
    SUM(lv.comment_count) AS total_comments
FROM latest_video lv
JOIN dim_channel ch ON lv.channel_key = ch.channel_key
WHERE lv.rn = 1
GROUP BY ch.channel_key, ch.channel_title
ORDER BY total_views DESC
LIMIT 10;

-- 08. Top 10 individual video-country records by views
WITH latest_video AS (
    SELECT
        country_code, video_id, category_id, trending_date,
        views, likes, dislikes, comment_count,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending
)
SELECT
    dv.title,
    ch.channel_title,
    dc.country_name,
    cat.category_name,
    lv.trending_date,
    lv.views, lv.likes, lv.dislikes, lv.comment_count
FROM latest_video lv
JOIN dim_video dv ON lv.video_id = dv.video_id
JOIN dim_country dc ON lv.country_code = dc.country_code
JOIN dim_category cat
  ON lv.country_code = cat.country_code
 AND lv.category_id = cat.category_id
JOIN fact_video_trending f
  ON f.country_code = lv.country_code
 AND f.video_id = lv.video_id
 AND f.trending_date = lv.trending_date
JOIN dim_channel ch ON f.channel_key = ch.channel_key
WHERE lv.rn = 1
ORDER BY lv.views DESC
LIMIT 10;

-- 09. Top video-country records by engagement (minimum 1M views)
WITH latest_video AS (
    SELECT country_code, video_id, category_id, views, likes, dislikes, comment_count,
           ROW_NUMBER() OVER (
               PARTITION BY country_code, video_id
               ORDER BY trending_date DESC
           ) AS rn
    FROM fact_video_trending
),
scored AS (
    SELECT
        lv.*,
        ROUND((likes + comment_count) * 100.0 /
              NULLIF(views, 0), 2) AS engagement_rate
    FROM latest_video lv
    WHERE rn = 1 AND views >= 1000000
)
SELECT
    dv.title,
    ch.channel_title,
    dc.country_name,
    cat.category_name,
    s.views, s.likes, s.dislikes, s.comment_count,
    s.engagement_rate
FROM scored s
JOIN dim_video dv ON s.video_id = dv.video_id
JOIN dim_country dc ON s.country_code = dc.country_code
JOIN dim_category cat
  ON s.country_code = cat.country_code
 AND s.category_id = cat.category_id
JOIN fact_video_trending f
  ON f.country_code = s.country_code AND f.video_id = s.video_id
JOIN dim_channel ch ON f.channel_key = ch.channel_key
ORDER BY s.engagement_rate DESC
LIMIT 10;

-- 10. Trending duration by video-country
WITH video_duration AS (
    SELECT
        country_code, video_id, category_id,
        COUNT(*) AS trending_days,
        MIN(trending_date) AS first_trending_date,
        MAX(trending_date) AS last_trending_date,
        DATEDIFF(MAX(trending_date), MIN(trending_date)) + 1 AS calendar_span_days
    FROM fact_video_trending
    GROUP BY country_code, video_id, category_id
)
SELECT
    dv.title,
    ch.channel_title,
    dc.country_name,
    cat.category_name,
    vd.trending_days,
    vd.first_trending_date,
    vd.last_trending_date,
    vd.calendar_span_days
FROM video_duration vd
JOIN dim_video dv ON vd.video_id = dv.video_id
JOIN dim_country dc ON vd.country_code = dc.country_code
JOIN dim_category cat
  ON vd.country_code = cat.country_code
 AND vd.category_id = cat.category_id
JOIN dim_channel ch
  ON ch.channel_key = (
      SELECT f.channel_key
      FROM fact_video_trending f
      WHERE f.country_code = vd.country_code
        AND f.video_id = vd.video_id
      ORDER BY f.trending_date DESC
      LIMIT 1
  )
ORDER BY vd.trending_days DESC, vd.calendar_span_days DESC
LIMIT 10;

-- 11. Average trending duration by category
WITH video_duration AS (
    SELECT
        country_code, video_id, category_id,
        COUNT(*) AS trending_days
    FROM fact_video_trending
    GROUP BY country_code, video_id, category_id
)
SELECT
    cat.category_name,
    COUNT(*) AS video_country_records,
    ROUND(AVG(vd.trending_days), 2) AS avg_trending_days,
    MAX(vd.trending_days) AS max_trending_days,
    SUM(vd.trending_days) AS total_trending_days
FROM video_duration vd
JOIN dim_category cat
  ON vd.country_code = cat.country_code
 AND vd.category_id = cat.category_id
GROUP BY cat.category_name
ORDER BY avg_trending_days DESC;

-- 12. View growth by video-country
WITH video_views AS (
    SELECT
        country_code, video_id,
        COUNT(*) AS trending_days,
        MIN(views) AS min_recorded_views,
        MAX(views) AS max_recorded_views
    FROM fact_video_trending
    GROUP BY country_code, video_id
)
SELECT
    dv.title,
    dc.country_name,
    vv.trending_days,
    vv.min_recorded_views,
    vv.max_recorded_views,
    vv.max_recorded_views - vv.min_recorded_views AS view_growth,
    ROUND(
        (vv.max_recorded_views - vv.min_recorded_views) * 100.0 /
        NULLIF(vv.min_recorded_views, 0), 2
    ) AS growth_percentage
FROM video_views vv
JOIN dim_video dv ON vv.video_id = dv.video_id
JOIN dim_country dc ON vv.country_code = dc.country_code
ORDER BY view_growth DESC
LIMIT 10;

-- 13. Country-wise category performance
WITH latest_video AS (
    SELECT country_code, video_id, category_id, views, likes, comment_count,
           ROW_NUMBER() OVER (
               PARTITION BY country_code, video_id
               ORDER BY trending_date DESC
           ) AS rn
    FROM fact_video_trending
)
SELECT
    dc.country_name,
    cat.category_name,
    COUNT(*) AS video_country_records,
    SUM(lv.views) AS total_views,
    ROUND(AVG(lv.views), 0) AS avg_views,
    ROUND(SUM(lv.likes + lv.comment_count) * 100.0 /
          NULLIF(SUM(lv.views), 0), 2) AS engagement_rate
FROM latest_video lv
JOIN dim_country dc ON lv.country_code = dc.country_code
JOIN dim_category cat
  ON lv.country_code = cat.country_code
 AND lv.category_id = cat.category_id
WHERE lv.rn = 1
GROUP BY dc.country_name, cat.category_name
ORDER BY dc.country_name, total_views DESC;

-- 14. Monthly trending performance
SELECT
    DATE_FORMAT(trending_date, '%Y-%m') AS trending_month,
    COUNT(*) AS snapshot_records,
    COUNT(DISTINCT video_id) AS unique_videos,
    COUNT(DISTINCT channel_key) AS unique_channels,
    SUM(views) AS total_snapshot_views,
    ROUND(AVG(views), 0) AS avg_views_per_snapshot
FROM fact_video_trending
GROUP BY DATE_FORMAT(trending_date, '%Y-%m')
ORDER BY trending_month;

-- 15. Monthly performance by country
SELECT
    DATE_FORMAT(f.trending_date, '%Y-%m') AS trending_month,
    dc.country_name,
    COUNT(*) AS snapshot_records,
    ROUND(AVG(f.views), 0) AS avg_views_per_snapshot,
    SUM(f.views) AS total_snapshot_views
FROM fact_video_trending f
JOIN dim_country dc ON f.country_code = dc.country_code
GROUP BY DATE_FORMAT(f.trending_date, '%Y-%m'), dc.country_name
ORDER BY trending_month, avg_views_per_snapshot DESC;

-- 16. Top 5 trending videos by country
WITH latest_video AS (
    SELECT
        country_code, video_id, category_id, trending_date, views,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending
),
ranked AS (
    SELECT
        lv.*,
        ROW_NUMBER() OVER (
            PARTITION BY lv.country_code
            ORDER BY lv.views DESC
        ) AS country_rank
    FROM latest_video lv
    WHERE lv.rn = 1
)
SELECT
    dc.country_name,
    dv.title,
    ch.channel_title,
    cat.category_name,
    r.views,
    r.country_rank
FROM ranked r
JOIN dim_country dc ON r.country_code = dc.country_code
JOIN dim_video dv ON r.video_id = dv.video_id
JOIN dim_category cat
  ON r.country_code = cat.country_code
 AND r.category_id = cat.category_id
JOIN fact_video_trending f
  ON f.country_code = r.country_code
 AND f.video_id = r.video_id
 AND f.trending_date = r.trending_date
JOIN dim_channel ch ON f.channel_key = ch.channel_key
WHERE r.country_rank <= 5
ORDER BY dc.country_name, r.country_rank;

-- 17. Channel performance across countries (top 20; at least 10 records)
WITH latest_video AS (
    SELECT
        country_code, video_id, channel_key, views,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending
)
SELECT
    ch.channel_title,
    COUNT(*) AS video_country_records,
    COUNT(DISTINCT lv.video_id) AS unique_videos,
    COUNT(DISTINCT lv.country_code) AS countries_present,
    SUM(lv.views) AS total_views,
    ROUND(AVG(lv.views), 0) AS avg_views_per_record
FROM latest_video lv
JOIN dim_channel ch ON lv.channel_key = ch.channel_key
WHERE lv.rn = 1
GROUP BY ch.channel_key, ch.channel_title
HAVING COUNT(*) >= 10
ORDER BY countries_present DESC, total_views DESC
LIMIT 20;

-- 18. Best performing channels by category
WITH latest_video AS (
    SELECT
        country_code, video_id, channel_key, category_id, views,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending
),
channel_category AS (
    SELECT
        cat.category_name,
        ch.channel_title,
        COUNT(*) AS video_country_records,
        COUNT(DISTINCT lv.video_id) AS unique_videos,
        SUM(lv.views) AS total_views,
        ROUND(AVG(lv.views), 0) AS avg_views_per_record
    FROM latest_video lv
    JOIN dim_channel ch ON lv.channel_key = ch.channel_key
    JOIN dim_category cat
      ON lv.country_code = cat.country_code
     AND lv.category_id = cat.category_id
    WHERE lv.rn = 1
    GROUP BY cat.category_name, ch.channel_key, ch.channel_title
),
ranked_channels AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY category_name
            ORDER BY total_views DESC
        ) AS category_rank
    FROM channel_category
)
SELECT
    category_name, category_rank, channel_title,
    video_country_records, unique_videos, total_views, avg_views_per_record
FROM ranked_channels
WHERE category_rank <= 3
ORDER BY category_name, category_rank;

-- 19. Publication-day performance
WITH latest_video AS (
    SELECT
        country_code, video_id, views, likes, comment_count,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending
)
SELECT
    DAYNAME(dv.publish_datetime) AS publication_day,
    COUNT(*) AS video_country_records,
    COUNT(DISTINCT lv.video_id) AS unique_videos,
    ROUND(AVG(lv.views), 0) AS avg_views,
    ROUND(
        SUM(lv.likes + lv.comment_count) * 100.0 /
        NULLIF(SUM(lv.views), 0), 2
    ) AS engagement_rate
FROM latest_video lv
JOIN dim_video dv ON lv.video_id = dv.video_id
WHERE lv.rn = 1
  AND dv.publish_datetime IS NOT NULL
GROUP BY DAYOFWEEK(dv.publish_datetime), DAYNAME(dv.publish_datetime)
ORDER BY DAYOFWEEK(dv.publish_datetime);

-- 20. Monthly category trends
WITH latest_video AS (
    SELECT
        country_code, video_id, category_id, trending_date, views,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending
),
monthly_category AS (
    SELECT
        DATE_FORMAT(lv.trending_date, '%Y-%m') AS trending_month,
        cat.category_name,
        COUNT(*) AS video_country_records,
        SUM(lv.views) AS total_views,
        ROUND(AVG(lv.views), 0) AS avg_views
    FROM latest_video lv
    JOIN dim_category cat
      ON lv.country_code = cat.country_code
     AND lv.category_id = cat.category_id
    WHERE lv.rn = 1
    GROUP BY DATE_FORMAT(lv.trending_date, '%Y-%m'), cat.category_name
)
SELECT
    trending_month, category_name, video_country_records, total_views, avg_views
FROM monthly_category
ORDER BY trending_month, total_views DESC;

-- 21. Leading category in each country
WITH latest_video AS (
    SELECT
        country_code, video_id, category_id, views,
        ROW_NUMBER() OVER (
            PARTITION BY country_code, video_id
            ORDER BY trending_date DESC
        ) AS rn
    FROM fact_video_trending
),
category_country AS (
    SELECT
        dc.country_name,
        cat.category_name,
        COUNT(*) AS video_country_records,
        SUM(lv.views) AS total_views,
        ROUND(AVG(lv.views), 0) AS avg_views
    FROM latest_video lv
    JOIN dim_country dc ON lv.country_code = dc.country_code
    JOIN dim_category cat
      ON lv.country_code = cat.country_code
     AND lv.category_id = cat.category_id
    WHERE lv.rn = 1
    GROUP BY dc.country_name, cat.category_name
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY country_name
            ORDER BY total_views DESC
        ) AS category_rank
    FROM category_country
)
SELECT country_name, category_name, video_country_records, total_views, avg_views
FROM ranked
WHERE category_rank = 1
ORDER BY total_views DESC;
