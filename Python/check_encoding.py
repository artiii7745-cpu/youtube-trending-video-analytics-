
from pathlib import Path

files = [
    "CAvideos.csv",
    "DEvideos.csv",
    "FRvideos.csv",
    "GBvideos.csv",
    "INvideos.csv",
    "JPvideos.csv",
    "KRvideos.csv",
    "MXvideos.csv",
    "RUvideos.csv",
    "USvideos.csv"
]

for filename in files:
    data = Path(filename).read_bytes()

    try:
        data.decode("utf-8-sig")
        print(f"{filename}: VALID UTF-8")

    except UnicodeDecodeError as e:
        row = data[:e.start].count(b"\n") + 1
        print(f"{filename}: ERROR at row {row}, byte {e.start}")
