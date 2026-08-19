-- 0001_ecommerce_schema.sql
-- Purpose: align DB schema for a more complete ecommerce system.
-- Note: This migration is written to be "safe-ish" for existing data by
-- backfilling NULLs before applying NOT NULL / CHECK constraints.

BEGIN;

-- -----------------------------
-- Core: carts / cart_items
-- -----------------------------
CREATE TABLE IF NOT EXISTS public.carts (
  id         SERIAL PRIMARY KEY,
  user_id    INTEGER NULL REFERENCES public.users(id),
  status     VARCHAR(20) NOT NULL DEFAULT 'active',
  created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS carts_user_id_idx ON public.carts(user_id);

CREATE TABLE IF NOT EXISTS public.cart_items (
  id         SERIAL PRIMARY KEY,
  cart_id    INTEGER NOT NULL REFERENCES public.carts(id) ON DELETE CASCADE,
  product_id INTEGER NOT NULL REFERENCES public.products(id),
  quantity   INTEGER NOT NULL DEFAULT 1,
  unit_price NUMERIC(10,2) NOT NULL DEFAULT 0,
  created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT cart_items_quantity_check CHECK (quantity > 0),
  CONSTRAINT cart_items_unit_price_check CHECK (unit_price >= 0)
);

CREATE UNIQUE INDEX IF NOT EXISTS cart_items_cart_product_uniq
  ON public.cart_items(cart_id, product_id);
CREATE INDEX IF NOT EXISTS cart_items_product_id_idx ON public.cart_items(product_id);

-- -----------------------------
-- Addresses
-- -----------------------------
CREATE TABLE IF NOT EXISTS public.addresses (
  id           SERIAL PRIMARY KEY,
  user_id      INTEGER NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  full_name    VARCHAR(200) NOT NULL,
  phone        VARCHAR(30) NOT NULL,
  line1        VARCHAR(255) NOT NULL,
  line2        VARCHAR(255),
  ward         VARCHAR(100),
  district     VARCHAR(100),
  province     VARCHAR(100),
  country      VARCHAR(2) NOT NULL DEFAULT 'VN',
  postal_code  VARCHAR(20),
  is_default   BOOLEAN NOT NULL DEFAULT FALSE,
  created_at   TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS addresses_user_id_idx ON public.addresses(user_id);

-- -----------------------------
-- Payments
-- -----------------------------
CREATE TABLE IF NOT EXISTS public.payments (
  id            SERIAL PRIMARY KEY,
  order_id      INTEGER NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  provider      VARCHAR(50) NOT NULL,
  amount        NUMERIC(10,2) NOT NULL DEFAULT 0,
  currency      VARCHAR(10) NOT NULL DEFAULT 'VND',
  status        VARCHAR(30) NOT NULL DEFAULT 'pending',
  provider_ref  VARCHAR(200),
  payload_json  JSONB,
  created_at    TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
  paid_at       TIMESTAMP WITHOUT TIME ZONE
);

CREATE INDEX IF NOT EXISTS payments_order_id_idx ON public.payments(order_id);
CREATE INDEX IF NOT EXISTS payments_provider_ref_idx ON public.payments(provider_ref);

-- -----------------------------
-- Wishlists
-- -----------------------------
CREATE TABLE IF NOT EXISTS public.wishlists (
  id         SERIAL PRIMARY KEY,
  user_id    INTEGER NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS wishlists_user_id_idx ON public.wishlists(user_id);

CREATE TABLE IF NOT EXISTS public.wishlist_items (
  id          SERIAL PRIMARY KEY,
  wishlist_id INTEGER NOT NULL REFERENCES public.wishlists(id) ON DELETE CASCADE,
  product_id  INTEGER NOT NULL REFERENCES public.products(id),
  created_at  TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE UNIQUE INDEX IF NOT EXISTS wishlist_items_wishlist_product_uniq
  ON public.wishlist_items(wishlist_id, product_id);
CREATE INDEX IF NOT EXISTS wishlist_items_product_id_idx ON public.wishlist_items(product_id);

-- -----------------------------
-- Products constraints + indexes
-- -----------------------------
UPDATE public.products SET price = 0 WHERE price IS NULL;
UPDATE public.products SET stock = 0 WHERE stock IS NULL;
UPDATE public.products SET rating = 0 WHERE rating IS NULL;
UPDATE public.products SET review_count = 0 WHERE review_count IS NULL;

ALTER TABLE public.products
  ALTER COLUMN price SET NOT NULL,
  ALTER COLUMN stock SET NOT NULL,
  ALTER COLUMN created_at SET NOT NULL;

DO $$ BEGIN
  ALTER TABLE public.products
    ADD CONSTRAINT products_price_check CHECK (price >= 0);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE public.products
    ADD CONSTRAINT products_stock_check CHECK (stock >= 0);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

CREATE INDEX IF NOT EXISTS products_category_id_idx ON public.products(category_id);
CREATE INDEX IF NOT EXISTS products_created_at_idx ON public.products(created_at);
CREATE UNIQUE INDEX IF NOT EXISTS products_slug_uniq ON public.products(slug);

-- -----------------------------
-- Product images index
-- -----------------------------
CREATE INDEX IF NOT EXISTS product_images_product_id_idx ON public.product_images(product_id);

-- -----------------------------
-- Orders constraints + index
-- -----------------------------
UPDATE public.orders SET total_price = 0 WHERE total_price IS NULL;
ALTER TABLE public.orders
  ALTER COLUMN total_price SET NOT NULL,
  ALTER COLUMN created_at SET NOT NULL;

DO $$ BEGIN
  ALTER TABLE public.orders
    ADD CONSTRAINT orders_total_price_check CHECK (total_price >= 0);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

CREATE INDEX IF NOT EXISTS orders_user_id_idx ON public.orders(user_id);

-- -----------------------------
-- Order items constraints + indexes
-- -----------------------------
UPDATE public.order_items SET quantity = 1 WHERE quantity IS NULL;
UPDATE public.order_items SET price = 0 WHERE price IS NULL;

ALTER TABLE public.order_items
  ALTER COLUMN order_id SET NOT NULL,
  ALTER COLUMN product_id SET NOT NULL,
  ALTER COLUMN quantity SET NOT NULL,
  ALTER COLUMN price SET NOT NULL;

DO $$ BEGIN
  ALTER TABLE public.order_items
    ADD CONSTRAINT order_items_quantity_check CHECK (quantity > 0);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE public.order_items
    ADD CONSTRAINT order_items_price_check CHECK (price >= 0);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

CREATE INDEX IF NOT EXISTS order_items_order_id_idx ON public.order_items(order_id);
CREATE INDEX IF NOT EXISTS order_items_product_id_idx ON public.order_items(product_id);

-- -----------------------------
-- Reviews upgrade:
-- - add user_id (FK)
-- - unique (product_id, user_id)
-- - rating check 1..5
-- -----------------------------
ALTER TABLE public.reviews
  ADD COLUMN IF NOT EXISTS user_id INTEGER;

-- Create placeholder users for existing reviews that have user_name but no user_id.
-- Uses synthetic emails to satisfy unique(email) constraint.
WITH missing AS (
  SELECT r.id AS review_id, r.user_name
  FROM public.reviews r
  WHERE r.user_id IS NULL AND r.user_name IS NOT NULL
),
inserted AS (
  INSERT INTO public.users(name, email, password, role)
  SELECT
    m.user_name,
    ('imported+' || m.review_id || '@local') AS email,
    NULL,
    'customer'
  FROM missing m
  ON CONFLICT (email) DO NOTHING
  RETURNING id, email
)
UPDATE public.reviews r
SET user_id = u.id
FROM public.users u
WHERE r.user_id IS NULL
  AND r.user_name IS NOT NULL
  AND u.email = ('imported+' || r.id || '@local');

UPDATE public.reviews SET rating = 5 WHERE rating IS NULL;

ALTER TABLE public.reviews
  ALTER COLUMN product_id SET NOT NULL,
  ALTER COLUMN user_id SET NOT NULL,
  ALTER COLUMN rating SET NOT NULL;

DO $$ BEGIN
  ALTER TABLE public.reviews
    ADD CONSTRAINT reviews_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE public.reviews
    ADD CONSTRAINT reviews_product_user_uniq UNIQUE (product_id, user_id);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE public.reviews
    ADD CONSTRAINT reviews_rating_check CHECK (rating BETWEEN 1 AND 5);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

CREATE INDEX IF NOT EXISTS reviews_product_id_idx ON public.reviews(product_id);

COMMIT;

