-- Synthetic demo data only. Orders keep only an e-mail (data minimisation).
CREATE TABLE IF NOT EXISTS products (
    id    SERIAL PRIMARY KEY,
    name  TEXT NOT NULL,
    price NUMERIC(10, 2) NOT NULL CHECK (price >= 0)
);
CREATE TABLE IF NOT EXISTS orders (
    id         SERIAL PRIMARY KEY,
    email      TEXT NOT NULL,
    product_id INT  NOT NULL REFERENCES products (id),
    quantity   INT  NOT NULL DEFAULT 1 CHECK (quantity BETWEEN 1 AND 100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO products (name, price) VALUES
    ('Demo T-Shirt', 19.99),
    ('Demo Mug', 9.50),
    ('Demo Notebook', 4.25);
INSERT INTO orders (email, product_id, quantity) VALUES
    ('customer1@example.com', 1, 2),
    ('customer2@example.com', 3, 1);
