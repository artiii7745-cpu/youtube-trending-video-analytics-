# YouTube Trending Video Analytics — SQL Reference

**Database:** `youtube_analytics`  
**SQL dialect:** MySQL 8.0  
**Dataset period:** 2017-11-14 to 2018-06-14  
**Countries:** CA, DE, FR, GB, IN, JP, KR, MX, RU, US

## Important provenance note

These SQL files are a **reconstructed project reference** based on retained project discussions, confirmed table/column names, and recorded query outputs. They are not a verbatim export of the user's original MySQL Workbench query history. The original query tabs were not saved as `.sql` files.

The 21 analytical stages are preserved from the recovered reference file. Validation, latest-view, and Power BI export scripts are reconstructed from the confirmed project schema and query logic. Review each script against the live database before running it.

## Files

- `01_data_validation_checks.sql` — fact-table counts, intended grain duplicate check, dimension mapping checks, country distribution.
- `02_latest_video_country_view.sql` — creates `vw_latest_video_country` using `ROW_NUMBER()` partitioned by country and video.
- `03_analytical_queries_stages_01_to_21.sql` — 21 analytical query stages.
- `04_powerbi_export.sql` — flattened latest-snapshot query used for Power BI.

## Confirmed project structure and validation results

- `fact_video_trending`: 360,585 records.
- Intended fact grain: `(country_code, video_id, trending_date)`.
- Duplicate groups at that grain: 0.
- `dim_country`: 10 rows.
- `dim_category`: 320 rows.
- `dim_video`: 184,286 unique video IDs.
- `dim_channel`: 37,457 channel-title records.
- Missing country/category/video/channel dimension mappings after correction: 0.
- `vw_latest_video_country`: 207,143 records.

## Analytical cautions

1. The raw fact table contains repeated historical snapshots. Do not sum `views`, `likes`, or `comment_count` across all dates and describe the result as unique lifetime totals.
2. The latest-snapshot view keeps one record per `(country_code, video_id)`.
3. A global video can appear in multiple countries: 207,143 latest video-country rows versus 184,286 global unique video IDs.
4. Category joins must use both `country_code` and `category_id`, because category IDs are country-specific.
5. Engagement rate is a project proxy: `(likes + comment_count) / views * 100`. It is not an official YouTube Analytics metric.
6. Monthly sums from historical snapshots are sums of cumulative snapshot values, not newly generated monthly views.
7. Channel title is used as the available channel identifier in this dataset; it is not a verified YouTube channel ID.

## Suggested execution order

1. Run `01_data_validation_checks.sql` after the model tables exist.
2. Run `02_latest_video_country_view.sql`.
3. Run individual queries in `03_analytical_queries_stages_01_to_21.sql` as needed.
4. Run `04_powerbi_export.sql` to retrieve the flattened Power BI dataset.

These scripts assume the tables already exist. They intentionally do not invent original `CREATE TABLE`, CSV import, or data-cleaning statements that were not recovered.
