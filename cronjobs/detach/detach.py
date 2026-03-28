import psycopg
from dotenv import load_dotenv
import os
import datetime as dt

RETENTION_PERIOD=dt.timedelta(days=365)
CONDITION="WHERE attachment IS NOT NULL AND updated_at < %s;"

if __name__ == "__main__":
    today = dt.datetime.today()
    print(f"Running on {today}")

    load_dotenv()
    URL = os.getenv("DATABASE_URL")
    if not URL:
        print("No connection URL found.")
        exit(1)
    OUTPUT = os.getenv("OUTPUT_LOCATION")
    if not OUTPUT:
        print("'OUTPUT_LOCATION' is required.")
        exit(1)

    with psycopg.connect(conninfo=URL) as conn:
        try:
            with conn.cursor() as cur, open(OUTPUT, mode="w", encoding="utf-8") as fout:
                cur.execute(f'SELECT attachment FROM "VendorOrder" {CONDITION}', (today - RETENTION_PERIOD, ))
                count = 0
                for record in cur:
                    fout.write(f"{record[0]}\n")
                    count += 1
                # Edit attachment to NULL
                cur.execute(f'UPDATE "VendorOrder" SET attachment = NULL {CONDITION}', (today - RETENTION_PERIOD, ))

                print(f"Unlinked {count} outdated attachments. Scheduled them for deletion.")
        except FileNotFoundError:
            print("Unable to open targets.txt")
