# Online Food Delivery Database ER Diagram

This diagram reflects the actual 11-table SQLite schema in [`database/sqlite/schema.sql`](../database/sqlite/schema.sql). The entities and attributes below use the SQLite table and column names. `PK` marks primary-key columns, `FK` marks foreign keys, and `UK` marks unique columns/keys.

```mermaid
erDiagram
    CUSTOMER {
        INTEGER customer_id PK
        TEXT full_name
        TEXT email UK
        TEXT phone
        TEXT created_at
        INTEGER is_active
    }

    ADDRESS {
        INTEGER address_id PK
        TEXT line1
        TEXT line2
        TEXT city
        TEXT region
        TEXT postal_code
        TEXT country_code
        NUMERIC latitude
        NUMERIC longitude
        TEXT created_at
    }

    CUSTOMER_ADDRESS {
        INTEGER customer_id PK, FK
        INTEGER address_id PK, FK
        TEXT label
        INTEGER is_default
        TEXT added_at
    }

    RESTAURANT {
        INTEGER restaurant_id PK
        INTEGER address_id FK
        TEXT name
        TEXT phone
        TEXT email
        TEXT cuisine_type
        TEXT opens_at
        TEXT closes_at
        INTEGER is_active
        TEXT created_at
    }

    MENU {
        INTEGER menu_id PK
        INTEGER restaurant_id FK
        TEXT name
        TEXT valid_from
        TEXT valid_to
        INTEGER is_active
    }

    MENU_ITEM {
        INTEGER menu_item_id PK
        INTEGER menu_id FK
        TEXT name
        TEXT description
        NUMERIC current_price
        INTEGER is_available
        TEXT category
    }

    ORDERS {
        INTEGER order_id PK
        INTEGER customer_id FK
        INTEGER restaurant_id FK
        TEXT status
        TEXT placed_at
        TEXT accepted_at
        TEXT ready_at
        TEXT completed_at
        TEXT delivery_address_line1
        TEXT delivery_address_line2
        TEXT delivery_city
        TEXT delivery_region
        TEXT delivery_postal_code
        TEXT delivery_country_code
        NUMERIC subtotal
        NUMERIC delivery_fee
        NUMERIC tax_amount
        NUMERIC total_amount
        TEXT currency_code
    }

    ORDER_ITEM {
        INTEGER order_item_id PK
        INTEGER order_id FK
        INTEGER menu_item_id FK "nullable"
        TEXT item_name_snapshot
        NUMERIC unit_price_snapshot
        INTEGER quantity
        NUMERIC line_total
        TEXT special_instructions
    }

    PAYMENT {
        INTEGER payment_id PK
        INTEGER order_id FK
        TEXT provider
        TEXT provider_reference
        NUMERIC amount
        TEXT currency_code
        TEXT status
        TEXT attempted_at
        TEXT settled_at
    }

    DELIVERY_PARTNER {
        INTEGER delivery_partner_id PK
        TEXT full_name
        TEXT phone UK
        TEXT vehicle_type
        TEXT status
        TEXT joined_at
    }

    DELIVERY {
        INTEGER delivery_id PK
        INTEGER order_id FK, UK
        INTEGER delivery_partner_id FK "nullable"
        TEXT status
        TEXT assigned_at
        TEXT picked_up_at
        TEXT delivered_at
        TEXT pickup_notes
        TEXT dropoff_notes
    }

    CUSTOMER ||--o{ CUSTOMER_ADDRESS : saves
    ADDRESS ||--o{ CUSTOMER_ADDRESS : is_saved_as
    ADDRESS ||--o{ RESTAURANT : registered_location_for
    RESTAURANT ||--o{ MENU : publishes
    MENU ||--o{ MENU_ITEM : contains
    CUSTOMER ||--o{ ORDERS : places
    RESTAURANT ||--o{ ORDERS : receives
    ORDERS ||--o{ ORDER_ITEM : contains
    MENU_ITEM o|--o{ ORDER_ITEM : appears_on
    ORDERS ||--o{ PAYMENT : has_attempts
    ORDERS ||--o| DELIVERY : has_delivery
    DELIVERY_PARTNER o|--o{ DELIVERY : assigned_to
```

## Crow's Foot cardinality

- `||` means exactly one and required.
- `o|` means zero or one.
- `o{` means zero or many.

`CUSTOMER_ADDRESS` is the associative entity for the many-to-many relationship between customers and saved addresses. `ORDER_ITEM` is the associative/line entity for orders and menu items; its `menu_item_id` is nullable so an order line can retain its snapshot after the referenced catalog row is retired. `DELIVERY.order_id` is unique, so each order has zero or one delivery record. `DELIVERY.delivery_partner_id` is nullable until assignment.

## Relationship validation against SQLite

The foreign keys in the diagram match `PRAGMA foreign_key_list` for the actual SQLite schema:

| Child table | FK column | Parent table/column | Cardinality represented |
|---|---|---|---|
| `customer_address` | `customer_id` | `customer.customer_id` | A customer can have zero or many saved-address links; each link has one customer. |
| `customer_address` | `address_id` | `address.address_id` | An address can occur in zero or many saved-address links; each link has one address. |
| `restaurant` | `address_id` | `address.address_id` | Each restaurant has one required registered address; an address can be shared by restaurants. |
| `menu` | `restaurant_id` | `restaurant.restaurant_id` | Each menu belongs to one restaurant; a restaurant can publish zero or many menus. |
| `menu_item` | `menu_id` | `menu.menu_id` | Each menu item belongs to one menu; a menu can have zero or many items. |
| `orders` | `customer_id` | `customer.customer_id` | Each order belongs to one customer; a customer can have zero or many orders. |
| `orders` | `restaurant_id` | `restaurant.restaurant_id` | Each order belongs to one restaurant; a restaurant can receive zero or many orders. |
| `order_item` | `order_id` | `orders.order_id` | Each order item belongs to one order; the schema permits an order to have zero or many lines. |
| `order_item` | `menu_item_id` | `menu_item.menu_item_id` | An order item references zero or one menu item; a menu item can appear on zero or many order lines. |
| `payment` | `order_id` | `orders.order_id` | Each payment attempt belongs to one order; an order can have zero or many attempts. |
| `delivery` | `order_id` | `orders.order_id` | Each delivery belongs to one order; `UNIQUE(order_id)` limits each order to zero or one delivery. |
| `delivery` | `delivery_partner_id` | `delivery_partner.delivery_partner_id` | A delivery has zero or one assigned partner; a partner can be assigned zero or many deliveries. |

The schema also has a partial unique index on `customer_address(customer_id)` where `is_default = 1`, enforcing at most one default address per customer. The `delivery.order_id` unique constraint is shown as both `FK` and `UK`. The delivery-address columns on `ORDERS` are intentional order-time snapshots and therefore do not form an FK to the mutable saved `ADDRESS` row.

`payment` also has a composite unique constraint on `(provider, provider_reference)`. It is not displayed as two separate `UK` column markers because that would incorrectly imply each column is unique on its own.

The PNG export [`docs/er-diagram.png`](er-diagram.png) presents the same entities, key fields, and relationship cardinalities at high resolution.
