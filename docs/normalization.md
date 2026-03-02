# 📐 3NF Normalization Analysis

## What is 3NF?

Third Normal Form (3NF) requires that a relation is in 2NF **and** every non-key attribute is non-transitively dependent on every candidate key. In other words, no non-key column should depend on another non-key column.

---

## 1NF — First Normal Form ✅

**Rules:**
- Atomic values (no multi-valued attributes)
- No repeating groups
- Each row uniquely identifiable

**How we satisfy it:**
- Product attributes (color, size, storage) are stored in separate rows in `product_attributes`, not as multiple columns or comma-separated values
- Phone numbers, addresses are each in their own dedicated columns
- Every table has a surrogate primary key (AUTO_INCREMENT)

---

## 2NF — Second Normal Form ✅

**Rules:**
- Must be in 1NF
- No partial dependencies on a composite primary key

**How we satisfy it:**
- `order_items` uses a surrogate PK (`item_id`). There is no composite PK, so partial dependency cannot occur
- `order_items.total_price` is a **generated column** (`quantity * unit_price`) — not stored as a manually-entered value that could go stale
- `product_attributes` uses surrogate `attr_id` PK; no partial deps on `(product_id, attr_def_id)` exists beyond what defines the record

---

## 3NF — Third Normal Form ✅

**Rules:**
- Must be in 2NF
- No transitive dependencies (non-key → non-key)

**How we satisfy it:**

### Geography Decomposition
Rather than storing `city`, `state`, `country` strings directly in `user_addresses` (causing transitive: `postal_code → city → state → country`), we normalize:
```
countries(country_id, country_code, country_name)
states(state_id, country_id, state_code, state_name)
cities(city_id, state_id, city_name)
user_addresses(address_id, city_id, ...)
```

### Product Brand & Category
Storing `brand_name` directly in `products` would create a transitive dependency (`product_id → brand_id → brand_name`). Instead:
```
brands(brand_id, brand_name, logo_url, website_url)
products(product_id, brand_id, ...)
```

### Discount Code Logic
Order totals reference the discount by FK, not by embedding discount type/value in the orders row:
```
discount_codes(discount_id, code, discount_type, discount_value)
orders(order_id, discount_id, discount_amount, ...)
```

### Role-Based Access
User role names are not embedded in `users`:
```
roles(role_id, role_name)
users(user_id, role_id, ...)
```

---

## Trade-offs & Design Decisions

| Decision | Rationale |
|----------|-----------|
| EAV for product attributes | Products have wildly different attributes (size vs storage vs material). Full 3NF would require 1 table per attribute type, which is impractical. EAV with `attribute_definitions` is the pragmatic choice. |
| Generated column for `order_items.total_price` | Avoids data anomaly (stored price ≠ quantity × unit_price) while maintaining query convenience |
| `order_items.unit_price` stored separately | Price at time of order must be preserved — products can change price later |
| Soft deletes via `is_active` | Prevents cascading deletes destroying order history |
| JSON column for `payments.gateway_response` | Payment gateway responses are schema-less by nature; JSON avoids over-normalization |

---

## Functional Dependencies Summary

```
user_id → (first_name, last_name, email, phone, role_id, ...)
role_id → role_name
email → user_id  (candidate key)

product_id → (product_name, sku, base_price, category_id, brand_id, ...)
sku → product_id  (candidate key)
category_id → category_name
brand_id → brand_name

order_id → (user_id, total_amount, order_status, discount_id, ...)
(order_id, product_id) → (quantity, unit_price)  [via item_id surrogate]

inventory.product_id → (quantity_on_hand, reorder_point, ...)
```

All non-key attributes depend **directly** on their table's primary key, with no transitive hops — confirming **3NF compliance**.
