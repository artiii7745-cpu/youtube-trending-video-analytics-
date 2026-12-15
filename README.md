# YouTube Trending Video Analytics
### End-to-End Data Analytics Project | Python • MySQL • Power BI

## Project Overview

This project analyzes historical YouTube trending video data across **10 countries** to understand video performance, audience engagement, category trends, and channel-level performance.

The project follows an end-to-end analytics workflow, covering raw data ingestion, data cleaning, transformation, deduplication, relational database design, SQL-based analysis, and interactive Power BI dashboard development.

The objective is to transform raw video-level records into meaningful business insights that help identify content performance patterns and differences across geographical markets.

## Business Objectives

- Analyze video performance across 10 countries.
- Identify popular content categories and high-performing channels.
- Compare views and engagement patterns across countries.
- Examine video trending duration and performance over time.
- Identify videos with high engagement and view growth.
- Build interactive dashboards to communicate analytical findings.

## Technology Stack

| Technology | Application |
|---|---|
| Python | Data ingestion, batch processing and database loading |
| MySQL 8.0 | Data cleaning, transformation, relational modelling and SQL analysis |
| Power BI | Interactive dashboards and data visualization |
| Excel / CSV | Dataset inspection and data exchange |
| Git & GitHub | Version control and project documentation |

## Dataset Description

The project uses the historical **YouTube Trending Video Statistics** dataset, containing video trending records and category metadata for 10 countries.

**Countries covered:** Canada, Germany, France, Great Britain, India, Japan, South Korea, Mexico, Russia and the United States.

**Dataset period:** November 2017 – June 2018.

### Dataset contents

- Video ID and title
- Channel title
- Category ID
- Trending date
- Publication timestamp
- Views, likes, dislikes and comments
- Video status indicators
- Tags, thumbnails and descriptions
- Category metadata in JSON format

## Project Workflow

### 1. Data Collection and Ingestion
- Organized the 10 country-level CSV datasets and category JSON files.
- Inspected source data and handled encoding inconsistencies.
- Used Python and MySQL Connector for batch data ingestion.

### 2. Data Cleaning and Transformation
- Consolidated country-level records into a unified staging table.
- Converted trending dates into SQL DATE values.
- Parsed publication timestamps into DATETIME values.
- Handled missing and inconsistent values.
- Applied duplicate detection using country, video ID and trending date.

### 3. Database Design

Designed a relational analytical model using dimension and fact tables.

**Fact table**
- `fact_video_trending`

**Dimension tables**
- `dim_country`
- `dim_video`
- `dim_channel`
- `dim_category`

The fact table stores video performance observations at the country-video-date level, with relationships to the relevant dimensions.

### 4. SQL Analysis
Performed analytical queries covering:

- Overall dataset validation
- Country-level performance
- Category-level performance
- Channel rankings
- Video performance
- Engagement analysis
- Trending duration
- Monthly and weekday trends
- Cross-country comparisons

The SQL scripts are available in the [`sql/`](sql/) folder.

### 5. Power BI Dashboard Development

Developed four interactive report pages:

1. **Executive Overview** – Overall performance indicators and key trends.
2. **Country & Category Analysis** – Geographical comparisons and category performance.
3. **Channel Performance Analysis** – Channel rankings and performance comparisons.
4. **Video Performance Analysis** – Video-level views, engagement and performance.

The Power BI report is available as [`youtube_analytics_report.pbix`](youtube_analytics_report.pbix).

## Key Project Metrics

| Metric | Result |
|---|---:|
| Total fact records | 360,585 |
| Unique global video IDs | 184,286 |
| Unique channel titles | 37,457 |
| Countries covered | 10 |
| Category mappings | 320 |
| Latest country-video records | 207,143 |
| Missing dimension mappings after validation | 0 |

## Selected Analytical Findings

- Music and Entertainment were the leading categories by latest observed views.
- Canada recorded approximately 20.41 billion latest-snapshot views.
- Russia recorded the highest country-level engagement proxy at approximately 5.46%.
- Friday had the highest average views per observed trending record.
- Marvel Entertainment was among the leading channels by total latest-snapshot views.
- Entertainment led category performance in seven of the ten countries.

These findings describe the historical dataset and should not be interpreted as current YouTube platform trends.

## Repository Structure

```text
YouTube_Trending_Video_Analytics/
│
├── Python/
│   ├── check_encoding.py
│   ├── dim_channel_insert.py
│   ├── dim_video_insert.py
│   ├── import_categories.py
│   ├── import_youtube_data.py
│   ├── insert_fact_table.py
│   ├── update_missing_channels.py
│   └── test.py
│
├── raw/
│   ├── Country datasets/
│   └── Category json/
│
├── processed/
│   ├── Category CSV files
│   └── youtube_latest_video_country.csv
│
├── sql/
│   ├── 01_data_validation_checks.sql
│   ├── 02_latest_video_country_view.sql
│   ├── 03_analytical_queries_stages_01_to_21.sql
│   ├── 04_powerbi_export.sql
│   ├── 05_data_cleaning_and_deduplication.sql
│   ├── 06_fact_video_trending_structure_and_validation.sql
│   └── 07_fact_video_trending_ddl_reference.sql
│
├── youtube_analytics_report.pbix
├── README.md
└── README_SQL.md
```

## How to Explore the Project

1. Review the raw datasets in `raw/`.
2. Explore the Python ingestion and processing scripts in `Python/`.
3. Review the SQL validation, cleaning and analytical queries in `sql/`.
4. Explore the processed analytical dataset in `processed/`.
5. Download and open the Power BI report to explore the four dashboard pages.

## Important Data Considerations

- The dataset represents historical observations from 2017–2018, not live YouTube data.
- Views, likes and comments are cumulative snapshots. Summing them across trending dates does not represent unique lifetime totals.
- The latest video-country dataset selects the latest available observation for each country-video combination.
- A video appearing in multiple countries is counted once per country in country-level analysis.
- Engagement rate is calculated as `(Likes + Comments) / Views × 100`. It is an analytical proxy, not YouTube's official engagement metric.
- Channel titles are used as channel display names; they are not verified channel IDs.
- The dataset does not contain impressions, click-through rate or watch-time information.

## Project Outcome

This project demonstrates an end-to-end analytics workflow combining Python-based data processing, MySQL database development, SQL analytics and Power BI visualization.

It showcases practical skills in data preparation, relational data modelling, analytical querying, KPI development and business insight communication.

---

**Author:** Arti Takle  
**Project:** YouTube Trending Video Analytics  
**Tools:** Python | MySQL | Power BI | GitHub
