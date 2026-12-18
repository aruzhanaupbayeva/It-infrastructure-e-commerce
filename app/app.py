"""TinyShop - a very small online shop API (synthetic data only).

Endpoints
  GET  /              small HTML storefront
  GET  /health        200 if the database answers, 503 otherwise
  GET  /products      list of products (public)
  POST /api/orders    create an order (public); stores only e-mail, product, quantity
  GET  /api/orders    list orders (needs header X-Admin-Token)
  GET  /metrics       Prometheus metrics
All settings come from environment variables, never from the code.
"""
import hmac
import os
import re
import time

import psycopg2
from flask import Flask, Response, g, jsonify, request
from prometheus_client import (CONTENT_TYPE_LATEST, Counter, Histogram,
                               generate_latest)

app = Flask(__name__)

HTTP_REQUESTS = Counter("shop_http_requests_total", "HTTP requests",
                        ["method", "endpoint", "status"])
HTTP_LATENCY = Histogram("shop_http_request_duration_seconds",
                         "HTTP request duration in seconds", ["endpoint"])
ORDERS_CREATED = Counter("shop_orders_created_total", "Orders created")

EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")

PAGE = """<!doctype html><html lang="en"><meta charset="utf-8">
<title>TinyShop</title>
<body style="font-family:sans-serif;max-width:640px;margin:2em auto">
<h1>TinyShop</h1><p>Demo shop. Synthetic data only.</p>
<ul id="p"></ul>
<h3>Order</h3>
<form id="f">E-mail <input name="email" required>
Product id <input name="product_id" size="3" required>
Qty <input name="quantity" size="2" value="1">
<button>Order</button></form><p id="m"></p>
<script>
fetch('/products').then(r=>r.json()).then(a=>{p.innerHTML=a.map(
x=>'<li>#'+x.id+' '+x.name+' - '+x.price+'</li>').join('')});
f.onsubmit=async e=>{e.preventDefault();const d=Object.fromEntries(new FormData(f));
d.product_id=+d.product_id;d.quantity=+d.quantity;
const r=await fetch('/api/orders',{method:'POST',headers:{'Content-Type':'application/json'},
body:JSON.stringify(d)});m.textContent=r.status+' '+JSON.stringify(await r.json())};
</script></body></html>"""


def get_conn():
    return psycopg2.connect(
        host=os.environ.get("DB_HOST", "db"),
        dbname=os.environ["DB_NAME"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        connect_timeout=3,
    )


def query(sql, params=None):
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall()
    finally:
        conn.close()


@app.before_request
def start_timer():
    g.t0 = time.perf_counter()


@app.after_request
def record(resp):
    endpoint = request.url_rule.rule if request.url_rule else "unmatched"
    HTTP_REQUESTS.labels(request.method, endpoint, str(resp.status_code)).inc()
    HTTP_LATENCY.labels(endpoint).observe(time.perf_counter() - g.get("t0", time.perf_counter()))
    return resp


@app.get("/")
def index():
    return Response(PAGE, mimetype="text/html")


@app.get("/health")
def health():
    try:
        query("SELECT 1")
        return jsonify(status="ok", database="up")
    except Exception:
        return jsonify(status="error", database="down"), 503


@app.get("/products")
def products():
    rows = query("SELECT id, name, price FROM products ORDER BY id")
    return jsonify([{"id": r[0], "name": r[1], "price": float(r[2])} for r in rows])


@app.post("/api/orders")
def create_order():
    data = request.get_json(silent=True) or {}
    email = str(data.get("email", "")).strip()
    try:
        product_id = int(data["product_id"])
        quantity = int(data.get("quantity", 1))
    except (KeyError, TypeError, ValueError):
        return jsonify(error="product_id and quantity must be numbers"), 400
    if not EMAIL_RE.match(email) or len(email) > 120 or not 1 <= quantity <= 100:
        return jsonify(error="invalid e-mail or quantity"), 400
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute(
                "INSERT INTO orders (email, product_id, quantity) "
                "VALUES (%s, %s, %s) RETURNING id",
                (email, product_id, quantity),
            )
            new_id = cur.fetchone()[0]
        conn.commit()
    except psycopg2.Error:
        conn.rollback()
        return jsonify(error="could not create the order"), 400
    finally:
        conn.close()
    ORDERS_CREATED.inc()
    return jsonify(id=new_id), 201


@app.get("/api/orders")
def list_orders():
    token = os.environ.get("ADMIN_TOKEN", "")
    given = request.headers.get("X-Admin-Token", "")
    if not token or not hmac.compare_digest(token, given):
        return jsonify(error="unauthorized"), 401
    rows = query("SELECT id, email, product_id, quantity, created_at FROM orders ORDER BY id")
    return jsonify([{"id": r[0], "email": r[1], "product_id": r[2], "quantity": r[3],
                     "created_at": r[4].isoformat()} for r in rows])


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), mimetype=CONTENT_TYPE_LATEST)
