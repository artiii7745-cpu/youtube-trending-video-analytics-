
import csv
import getpass
from pathlib import Path

import mysql.connector

# --------------------------------------------------
# 1. CONFIGURATION
# --------------------------------------------------

DATA_FOLDER = Path(__file__).resolve().parent
DATABASE = "youtube_analytics"
BATCH_SIZE = 1000

COUNTRIES = {
    "CA": "stg_ca_videos",
    "DE": "stg_de_videos",
    "FR": "stg_fr_videos",
    "GB": "stg_gb_videos",
    "IN": "stg_in_videos",
    "JP": "stg_jp_videos",
    "KR": "stg_kr_videos",
    "MX": "stg_mx_videos",
    "RU": "stg_ru_videos",
    "US": "stg_us_videos"
}

COLUMNS = [
    "video_id",
    "trending_date",
    "title",
    "channel_title",
    "category_id",
    "publish_time",
    "tags",
    "views",
    "likes",
    "dislikes",
    "comment_count",
    "thumbnail_link",
    "comments_disabled",
    "ratings_disabled",
    "video_error_or_removed",
    "description"
]

NUMERIC_COLUMNS = {
    "category_id",
    "views",
    "likes",
    "dislikes",
    "comment_count"
}

BOOLEAN_COLUMNS = {
    "comments_disabled",
    "ratings_disabled",
    "video_error_or_removed"
}


# --------------------------------------------------
# 2. DATA CONVERSION
# --------------------------------------------------

def convert_value(column, value):

    value = value.strip() if value is not None else ""

    if value == "":
        return None

    if column in NUMERIC_COLUMNS:
        return int(value)

    if column in BOOLEAN_COLUMNS:

        normalized = value.lower()

        if normalized in ("true", "1"):
            return 1

        elif normalized in ("false", "0"):
            return 0

        raise ValueError(
            f"Invalid Boolean value in {column}: {value}"
        )

    return value


# --------------------------------------------------
# 3. DATABASE CONNECTION
# --------------------------------------------------

print("\nYOUTUBE TRENDING DATA - ETL IMPORT")
print("-----------------------------------")

mysql_user = input("Enter your MySQL username: ").strip()

mysql_password = getpass.getpass(
    "Enter your MySQL password: "
)

connection = mysql.connector.connect(
    host="127.0.0.1",
    port=3306,
    user=mysql_user,
    password=mysql_password,
    database=DATABASE,
    charset="utf8mb4"
)

cursor = connection.cursor()

print("\nConnected to MySQL successfully!")


# --------------------------------------------------
# 4. IMPORT FUNCTION
# --------------------------------------------------

def import_country(country_code, table_name):

    filename = f"{country_code}videos.csv"
    file_path = DATA_FOLDER / filename

    if not file_path.exists():
        raise FileNotFoundError(
            f"Missing file: {filename}"
        )

    placeholders = ", ".join(
        ["%s"] * len(COLUMNS)
    )

    column_names = ", ".join(
        f"`{col}`" for col in COLUMNS
    )

    insert_query = f"""
        INSERT INTO `{table_name}` ({column_names})
        VALUES ({placeholders})
    """

    print(f"\nImporting {filename}...")

    total_records = 0
    batch = []

    try:

        # Clear the current staging table.
        # DELETE and INSERT are committed together.

        cursor.execute(
            f"DELETE FROM `{table_name}`"
        )

        with open(
            file_path,
            "r",
            encoding="utf-8-sig",
            errors="replace",
            newline=""
        ) as csv_file:

            reader = csv.DictReader(csv_file)

            if reader.fieldnames != COLUMNS:

                raise ValueError(
                    f"Unexpected CSV headers in {filename}.\n"
                    f"Found: {reader.fieldnames}"
                )

            for row in reader:

                converted_row = tuple(
                    convert_value(col, row[col])
                    for col in COLUMNS
                )

                batch.append(converted_row)

                if len(batch) >= BATCH_SIZE:

                    cursor.executemany(
                        insert_query,
                        batch
                    )

                    total_records += len(batch)
                    batch.clear()

            if batch:

                cursor.executemany(
                    insert_query,
                    batch
                )

                total_records += len(batch)

        connection.commit()

        print(
            f"SUCCESS: {country_code} | "
            f"{total_records:,} records imported"
        )

        return total_records

    except Exception:

        connection.rollback()
        raise


# --------------------------------------------------
# 5. RUN ALL COUNTRY IMPORTS
# --------------------------------------------------

try:

    total_imported = 0

    for country, table in COUNTRIES.items():

        count = import_country(country, table)

        total_imported += count

    print("\n-----------------------------------")
    print("IMPORT COMPLETED SUCCESSFULLY")
    print(
        f"Total records imported: "
        f"{total_imported:,}"
    )
    print("-----------------------------------")

    # DATABASE VALIDATION

    print("\nDATABASE VALIDATION")

    for country, table in COUNTRIES.items():

        cursor.execute(
            f"SELECT COUNT(*) FROM `{table}`"
        )

        database_count = cursor.fetchone()[0]

        print(
            f"{country}: {database_count:,} records"
        )

except Exception as error:

    print("\nIMPORT FAILED")
    print("Error:", error)

    print(
        "The current country's transaction was rolled back. "
        "Correct the issue and rerun the script."
    )

finally:

    cursor.close()
    connection.close()

    print("\nMySQL connection closed.")
