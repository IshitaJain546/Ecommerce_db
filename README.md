# 🛒 E-Commerce Database System

<div align="center">

![MySQL](https://img.shields.io/badge/MySQL-8.0+-blue?logo=mysql&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)
![Status](https://img.shields.io/badge/status-production--ready-brightgreen)
![3NF](https://img.shields.io/badge/Normalization-3NF-orange)

**A fully normalized (3NF) relational database for an online shopping platform, featuring optimized queries, triggers, and stored procedures.**

</div>

---

## 📋 Table of Contents

- [Overview](#-overview)
- [Features](#-features)
- [Database Schema](#-database-schema)
- [Project Structure](#-project-structure)
- [Getting Started](#-getting-started)
- [Triggers](#-triggers)
- [Stored Procedures](#-stored-procedures)
- [Optimized Queries](#-optimized-queries)
- [Normalization (3NF)](#-normalization-3nf)
- [Performance & Indexing](#-performance--indexing)
- [Sample Data](#-sample-data)
- [Contributing](#-contributing)
- [License](#-license)

---

## 🌟 Overview

This project implements a **production-grade relational database** for an e-commerce platform using **MySQL 8.0+**. The schema is designed in **Third Normal Form (3NF)** to eliminate redundancy, ensure data integrity, and support high-performance operations.

### What's included:
- **18+ normalized tables** covering users, products, orders, inventory, payments, and more
- **8 intelligent triggers** for automated business rule enforcement
- **8 stored procedures** for complex business logic
- **14 optimized queries** with real-world reporting use-cases
- **2 database views** for simplified reporting
- Full **audit trail** via inventory logs

---

## ✨ Features

| Feature | Details |
|--------|---------|
| 🔐 User Management | Roles (Admin / Customer / Vendor), addresses, auth |
| 📦 Product Catalog | Brands, hierarchical categories, EAV attributes, images |
| 🛒 Shopping Cart | Session-based cart with quantity management |
| 📋 Order Management | Full lifecycle: pending → confirmed → shipped → delivered |
| 🏭 Inventory Control | Real-time tracking, reorder alerts, audit logs |
| 💳 Payments | Multi-gateway support with full transaction logging |
| 🚚 Shipments | Carrier tracking, status updates |
| ⭐ Reviews | Verified purchase reviews with approval workflow |
| 💰 Discounts | Percentage & fixed codes with usage limits |
| ❤️ Wishlists | Per-user product wishlists |

---

## 🗄️ Database Schema

### Entity Relationship Overview

```
countries → states → cities → user_addresses ← users → orders → order_items → products
                                                      ↘ payments               ↑
                                                      ↘ shipments         categories
                                                                          brands
                                                                          inventory → inventory_logs
```

### Tables (18 tables)

| Table | Description |
|-------|-------------|
| `countries` | Country master data |
| `states` | State / province master |
| `cities` | City master |
| `roles` | User roles (customer, admin, vendor) |
| `users` | User accounts with hashed passwords |
| `user_addresses` | Shipping/billing addresses |
| `brands` | Product brands |
| `categories` | Self-referencing hierarchical categories |
| `attribute_definitions` | Dynamic product attribute types |
| `products` | Product catalog (SKU, price, etc.) |
| `product_attributes` | EAV-style product attributes |
| `product_images` | Multiple images per product |
| `inventory` | Real-time stock levels |
| `inventory_logs` | Complete stock change audit trail |
| `discount_codes` | Coupon codes with validation rules |
| `orders` | Order header with totals |
| `order_items` | Line items with computed total |
| `shipments` | Carrier + tracking information |
| `payments` | Payment gateway transactions |
| `reviews` | Verified product reviews |
| `cart` | Active shopping carts |
| `wishlists` | User wishlists |

> Full ER Diagram → [`diagrams/ER_DIAGRAM.md`](diagrams/ER_DIAGRAM.md)

---

## 📁 Project Structure

```
ecommerce-db/
├── README.md
├── sql/
│   ├── schema/
│   │   └── 01_schema.sql          # All CREATE TABLE statements
│   ├── sample_data/
│   │   └── 02_seed_data.sql       # Demo data for testing
│   ├── triggers/
│   │   └── 03_triggers.sql        # 8 database triggers
│   ├── stored_procedures/
│   │   └── 04_stored_procedures.sql  # 8 stored procedures
│   └── queries/
│       └── 05_queries.sql         # 14 optimized queries + 2 views
├── diagrams/
│   └── ER_DIAGRAM.md              # Mermaid ER diagram
└── docs/
    └── normalization.md           # 3NF normalization analysis
```

---

## 🚀 Getting Started

### Prerequisites

- **MySQL 8.0+** (for CTE, JSON, generated columns support)
- MySQL CLI or GUI client (MySQL Workbench, DBeaver, TablePlus)

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/yourusername/ecommerce-db.git
cd ecommerce-db
```

2. **Create the database & schema**
```bash
mysql -u root -p < sql/schema/01_schema.sql
```

3. **Load sample data**
```bash
mysql -u root -p ecommerce_db < sql/sample_data/02_seed_data.sql
```

4. **Apply triggers**
```bash
mysql -u root -p ecommerce_db < sql/triggers/03_triggers.sql
```

5. **Install stored procedures**
```bash
mysql -u root -p ecommerce_db < sql/stored_procedures/04_stored_procedures.sql
```

6. **Run queries & views**
```bash
mysql -u root -p ecommerce_db < sql/queries/05_queries.sql
```

### Quick Verify

```sql
USE ecommerce_db;
SHOW TABLES;
SELECT COUNT(*) FROM products;
SELECT COUNT(*) FROM users;
```

---

## ⚡ Triggers

| # | Trigger | Event | Description |
|---|---------|-------|-------------|
| 1 | `trg_reduce_inventory_on_order` | AFTER INSERT on `order_items` | Deducts stock & logs; raises error if insufficient |
| 2 | `trg_restore_inventory_on_cancel` | AFTER UPDATE on `orders` | Restores stock when order is cancelled/refunded |
| 3 | `trg_increment_discount_uses` | AFTER INSERT on `orders` | Auto-increments discount usage counter |
| 4 | `trg_single_primary_image` | BEFORE INSERT on `product_images` | Ensures only one primary image per product |
| 5 | `trg_auto_verify_review` | BEFORE INSERT on `reviews` | Auto-marks review as verified if user purchased the product |
| 6 | `trg_log_inventory_restock` | AFTER UPDATE on `inventory` | Logs manual restock events |
| 7 | `trg_block_inactive_product_order` | BEFORE INSERT on `order_items` | Prevents ordering inactive products |
| 8 | `trg_validate_order_total` | BEFORE INSERT on `orders` | Validates order total matches calculated sum |

---

## 🔧 Stored Procedures

| # | Procedure | Description |
|---|-----------|-------------|
| 1 | `sp_place_order` | End-to-end order placement: validates cart, discount, creates order, clears cart |
| 2 | `sp_update_order_status` | Admin-only status update with transition validation |
| 3 | `sp_restock_inventory` | Restock a product with quantity validation |
| 4 | `sp_get_user_orders` | Paginated order history for a user |
| 5 | `sp_search_products` | Dynamic full-text product search with filters & sorting |
| 6 | `sp_validate_discount` | Validates a discount code and returns discount amount |
| 7 | `sp_sales_report` | Daily sales summary for a date range |
| 8 | `sp_low_stock_alert` | Returns all products below reorder threshold |

### Usage Examples

```sql
-- Place an order
CALL sp_place_order(2, 1, 1, 'credit_card', 'WELCOME10', @order_id, @msg);
SELECT @order_id, @msg;

-- Search products
CALL sp_search_products('apple iphone', NULL, NULL, 500, 1500, 'price_asc', 10, 0);

-- Get sales report
CALL sp_sales_report('2024-01-01', '2024-12-31');

-- Low stock alerts
CALL sp_low_stock_alert();

-- Restock a product
CALL sp_restock_inventory(1, 100, 1, @new_stock, @msg);
SELECT @new_stock, @msg;
```

---

## 📊 Optimized Queries

| # | Query | Purpose |
|---|-------|---------|
| Q1 | Product listing | With stock, avg rating, primary image |
| Q2 | Full-text search | Relevance-ranked product search |
| Q3 | Order history | With shipment tracking per user |
| Q4 | Top 10 bestsellers | By revenue with ratings |
| Q5 | Category revenue | Hierarchical using recursive CTE |
| Q6 | Low inventory alert | With severity classification |
| Q7 | Customer lifetime value | Total spend + activity metrics |
| Q8 | Monthly revenue trend | Last 12 months time series |
| Q9 | Review sentiment | Star distribution + positive % |
| Q10 | Abandoned carts | Carts inactive > 24 hours |
| Q11 | Discount performance | Utilization rate + revenue impact |
| Q12 | Inventory audit log | Full movement history per product |
| Q13 | Cross-sell engine | "Also bought" recommendations |
| Q14 | New vs returning | Customer acquisition trend by month |

---

## 📐 Normalization (3NF)

The schema satisfies all three normal forms:

### 1NF — Atomic values
- Every column holds a single, indivisible value
- No repeating groups (product attributes use the EAV pattern via `product_attributes`)
- All tables have a primary key

### 2NF — No partial dependencies
- All non-key attributes depend on the **entire** primary key
- `order_items.total_price` is a generated column (quantity × unit_price), not stored redundantly
- Product details are in `products`, not duplicated in `order_items`

### 3NF — No transitive dependencies
- Geographic hierarchy split: `countries → states → cities → user_addresses`
- Brand data separate from products (`brands` table)
- Category hierarchy self-referencing, not embedded in products
- Discount logic in `discount_codes`, referenced by FK in `orders`

---

## 📈 Performance & Indexing

### Indexes applied

| Table | Index | Type | Purpose |
|-------|-------|------|---------|
| `users` | `email` | UNIQUE | Fast login lookup |
| `products` | `sku` | UNIQUE | Inventory/lookup |
| `products` | `(product_name, description)` | FULLTEXT | Search |
| `products` | `category_id`, `brand_id` | INDEX | Filter queries |
| `orders` | `user_id`, `order_status`, `created_at` | INDEX | History + reporting |
| `order_items` | `order_id`, `product_id` | INDEX | Join performance |
| `inventory_logs` | `product_id`, `created_at` | INDEX | Audit queries |
| `discount_codes` | `code` | INDEX | Discount validation |

### Query Optimization Techniques
- **Generated column** (`order_items.total_price`) avoids runtime multiplication
- **FULLTEXT index** on products for relevance-ranked search
- **Covering indexes** used where possible for filter + sort
- **CTEs** (Recursive) for hierarchical category traversal
- **LEFT JOINs** preferred over subqueries in listing queries

---

## 🧪 Sample Data

The seed file provides a realistic dataset including:
- 6 users (1 admin, 1 vendor, 4 customers)
- 8 products across 4 brands and multiple categories  
- 8 inventory records with stock levels
- 5 orders in various statuses with payments and shipments
- 4 discount codes (percentage and fixed)
- Reviews, cart items, and wishlists

---

## 🤝 Contributing

1. Fork the repository
2. Create your branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m 'Add your feature'`
4. Push: `git push origin feature/your-feature`
5. Open a Pull Request

Please ensure any SQL additions follow the existing naming conventions and include appropriate comments.

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

---

<div align="center">

**Built with ❤️ using MySQL 8.0 | 3NF Normalized | Production Ready**

</div>
