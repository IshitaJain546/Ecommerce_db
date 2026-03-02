```mermaid
erDiagram
    countries {
        int country_id PK
        char country_code
        varchar country_name
    }
    states {
        int state_id PK
        int country_id FK
        varchar state_code
        varchar state_name
    }
    cities {
        int city_id PK
        int state_id FK
        varchar city_name
    }
    roles {
        tinyint role_id PK
        varchar role_name
    }
    users {
        int user_id PK
        tinyint role_id FK
        varchar first_name
        varchar last_name
        varchar email
        varchar password_hash
        varchar phone
        boolean is_active
        timestamp created_at
    }
    user_addresses {
        int address_id PK
        int user_id FK
        int city_id FK
        varchar address_line1
        varchar postal_code
        enum address_type
        boolean is_default
    }
    categories {
        int category_id PK
        int parent_id FK
        varchar category_name
        varchar slug
    }
    brands {
        int brand_id PK
        varchar brand_name
        varchar website_url
    }
    products {
        int product_id PK
        int category_id FK
        int brand_id FK
        varchar sku
        varchar product_name
        decimal base_price
        boolean is_active
    }
    inventory {
        int inventory_id PK
        int product_id FK
        int quantity_on_hand
        int reorder_point
        int reorder_quantity
    }
    inventory_logs {
        bigint log_id PK
        int product_id FK
        enum change_type
        int quantity_change
        int quantity_after
        int reference_id
    }
    orders {
        int order_id PK
        int user_id FK
        int discount_id FK
        int shipping_address_id FK
        int billing_address_id FK
        enum order_status
        enum payment_status
        decimal total_amount
        timestamp created_at
    }
    order_items {
        int item_id PK
        int order_id FK
        int product_id FK
        int quantity
        decimal unit_price
        decimal total_price
    }
    discount_codes {
        int discount_id PK
        varchar code
        enum discount_type
        decimal discount_value
        timestamp valid_until
    }
    shipments {
        int shipment_id PK
        int order_id FK
        varchar tracking_number
        varchar carrier
        enum status
    }
    payments {
        int payment_id PK
        int order_id FK
        varchar transaction_id
        varchar gateway
        decimal amount
        enum status
    }
    reviews {
        int review_id PK
        int product_id FK
        int user_id FK
        int order_id FK
        tinyint rating
        varchar title
        boolean is_verified
    }
    cart {
        int cart_id PK
        int user_id FK
        int product_id FK
        int quantity
    }
    wishlists {
        int wishlist_id PK
        int user_id FK
        int product_id FK
    }
    product_images {
        int image_id PK
        int product_id FK
        varchar image_url
        boolean is_primary
    }

    countries ||--o{ states : "has"
    states ||--o{ cities : "has"
    cities ||--o{ user_addresses : "in"
    roles ||--o{ users : "has"
    users ||--o{ user_addresses : "has"
    users ||--o{ orders : "places"
    users ||--o{ reviews : "writes"
    users ||--o{ cart : "has"
    users ||--o{ wishlists : "has"
    products ||--o{ order_items : "included in"
    products ||--o{ inventory : "tracked by"
    products ||--o{ inventory_logs : "logged in"
    products ||--o{ reviews : "reviewed in"
    products ||--o{ cart : "in"
    products ||--o{ wishlists : "in"
    products ||--o{ product_images : "has"
    categories ||--o{ products : "contains"
    categories ||--o{ categories : "parent of"
    brands ||--o{ products : "makes"
    orders ||--o{ order_items : "contains"
    orders ||--o{ shipments : "shipped via"
    orders ||--o{ payments : "paid via"
    orders ||--o{ reviews : "source of"
    discount_codes ||--o{ orders : "applied to"
```
