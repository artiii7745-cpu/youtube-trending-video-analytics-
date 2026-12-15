
import mysql.connector
from mysql.connector import Error
import getpass
import sys

# -----------------------------------
# DATABASE CONFIGURATION
# -----------------------------------

DATABASE = "youtube_analytics"
BATCH_SIZE = 1000

print("YouTube Analytics - dim_video ETL")
print("----------------------------------")

mysql_user = input("Enter MySQL username: ").strip()
mysql_password = getpass.getpass("Enter MySQL password: ")

connection = None

try:
    connection = mysql.connector.connect(
        host="127.0.0.1",
        port=3306,
        user=mysql_user,
        password=mysql_password,
        database=DATABASE,
        charset="utf8mb4"
    )

    print("\nMySQL connected successfully.")

    # -----------------------------------
    # STEP 1: READ SOURCE DATA
    # -----------------------------------

    cursor = connection.cursor(buffered=False)

    source_query = """
        SELECT
            video_id,
            title,
            channel_title,
            publish_datetime,
            tags,
            thumbnail_link,
            description
        FROM analytics_video_trending_dedup
        WHERE video_id IS NOT NULL
          AND video_id <> ''
    """

    print("\nReading source records...")

    cursor.execute(source_query)

    best_records = {}
    total_read = 0

    while True:

        rows = cursor.fetchmany(5000)

        if not rows:
            break

        for row in rows:

            video_id = row[0]

            # Count populated metadata fields
            completeness = sum(
                value is not None and value != ""
                for value in row[1:]
            )

            # Keep the most complete record
            if (
                video_id not in best_records
                or completeness > best_records[video_id][0]
            ):
                best_records[video_id] = (completeness, row)

            total_read += 1

        if total_read % 50000 == 0:
            print(f"Source records read: {total_read:,}")

    cursor.close()

    print("\nSource reading completed.")
    print(f"Total source records read: {total_read:,}")
    print(f"Unique videos identified: {len(best_records):,}")

    # -----------------------------------
    # STEP 2: PREPARE INSERTION
    # -----------------------------------

    insert_query = """
        INSERT INTO dim_video (
            video_id,
            title,
            channel_title,
            publish_datetime,
            tags,
            thumbnail_link,
            description
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s)

        ON DUPLICATE KEY UPDATE
            title = VALUES(title),
            channel_title = VALUES(channel_title),
            publish_datetime = VALUES(publish_datetime),
            tags = VALUES(tags),
            thumbnail_link = VALUES(thumbnail_link),
            description = VALUES(description)
    """

    records = [
        item[1] for item in best_records.values()
    ]

    total_to_insert = len(records)

    print("\nStarting batch insertion...")

    # -----------------------------------
    # STEP 3: INSERT IN BATCHES
    # -----------------------------------

    insert_cursor = connection.cursor()

    for start in range(0, total_to_insert, BATCH_SIZE):

        batch = records[start:start + BATCH_SIZE]

        insert_cursor.executemany(
            insert_query,
            batch
        )

        connection.commit()

        completed = min(start + BATCH_SIZE, total_to_insert)

        print(
            f"Inserted/updated: {completed:,} "
            f"of {total_to_insert:,}"
        )

    insert_cursor.close()

    # -----------------------------------
    # STEP 4: VERIFY
    # -----------------------------------

    verify_cursor = connection.cursor()

    verify_cursor.execute(
        "SELECT COUNT(*) FROM dim_video"
    )

    final_count = verify_cursor.fetchone()[0]

    print("\n----------------------------------")
    print("ETL PROCESS COMPLETED")
    print("----------------------------------")
    print(f"Source records read: {total_read:,}")
    print(f"Unique videos: {total_to_insert:,}")
    print(f"Records in dim_video: {final_count:,}")

    verify_cursor.close()

except Error as e:

    if connection and connection.is_connected():
        connection.rollback()

    print("\nMySQL Error:", e)
    print("Any previously committed batches remain saved.")
    print("You can rerun the script safely.")

except Exception as e:

    print("\nUnexpected error:", e)

finally:

    if connection and connection.is_connected():
        connection.close()
        print("\nMySQL connection closed.")
