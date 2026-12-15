
import mysql.connector
import getpass

DATABASE = "youtube_analytics"
BATCH_SIZE = 1000

print("YouTube Analytics - dim_channel ETL")
print("-----------------------------------")

user = input("Enter MySQL username: ").strip()
password = getpass.getpass("Enter MySQL password: ")

connection = None

try:
    connection = mysql.connector.connect(
        host="127.0.0.1",
        port=3306,
        user=user,
        password=password,
        database=DATABASE,
        charset="utf8mb4"
    )

    print("\nMySQL connected successfully.")

    # STEP 1: Read channel names from dim_video
    read_cursor = connection.cursor(buffered=False)

    read_cursor.execute("""
        SELECT channel_title
        FROM dim_video
        WHERE channel_title IS NOT NULL
          AND channel_title <> ''
    """)

    unique_channels = set()
    total_read = 0

    print("\nReading channel names...")

    while True:
        rows = read_cursor.fetchmany(5000)

        if not rows:
            break

        for row in rows:
            unique_channels.add(row[0])
            total_read += 1

        if total_read % 50000 == 0:
            print(f"Records read: {total_read:,}")

    read_cursor.close()

    print(f"\nTotal records scanned: {total_read:,}")
    print(f"Unique channels identified: {len(unique_channels):,}")

    # STEP 2: Prepare channel records
    channels = [(name,) for name in unique_channels]

    insert_cursor = connection.cursor()

    insert_query = """
        INSERT IGNORE INTO dim_channel (channel_title)
        VALUES (%s)
    """

    # STEP 3: Insert in batches
    total_channels = len(channels)

    print("\nStarting batch insertion...")

    for start in range(0, total_channels, BATCH_SIZE):

        batch = channels[start:start + BATCH_SIZE]

        insert_cursor.executemany(insert_query, batch)
        connection.commit()

        completed = min(start + BATCH_SIZE, total_channels)

        print(
            f"Processed {completed:,} "
            f"of {total_channels:,} channels"
        )

    insert_cursor.close()

    # STEP 4: Verify
    verify_cursor = connection.cursor()

    verify_cursor.execute("""
        SELECT COUNT(*) FROM dim_channel
    """)

    final_count = verify_cursor.fetchone()[0]

    print("\n-----------------------------------")
    print("CHANNEL ETL COMPLETED")
    print("-----------------------------------")
    print(f"Unique channels identified: {total_channels:,}")
    print(f"Records in dim_channel: {final_count:,}")

    verify_cursor.close()

except Exception as error:

    if connection and connection.is_connected():
        connection.rollback()

    print("\nError:", error)
    print("Previously committed batches remain saved.")
    print("You can safely rerun the script.")

finally:

    if connection and connection.is_connected():
        connection.close()
        print("\nMySQL connection closed.")
