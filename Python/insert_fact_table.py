
import getpass
import mysql.connector

DATABASE = "youtube_analytics"
BATCH_SIZE = 1000

# Enter your MySQL credentials
mysql_user = input("MySQL username: ").strip()
mysql_password = getpass.getpass("MySQL password: ")

config = {
    "host": "127.0.0.1",
    "port": 3306,
    "user": mysql_user,
    "password": mysql_password,
    "database": DATABASE,
    "charset": "utf8mb4"
}

source_conn = None
target_conn = None

select_query = """
SELECT
    a.country_code,
    a.video_id,
    ch.channel_key,
    a.category_id,
    a.trending_date_clean,
    a.views,
    a.likes,
    a.dislikes,
    a.comment_count,
    a.comments_disabled,
    a.ratings_disabled,
    a.video_error_or_removed
FROM analytics_video_trending_dedup a
INNER JOIN dim_country dc
    ON dc.country_code = a.country_code
INNER JOIN dim_video dv
    ON dv.video_id = a.video_id
INNER JOIN dim_category cat
    ON cat.country_code = a.country_code
    AND cat.category_id = a.category_id
LEFT JOIN dim_channel ch
    ON ch.channel_title = a.channel_title
"""

insert_query = """
INSERT INTO fact_video_trending (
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
)
VALUES (
    %s, %s, %s, %s, %s, %s,
    %s, %s, %s, %s, %s, %s
)
ON DUPLICATE KEY UPDATE
    channel_key = VALUES(channel_key),
    views = VALUES(views),
    likes = VALUES(likes),
    dislikes = VALUES(dislikes),
    comment_count = VALUES(comment_count),
    comments_disabled = VALUES(comments_disabled),
    ratings_disabled = VALUES(ratings_disabled),
    video_error_or_removed = VALUES(video_error_or_removed)
"""

try:
    # Separate connections allow us to stream source rows
    # while inserting batches into the fact table.
    source_conn = mysql.connector.connect(**config)
    target_conn = mysql.connector.connect(**config)

    source_cursor = source_conn.cursor(buffered=False)
    target_cursor = target_conn.cursor()

    print("Connected to MySQL successfully.")
    print("Reading source records...")

    source_cursor.execute(select_query)

    total_inserted = 0

    while True:
        rows = source_cursor.fetchmany(BATCH_SIZE)

        if not rows:
            break

        target_cursor.executemany(insert_query, rows)
        target_conn.commit()

        total_inserted += len(rows)

        print(f"Processed {total_inserted:,} records...")

    print("\nFact table loading completed!")
    print(f"Total records processed: {total_inserted:,}")

except mysql.connector.Error as error:
    if target_conn and target_conn.is_connected():
        target_conn.rollback()

    print("MySQL error:", error)

except Exception as error:
    print("Error:", error)

finally:
    if source_conn and source_conn.is_connected():
        source_conn.close()

    if target_conn and target_conn.is_connected():
        target_conn.close()

    print("Database connections closed.")
