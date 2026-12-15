
import getpass
import mysql.connector

username = input("MySQL username: ").strip()
password = getpass.getpass("MySQL password:")

try:
    connection = mysql.connector.connect(
        host="localhost",
        user=username,
        password=password,
        database="youtube_analytics"
    )

    print("\nSUCCESS! Connected to MySQL.")

    cursor = connection.cursor()
    cursor.execute("SHOW TABLES")

    print("\nAvailable tables:")
    for table in cursor.fetchall():
        print(table[0])

    cursor.close()
    connection.close()

except mysql.connector.Error as error:
    print("\nCONNECTION FAILED:", error)
