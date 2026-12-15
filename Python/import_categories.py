
import csv
import getpass
from pathlib import Path

import mysql.connector

# -----------------------------------------
# 1. CONFIGURATION
# -----------------------------------------

DATA_FOLDER = Path(__file__).resolve().parent
DATABASE = "youtube_analytics"

COUNTRY_FILES = {
    "CA": "CA_category_id.csv",
    "DE": "DE_category_id.csv",
    "FR": "FR_category_id.csv",
    "GB": "GB_category_id.csv",
    "IN": "IN_category_id.csv",
    "JP": "JP_category_id.csv",
    "KR": "KR_category_id.csv",
    "MX": "MX_category_id.csv",
    "RU": "RU_category_id.csv",
    "US": "US_category_id.csv",
}

# -----------------------------------------
# 2. DATABASE CONNECTION
# -----------------------------------------

mysql_user = input("Enter MySQL username: ").strip()
mysql_password = getpass.getpass("Enter MySQL password: ")

connection = mysql.connector.connect(
    host="127.0.0.1",
    port=3306,
    user=mysql_user,
    password=mysql_password,
    database=DATABASE,
    charset="utf8mb4"
)

cursor = connection.cursor()

# -----------------------------------------
# 3. INSERT QUERY
# -----------------------------------------

insert_query = """
INSERT INTO dim_category
(country_code, category_id, category_name, assignable)
VALUES (%s, %s, %s, %s)
ON DUPLICATE KEY UPDATE
category_name = VALUES(category_name),
assignable = VALUES(assignable)
"""

# -----------------------------------------
# 4. LOAD CATEGORY FILES
# -----------------------------------------

total_inserted = 0

try:
    for country_code, filename in COUNTRY_FILES.items():

        file_path = DATA_FOLDER / filename

        if not file_path.exists():
            raise FileNotFoundError(f"File not found: {filename}")

        country_records = 0

        with open(
            file_path,
            "r",
            encoding="utf-8-sig",
            newline=""
        ) as file:

            reader = csv.DictReader(file)

            for row in reader:

                category_id = row["items__id"].strip()
                category_name = row[
                    "items__snippet__title"
                ].strip()

                assignable_value = row[
                    "items__snippet__assignable"
                ].strip().lower()

                if not category_id or not category_name:
                    continue

                assignable = (
                    1 if assignable_value == "true" else 0
                )

                cursor.execute(
                    insert_query,
                    (
                        country_code,
                        int(category_id),
                        category_name,
                        assignable
                    )
                )

                country_records += 1

        connection.commit()

        total_inserted += country_records

        print(
            f"{country_code}: {country_records} categories loaded"
        )

    print("--------------------------------")
    print(f"Total category rows processed: {total_inserted}")
    print("Category loading completed successfully!")

except Exception as error:
    connection.rollback()
    print("Error:", error)

finally:
    cursor.close()
    connection.close()
