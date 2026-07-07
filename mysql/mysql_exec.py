#!/usr/bin/env python3
"""MySQL command executor using pymysql. Provides a CLI interface for database queries."""

import argparse
import json
import sys

import pymysql


def create_connection(host, user, password=None, port=3306, db=None, timeout=10):
    return pymysql.connect(
        host=host,
        user=user,
        password=password or "",
        port=port,
        database=db,
        charset="utf8mb4",
        connect_timeout=timeout,
        read_timeout=300,
        write_timeout=300,
        cursorclass=pymysql.cursors.Cursor,
    )


def execute_sql(conn, sql):
    with conn.cursor() as cursor:
        cursor.execute(sql)
        if cursor.description:
            columns = [desc[0] for desc in cursor.description]
            rows = cursor.fetchall()
            # Convert non-serializable types to strings
            clean_rows = []
            for row in rows:
                clean_row = []
                for val in row:
                    if isinstance(val, (bytes, bytearray)):
                        clean_row.append(val.decode("utf-8", errors="replace"))
                    elif isinstance(val, (int, float, str, bool)) or val is None:
                        clean_row.append(val)
                    else:
                        clean_row.append(str(val))
                clean_rows.append(clean_row)
            return {"columns": columns, "rows": clean_rows, "affected": cursor.rowcount, "error": None}
        else:
            conn.commit()
            return {"columns": [], "rows": [], "affected": cursor.rowcount, "error": None}


def main():
    parser = argparse.ArgumentParser(description="MySQL command executor")
    parser.add_argument("--host", required=True)
    parser.add_argument("--user", required=True)
    parser.add_argument("--password", default="")
    parser.add_argument("--port", type=int, default=3306)
    parser.add_argument("--db", default=None)
    parser.add_argument("--timeout", type=int, default=10)
    parser.add_argument("--sql", default=None)
    parser.add_argument("--databases", action="store_true")
    parser.add_argument("--tables", action="store_true")
    parser.add_argument("--describe", default=None, metavar="TABLE")
    args = parser.parse_args()

    try:
        conn = create_connection(
            host=args.host,
            user=args.user,
            password=args.password,
            port=args.port,
            db=args.db,
            timeout=args.timeout,
        )
    except Exception as e:
        print(json.dumps({"columns": [], "rows": [], "affected": 0, "error": f"Connection failed: {e}"}))
        sys.exit(1)

    try:
        if args.databases:
            result = execute_sql(conn, "SHOW DATABASES")
        elif args.tables:
            if not args.db:
                result = {"columns": [], "rows": [], "affected": 0, "error": "No database specified. Use --db <name>."}
            else:
                result = execute_sql(conn, "SHOW TABLES")
        elif args.describe:
            if not args.db:
                result = {"columns": [], "rows": [], "affected": 0, "error": "No database specified. Use --db <name>."}
            else:
                result = execute_sql(conn, f"DESCRIBE `{args.describe}`")
        elif args.sql:
            result = execute_sql(conn, args.sql)
        else:
            result = {"columns": [], "rows": [], "affected": 0, "error": "No action specified. Use --sql, --databases, --tables, or --describe."}

        print(json.dumps(result, ensure_ascii=False, default=str))
    except Exception as e:
        print(json.dumps({"columns": [], "rows": [], "affected": 0, "error": str(e)}))
        sys.exit(1)
    finally:
        conn.close()


if __name__ == "__main__":
    main()
