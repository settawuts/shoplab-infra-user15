"""ShopLab Backoffice: แสดงรายการ Orders จาก PostgreSQL (ใช้แค่ stdlib + psycopg2)."""
import html
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import psycopg2

DSN = dict(host=os.environ["DB_HOST"], dbname=os.environ["DB_NAME"],
           user=os.environ["DB_USER"], password=os.environ["DB_PASSWORD"], connect_timeout=3)
STUDENT = os.environ.get("STUDENT_ID", "s??")


def query(sql):
    with psycopg2.connect(**DSN) as conn, conn.cursor() as cur:
        cur.execute(sql)
        return cur.fetchall()


class Handler(BaseHTTPRequestHandler):
    def _send(self, code, body, ctype="text/html; charset=utf-8"):
        data = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/healthz":
            try:
                query("SELECT 1")
                return self._send(200, "app=ok db=ok\n", "text/plain")
            except Exception as exc:  # noqa: BLE001
                return self._send(503, f"app=ok db=error {exc}\n", "text/plain")
        try:
            rows = query("SELECT id, customer, item, amount, status FROM orders ORDER BY id")
        except Exception as exc:  # noqa: BLE001
            return self._send(503, f"<h1>Database error</h1><pre>{html.escape(str(exc))}</pre>")
        trs = "".join("<tr>" + "".join(f"<td>{html.escape(str(c))}</td>" for c in r) + "</tr>" for r in rows)
        page = (f"<!doctype html><meta charset=utf-8><title>ShopLab Backoffice</title>"
                f"<style>body{{font-family:sans-serif;margin:2rem}}h1{{color:#cc2f36}}td,th{{padding:.3rem .6rem}}</style>"
                f"<h1>ShopLab Backoffice · {html.escape(STUDENT)}</h1>"
                f"<table><tr><th>id</th><th>customer</th><th>item</th><th>amount</th><th>status</th></tr>{trs}</table>")
        return self._send(200, page)

    def log_message(self, fmt, *args):
        print(fmt % args, flush=True)


if __name__ == "__main__":
    ThreadingHTTPServer(("127.0.0.1", int(os.environ.get("PORT", "8000"))), Handler).serve_forever()
