import os
import psycopg
from dotenv import load_dotenv

load_dotenv(override=True)

def get_conn():
    return psycopg.connect(
        host=os.getenv("DB_HOST"),
        port=os.getenv("DB_PORT"),
        dbname=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
    )

if __name__ == "__main__":
    with get_conn() as conn:
        n = conn.execute("SELECT COUNT(*) FROM denimflow.operations").fetchone()[0]
        print(f"Connected. Operations in DB: {n}")