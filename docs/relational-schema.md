# Proposed relational schemas

Types below describe the logical relational schema. Backend-specific types, defaults, indexes, and check constraints are implemented in `database/schema/schema.sql` (MySQL) and `database/sqlite/schema.sql` (SQLite).

```text
CUSTOMER(
  customer_id BIGINT PK,
  full_name VARCHAR(150) NOT NULL,
  email VARCHAR(254) NOT NULL UNIQUE,
  phone VARCHAR(30),
  created_at DATETIME NOT NULL,
  is_active BOOLEAN NOT NULL
)

ADDRESS(
  address_id BIGINT PK,
  line1 VARCHAR(200) NOT NULL,
  line2 VARCHAR(200),
  city VARCHAR(100) NOT NULL,
  region VARCHAR(100),
  postal_code VARCHAR(20) NOT NULL,
  country_code CHAR(2) NOT NULL,
  latitude DECIMAL(9,6),
  longitude DECIMAL(9,6),
  created_at DATETIME NOT NULL
)

CUSTOMER_ADDRESS(
  customer_id BIGINT PK FK -> CUSTOMER.customer_id,
  address_id BIGINT PK FK -> ADDRESS.address_id,
  label VARCHAR(50),
  is_default BOOLEAN NOT NULL,
  added_at DATETIME NOT NULL
)

RESTAURANT(
  restaurant_id BIGINT PK,
  address_id BIGINT NOT NULL FK -> ADDRESS.address_id,
  name VARCHAR(150) NOT NULL,
  phone VARCHAR(30),
  email VARCHAR(254),
  cuisine_type VARCHAR(80),
  opens_at TIME,
  closes_at TIME,
  is_active BOOLEAN NOT NULL,
  created_at DATETIME NOT NULL
)

MENU(
  menu_id BIGINT PK,
  restaurant_id BIGINT NOT NULL FK -> RESTAURANT.restaurant_id,
  name VARCHAR(100) NOT NULL,
  valid_from DATE,
  valid_to DATE,
  is_active BOOLEAN NOT NULL
)

MENU_ITEM(
  menu_item_id BIGINT PK,
  menu_id BIGINT NOT NULL FK -> MENU.menu_id,
  name VARCHAR(150) NOT NULL,
  description TEXT,
  current_price DECIMAL(10,2) NOT NULL,
  is_available BOOLEAN NOT NULL,
  category VARCHAR(80)
)

ORDERS(
  order_id BIGINT PK,
  customer_id BIGINT NOT NULL FK -> CUSTOMER.customer_id,
  restaurant_id BIGINT NOT NULL FK -> RESTAURANT.restaurant_id,
  status VARCHAR(30) NOT NULL,
  placed_at DATETIME NOT NULL,
  accepted_at DATETIME,
  ready_at DATETIME,
  completed_at DATETIME,
  delivery_address_line1 VARCHAR(200) NOT NULL,
  delivery_address_line2 VARCHAR(200),
  delivery_city VARCHAR(100) NOT NULL,
  delivery_region VARCHAR(100),
  delivery_postal_code VARCHAR(20) NOT NULL,
  delivery_country_code CHAR(2) NOT NULL,
  subtotal DECIMAL(10,2) NOT NULL,
  delivery_fee DECIMAL(10,2) NOT NULL,
  tax_amount DECIMAL(10,2) NOT NULL,
  total_amount DECIMAL(10,2) NOT NULL,
  currency_code CHAR(3) NOT NULL
)

ORDER_ITEM(
  order_item_id BIGINT PK,
  order_id BIGINT NOT NULL FK -> ORDERS.order_id,
  menu_item_id BIGINT NULL FK -> MENU_ITEM.menu_item_id,
  item_name_snapshot VARCHAR(150) NOT NULL,
  unit_price_snapshot DECIMAL(10,2) NOT NULL,
  quantity INT NOT NULL,
  line_total DECIMAL(10,2) NOT NULL,
  special_instructions VARCHAR(500)
)

PAYMENT(
  payment_id BIGINT PK,
  order_id BIGINT NOT NULL FK -> ORDERS.order_id,
  provider VARCHAR(60) NOT NULL,
  provider_reference VARCHAR(150),
  amount DECIMAL(10,2) NOT NULL,
  currency_code CHAR(3) NOT NULL,
  status VARCHAR(30) NOT NULL,
  attempted_at DATETIME NOT NULL,
  settled_at DATETIME
)

DELIVERY_PARTNER(
  delivery_partner_id BIGINT PK,
  full_name VARCHAR(150) NOT NULL,
  phone VARCHAR(30) NOT NULL UNIQUE,
  vehicle_type VARCHAR(50),
  status VARCHAR(30) NOT NULL,
  joined_at DATETIME NOT NULL
)

DELIVERY(
  delivery_id BIGINT PK,
  order_id BIGINT NOT NULL UNIQUE FK -> ORDERS.order_id,
  delivery_partner_id BIGINT NULL FK -> DELIVERY_PARTNER.delivery_partner_id,
  status VARCHAR(30) NOT NULL,
  assigned_at DATETIME,
  picked_up_at DATETIME,
  delivered_at DATETIME,
  pickup_notes VARCHAR(500),
  dropoff_notes VARCHAR(500)
)
```

## Entity purposes

| Entity | Purpose |
|---|---|
| `CUSTOMER` | Person placing orders and owning saved address associations. |
| `ADDRESS` | Normalized postal/geographic address record used for restaurant locations and saved customer addresses. |
| `CUSTOMER_ADDRESS` | Bridge between customers and saved addresses; stores customer-specific label/default metadata. |
| `RESTAURANT` | Food business that publishes menus and receives orders. |
| `MENU` | Named or time-bounded menu offered by a restaurant. |
| `MENU_ITEM` | A priced and availability-controlled item offered on one menu. |
| `ORDERS` | Transaction header connecting a customer to one restaurant, with lifecycle, totals, and a delivery-address snapshot. |
| `ORDER_ITEM` | Item line in an order, including quantity and historical name/price snapshots. |
| `PAYMENT` | One payment attempt or settlement record; separate rows preserve retries and failures. |
| `DELIVERY_PARTNER` | Person eligible to fulfill deliveries. |
| `DELIVERY` | Fulfillment record for an order, including optional assignment and delivery timestamps. |

## Relationship types and cardinalities

- **One-to-one:** `ORDERS` to `DELIVERY` is optional one-to-one: `DELIVERY.order_id` is unique; an order has zero or one delivery record. Restaurant to its registered address is one restaurant-to-one address, while an address row can be referenced by multiple restaurants (for example, a shared building). Customer to default address is not modeled as a direct one-to-one; default selection is customer-specific in `CUSTOMER_ADDRESS` and should have an implementation constraint to allow at most one default per customer.
- **One-to-many:** Restaurant→Menu; Menu→Menu_Item; Customer→Orders; Restaurant→Orders; Orders→Order_Item; Orders→Payment; Delivery_Partner→Delivery. The child has a required FK, except the optional partner assignment.
- **Many-to-many:** Customer↔Address through `CUSTOMER_ADDRESS`. Orders↔Menu_Item through `ORDER_ITEM` (with the order as transaction header). Customer↔Restaurant is also many-to-many over time through `ORDERS`.

For optional Mermaid endpoints, `o` means zero and `|` means one; `{` means many. Required child ownership is shown with `||` at the parent and `o{`/`|{` at the child. An order is expected to have at least one `ORDER_ITEM` once submitted, although a draft can temporarily have none; enforce that business rule in the order submission transaction because a row-level foreign key cannot enforce it by itself.

## Primary and foreign keys

- A **primary key (PK)** uniquely identifies a row and cannot be null. Surrogate `BIGINT` identifiers keep references stable even when names, phone numbers, or email addresses change.
- A **foreign key (FK)** references a parent PK and prevents an order, menu, payment, or delivery from pointing to a nonexistent parent. Required FKs express mandatory ownership. Nullable FKs express a relationship that can be assigned later (delivery partner) or whose source catalog item may be retired (historical order item).
- `CUSTOMER_ADDRESS` uses `(customer_id, address_id)` as a composite PK because a customer-address pair should appear at most once. Its two columns are also FKs.
- `DELIVERY.order_id` is both an FK and `UNIQUE`, enforcing no more than one delivery record per order.
- `MENU_ITEM.menu_id`, order line snapshots, payment attempts, and status timestamps retain history while allowing the current catalog and workflow to evolve.

## Normalization notes

Each table describes one entity or relationship, and non-key attributes depend on that table's key. Customer contact details are not repeated in orders; menu item catalog attributes live in `MENU_ITEM`; payment attempts and deliveries are separate from order header data. `ORDER_ITEM` intentionally stores snapshots because the historic name and price are facts about the transaction, not dependent on the current menu price. Order totals are retained as transaction snapshots for receipts; they should be calculated and validated from line and fee values when an order is placed. This structure is designed for 3NF with those deliberate historical snapshot fields.
