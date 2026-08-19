# PROJECT_NOTES

## 1) Kiến trúc project (high-level)

- **Framework**: Next.js App Router (`src/app`)
- **UI components**: `src/components/*`
- **Feature modules** (domain-first): `src/features/*`
- **Data layer**: Prisma + Postgres (`src/lib/prisma/client.ts`, `prisma/schema.prisma`)
- **API (BFF)**: `src/app/api/*` (validate bằng Zod, chuẩn hóa response)

## 2) Cấu trúc folder quan trọng

```text
src/
  app/
    (store)/                  # storefront routes (URL không đổi)
      layout.tsx              # header/footer chung
      page.tsx                # home
      products/
        page.tsx              # listing
        [id]/page.tsx         # detail
      cart/page.tsx
      checkout/page.tsx       # skeleton
      orders/page.tsx         # skeleton
    (auth)/
      layout.tsx
      login/page.tsx          # skeleton
      register/page.tsx       # skeleton
    api/
      products/route.ts       # pagination/filter/search
      products/[id]/route.ts
    error.tsx
    loading.tsx
    not-found.tsx

  components/
    layout/                   # SiteHeader/SiteFooter
    products/                 # listing components
    product/                  # product detail components

  features/
    products/                 # server queries hiện đặt ở `api/` (sẽ rename dần sang `queries/`)
    cart/
      store/useCartStore.ts   # Zustand + localStorage persist

  lib/
    prisma/client.ts

prisma/
  schema.prisma
```

## 3) Quyết định kỹ thuật

- **Prisma-only data layer**: bỏ `pg` để tránh trộn 2 kiểu truy cập DB.
- **Route Groups**: dùng `(store)` và `(auth)` để tách vùng chức năng nhưng **giữ nguyên URL**.
- **Cart state**: Zustand + persist localStorage (guest cart).
- **API validation**: Zod cho query/params trước khi mở rộng POST/PUT.

## 4) Các issue đã fix (theo yêu cầu)

- Prisma + pg bị trộn → **đã chuẩn hóa sang Prisma** (`src/lib/prisma/client.ts`, refactor product queries).
- Header/Footer đặt trong từng page → **đã chuyển vào** `src/app/(store)/layout.tsx`.
- `/products` placeholder → **đã refactor** thành listing page dùng `ProductGrid` + `ProductSidebar`.
- next/image remotePatterns → **đã cập nhật** trong `next.config.ts`.
- Product detail tách component → **đã tách** vào `src/components/product/*`.
- Thêm `app/loading.tsx`, `app/error.tsx`, `app/not-found.tsx`.
- Cart state + persist → **đã implement** và gắn vào Header + ProductCard + Cart page.
- API products → **đã chuẩn hóa** (pagination/filter/search + error handling + Zod).

## 5) Các feature ecommerce còn thiếu (quan trọng)

- **Authentication thực sự** (session/JWT, protected routes)
- **Checkout flow hoàn chỉnh** (address, shipping, order creation)
- **Payment integration** (Stripe/VNPay/PayPal + webhooks)
- **Orders persistence** (DB models + status machine)
- **Admin dashboard** (CRUD products/categories/orders)
- **Search/filter thực** gắn `searchParams` vào DB queries
- **Reviews/Wishlist** (DB-backed)
- **Image upload pipeline** (S3/Cloudinary)

## 6) Hướng dẫn nhanh cho developer mới

### Chạy dev

```bash
npm install
npm run dev
```

### Cấu hình DB

- Cần `DATABASE_URL` trong `.env`
- Prisma schema: `prisma/schema.prisma`

### API

- `GET /api/products?q=&categoryId=&minPrice=&maxPrice=&page=&limit=`
- `GET /api/products/:id`

---

## Database Review

Nguồn phân tích:

- `database.sql` (Postgres dump)
- `prisma/schema.prisma` (Prisma schema hiện tại)

### Danh sách bảng hiện có (từ `database.sql`)

- **`users`**: người dùng (email unique), có `role`, `password` dạng text
- **`categories`**: danh mục sản phẩm
- **`products`**: sản phẩm (có `stock`, `image_url`, `category_id`, `slug`, `rating`, `review_count`, `created_at`, `compare_price`)
- **`product_images`**: ảnh phụ cho sản phẩm (1-n)
- **`orders`**: đơn hàng (thuộc user), `status`, `total_price`, `created_at`
- **`order_items`**: dòng sản phẩm trong đơn (thuộc order + product)
- **`reviews`**: đánh giá sản phẩm (hiện lưu `user_name` text, không liên kết `users`)

### Quan hệ giữa bảng (foreign keys)

- **`products.category_id` → `categories.id`**
- **`product_images.product_id` → `products.id`**
- **`orders.user_id` → `users.id`**
- **`order_items.order_id` → `orders.id`**
- **`order_items.product_id` → `products.id`**
- **`reviews.product_id` → `products.id`**

Nhận xét nhanh:

- Các FK hiện **cho phép NULL** (nhiều cột FK không `NOT NULL`) → có thể tạo dữ liệu “mồ côi”/không hoàn chỉnh.

### Index và ràng buộc dữ liệu

- **Có**:
  - Primary keys cho mọi bảng (`*_pkey`)
  - `users_email_key` (unique email)
- **Chưa thấy** (ngoài PK/unique):
  - Index cho các FK (`products.category_id`, `orders.user_id`, `order_items.order_id`, `order_items.product_id`, `reviews.product_id`, `product_images.product_id`)
  - Unique index/constraint cho `products.slug`
  - Check constraints (vd: `rating` 1..5, `quantity > 0`, `price >= 0`, `stock >= 0`)

### Các vấn đề phát hiện trong schema (so với ecommerce chuẩn)

- **Prisma schema chưa phản ánh database thật**:
  - `prisma/schema.prisma` hiện chỉ có `Product` với các field tối thiểu.
  - DB thực tế có thêm `created_at`, `slug`, `compare_price`, `rating`, `review_count`, và có các bảng khác (`users`, `orders`, `order_items`, `categories`, `reviews`, `product_images`).
  - DB dùng `price numeric(10,2)` nhưng Prisma `price Int` → dễ lệch kiểu dữ liệu/rounding.
- **Reviews thiếu liên kết user**:
  - `reviews.user_name` là text, không có `user_id` → không enforce “mỗi user chỉ review 1 lần / 1 sản phẩm”, khó moderation, khó audit.
- **Orders/OrderItems thiếu ràng buộc quan trọng**:
  - `order_items.quantity`, `order_items.price` không `NOT NULL` và không có `CHECK`.
  - `orders.total_price` không `NOT NULL` (dễ lệch tổng).
- **Users/auth còn ở mức demo**:
  - `users.password` lưu string thô (không thấy dấu hiệu hashing/pepper/salt ở DB-level).
  - Thiếu các bảng hỗ trợ auth hiện đại (sessions, password reset tokens, email verification…).
- **Thiếu phần “cart” trong database**:
  - App hiện có cart ở client (localStorage) nhưng DB chưa có cart cho user/merge guest→user.
- **Đoạn data dump có dấu hiệu encoding**:
  - Text tiếng Việt trong dump đang bị mojibake ở một số dòng (gợi ý kiểm tra encoding/import process).

### Database hiện tại có “đủ ecommerce” chưa?

- **Có các mảnh quan trọng**: `users`, `categories`, `products`, `orders`, `order_items`, `reviews`, `product_images`.
- **Chưa hoàn chỉnh** cho ecommerce production:
  - thiếu **addresses**, **payments**, **cart**, **wishlist**, **inventory ledger**, **shipping**, **discounts/coupons**, **refunds/returns**…
  - thiếu index/constraints để đảm bảo toàn vẹn dữ liệu và hiệu năng.

### Các bảng còn thiếu cho e-commerce (tóm tắt)

- **Cart / Cart Items**
- **Addresses**
- **Payments / Payment Transactions**
- **Wishlist**
- **Inventory movements** (nếu muốn audit tồn kho)
- **Auth sessions/tokens** (nếu dùng session-based auth)

## Proposed Database Improvements

### Các bảng nên thêm (mục đích + fields cơ bản)

1) **`carts`**
- **Mục đích**: giỏ hàng server-side cho user (và hỗ trợ merge từ guest cart).
- **Fields gợi ý**: `id`, `user_id (nullable nếu guest)`, `status (active/converted)`, `created_at`, `updated_at`

2) **`cart_items`**
- **Mục đích**: item trong cart.
- **Fields**: `id`, `cart_id`, `product_id`, `quantity`, `unit_price`, `created_at`
- **Constraints**: unique (`cart_id`, `product_id`), `quantity > 0`

3) **`addresses`**
- **Mục đích**: địa chỉ giao hàng/billing.
- **Fields**: `id`, `user_id`, `full_name`, `phone`, `line1`, `line2`, `ward`, `district`, `province`, `country`, `postal_code`, `is_default`, `created_at`

4) **`payments`** (hoặc `payment_transactions`)
- **Mục đích**: lưu trạng thái thanh toán/đối soát gateway.
- **Fields**: `id`, `order_id`, `provider`, `amount`, `currency`, `status`, `provider_ref`, `payload_json`, `created_at`, `paid_at`
- **Indexes**: `order_id`, `provider_ref`

5) **`wishlists`** + **`wishlist_items`**
- **Mục đích**: lưu sản phẩm yêu thích.
- **Fields**: `wishlists(id, user_id, created_at)`; `wishlist_items(id, wishlist_id, product_id, created_at)`
- **Constraints**: unique (`wishlist_id`, `product_id`)

6) **`reviews` (nâng cấp)**
- **Đổi**: thêm `user_id` (FK → `users.id`) thay vì `user_name` text.
- **Fields**: `rating` (1..5), `title` (optional), `comment`, `created_at`
- **Constraints**: unique (`product_id`, `user_id`), `CHECK (rating between 1 and 5)`

### Các quan hệ cần bổ sung

- `addresses.user_id` → `users.id`
- `carts.user_id` → `users.id`
- `cart_items.cart_id` → `carts.id`
- `cart_items.product_id` → `products.id`
- `payments.order_id` → `orders.id`
- `wishlist_items.product_id` → `products.id`

### Các index nên tạo (tối thiểu)

- Index FK:
  - `products(category_id)`
  - `product_images(product_id)`
  - `orders(user_id)`
  - `order_items(order_id)`, `order_items(product_id)`
  - `reviews(product_id)`
- Lookup/search:
  - unique `products(slug)` (nếu dùng slug cho URL)
  - index `products(created_at)` (sort mới nhất)
  - (tuỳ chọn) full-text/trigram index cho `products(name, description)` nếu search nhiều

## Architecture Notes

### Đánh giá tổng thể database cho hệ thống e-commerce

- **Mức độ hiện tại**: phù hợp cho MVP “catalog + orders” ở mức cơ bản, nhưng thiếu phần checkout/payment/address/cart server-side và thiếu constraints/indexes cho dữ liệu sạch + hiệu năng.
- **Điểm quan trọng nhất**: đồng bộ Prisma schema với DB thật (models + relations + types numeric/decimal).

### Các thay đổi quan trọng cần thực hiện (ưu tiên)

- **High**: mở rộng Prisma schema để cover `users/categories/orders/order_items/reviews/product_images` và fix type cho `price numeric`.
- **High**: thêm constraints/indexes cho FK + dữ liệu (quantity/price/rating/slug).
- **Medium**: thêm tables `addresses`, `payments`, `carts/cart_items`, `wishlist`.
- **Medium**: thiết kế inventory strategy (đơn giản: stock trên `products`; nâng cao: movement ledger).

---

## Changes Applied

Các file đã chỉnh sửa / thêm mới:

- **Prisma**
  - `prisma/schema.prisma` (đồng bộ models + relations + Decimal)
- **DB migrations**
  - `database/migrations/0001_ecommerce_schema.sql` (tạo/alter tables + constraints + indexes)
- **Code mapping (Decimal → number)**
  - `src/features/products/api/getProducts.ts`
  - `src/features/products/api/getProductById.ts`
  - `src/app/api/products/route.ts`

## Database Updates

### Bảng đã được thêm

- `carts`
- `cart_items`
- `addresses`
- `payments`
- `wishlists`
- `wishlist_items`

### Bảng đã được chỉnh sửa

- `products`
  - backfill NULLs, set NOT NULL cho `price`, `stock`, `created_at`
  - thêm CHECK: `price >= 0`, `stock >= 0`
  - thêm indexes: `category_id`, `created_at`, unique `slug`
- `orders`
  - backfill NULL `total_price`, set NOT NULL
  - thêm CHECK: `total_price >= 0`
  - thêm index: `user_id`
- `order_items`
  - backfill NULLs, set NOT NULL: `order_id`, `product_id`, `quantity`, `price`
  - thêm CHECK: `quantity > 0`, `price >= 0`
  - thêm indexes: `order_id`, `product_id`
- `reviews`
  - thêm `user_id`
  - backfill `user_id` bằng cách tạo user “imported+<review_id>@local” cho review legacy
  - set NOT NULL cho `product_id`, `user_id`, `rating`
  - thêm unique: (`product_id`, `user_id`)
  - thêm CHECK: `rating BETWEEN 1 AND 5`
  - thêm FK: `reviews.user_id -> users.id`
  - thêm index: `product_id`
- `product_images`
  - thêm index: `product_id`

## New Tables Added

- **`carts`**: giỏ hàng server-side cho user/guest (active/converted)
- **`cart_items`**: items trong cart, unique theo (`cart_id`, `product_id`), có `quantity`, `unit_price`
- **`addresses`**: địa chỉ giao hàng/billing theo user
- **`payments`**: theo dõi giao dịch thanh toán theo order (provider/status/ref/payload)
- **`wishlists`**: wishlist theo user
- **`wishlist_items`**: sản phẩm trong wishlist, unique theo (`wishlist_id`, `product_id`)

## Prisma Schema Updates

Models đã thêm:

- `User`, `Category`, `ProductImage`, `Order`, `OrderItem`, `Review`
- `Cart`, `CartItem`, `Address`, `Payment`, `Wishlist`, `WishlistItem`

Sửa quan trọng:

- `Product.price`: **Decimal** (`NUMERIC(10,2)`) thay vì `Int`
- Quan hệ Prisma đã map đúng các FK trong DB (và thêm relations cho tables mới)

## Architecture Improvements

- **Schema đồng bộ**: Prisma schema giờ reflect DB thực tế, giảm mismatch runtime/type.
- **Data integrity**: thêm NOT NULL + CHECK + UNIQUE giúp hạn chế dữ liệu sai (quantity/price/stock/rating).
- **Performance**: bổ sung indexes cho FK và các truy vấn phổ biến (`products.created_at`, `products.slug`).
- **Ecommerce readiness**: bổ sung tables cho cart/address/payment/wishlist để có nền tảng triển khai flow ecommerce đầy đủ.