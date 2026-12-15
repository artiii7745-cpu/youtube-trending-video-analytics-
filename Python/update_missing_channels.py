
import getpass
import mysql.connector

config = {
    "host": "127.0.0.1",
    "port": 3306,
    "user": input("MySQL username: ").strip(),
    "password": getpass.getpass("MySQL password: "),
    "database": "youtube_analytics",
    "charset": "utf8mb4"
}

connection = None

try:
    connection = mysql.connector.connect(**config)

    read_cursor = connection.cursor()
    update_cursor = connection.cursor()

    print("Connected to MySQL.")

    # Find only fact records with missing channel keys
    read_cursor.execute("""
        SELECT
            f.fact_id,
            ch.channel_key
        FROM fact_video_trending f
        INNER JOIN analytics_video_trending_dedup a
            ON a.country_code = f.country_code
            AND a.video_id = f.video_id
            AND a.trending_date_clean = f.trending_date
        INNER JOIN dim_channel ch
            ON ch.channel_title = a.channel_title
        WHERE f.channel_key IS NULL
    """)

    records = read_cursor.fetchall()

    print(f"Records to update: {len(records)}")

    update_query = """
        UPDATE fact_video_trending
        SET channel_key = %s
        WHERE fact_id = %s
          AND channel_key IS NULL
    """

    batch_size = 100

    for start in range(0, len(records), batch_size):
        batch = records[start:start + batch_size]

        values = [
            (channel_key, fact_id)
            for fact_id, channel_key in batch
        ]

        update_cursor.executemany(update_query, values)
        connection.commit()

        print(f"Updated {start + len(batch)} records.")

    print("Channel mapping update completed!")

except Exception as error:
    if connection and connection.is_connected():
        connection.rollback()

    print("Error:", error)

finally:
    if connection and connection.is_connected():
        connection.close()

    print("Connection closed.")
