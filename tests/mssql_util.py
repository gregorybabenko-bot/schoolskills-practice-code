"""Подключение к MS SQL Server для тестов кейсов 3 и 4.
Параметры берутся из переменных окружения; без сервера тесты помечаются SKIPPED."""
import os, re

HOST = os.environ.get("MSSQL_HOST", "localhost")
USER = os.environ.get("MSSQL_USER", "sa")
PASSWORD = os.environ.get("MSSQL_PASSWORD", "")


def connect(database="master", user=None, password=None):
    import pymssql
    return pymssql.connect(server=HOST, user=user or USER, password=password or PASSWORD,
                           database=database, autocommit=True, login_timeout=5)


def server_available():
    try:
        connect().close()
        return True
    except Exception:
        return False


def run_script(path):
    """Выполняет .sql-файл, разделяя пакеты по строкам GO (как sqlcmd/SSMS)."""
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    conn = connect()
    cur = conn.cursor()
    for batch in re.split(r"^\s*GO\s*$", text, flags=re.M | re.I):
        if batch.strip():
            cur.execute(batch)
    conn.close()


def drop_database(name):
    conn = connect()
    conn.cursor().execute(
        f"IF DB_ID(N'{name}') IS NOT NULL BEGIN "
        f"ALTER DATABASE [{name}] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [{name}]; END")
    conn.close()
