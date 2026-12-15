-- YouTube Trending Video Analytics
-- Flattened latest-snapshot export used for Power BI.
-- Reconstructed from the confirmed export query and column names.
-- Database: youtube_analytics | MySQL 8.0
USE youtube_analytics;

SELECT
    v.country_code,
    c.country_name,
    v.video_id,
    dv.title,
    v.channel_key,
    ch.channel_title,
    v.category_id,
    cat.category_name,
    v.trending_date,
    v.views,
    v.likes,
    v.dislikes,
    v.comment_count,
    v.comments_disabled,
    v.ratings_disabled,
    v.video_error_or_removed,
    dv.publish_datetime
FROM vw_latest_video_country v
JOIN dim_country c
    ON v.country_code = c.country_code
JOIN dim_video dv
    ON v.video_id = dv.video_id
JOIN dim_channel ch
    ON v.channel_key = ch.channel_key
JOIN dim_category cat
    ON v.country_code = cat.country_code
   AND v.category_id = cat.category_id;

-- Confirmed joined export row count: 207,143.
