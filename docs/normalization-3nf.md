# Normalization analysis of the SQLite schema

This analysis uses the actual tables and columns in [`database/sqlite/schema.sql`](../database/sqlite/schema.sql). It does not add entities or assume business dependencies that are absent from the schema.

## 1. Initial unnormalized form (UNF)

Imagine recording the seeded order `1001` in a single sheet. The customer, restaurant, delivery destination, line items, payment attempts, and delivery details all appear in one order record. To keep two items or several payment attempts together, the row contains nested lists or repeated columns:

```text
ORDER_UNF(
  order_id = 1001,
  placed_at = '2026-04-08 12:15:00',
  customer = {customer_id: 1, full_name: 'Aarav Sharma', email: 'aarav.sharma@example.com'},
  restaurant = {restaurant_id: 1, name: 'Cedar & Spice', address_id: 3},
  delivery_address = {line1: '12 Lake View Road', city: 'Bengaluru', postal_code: '560001'},
  items = [
    {menu_item_id: 1, name: 'Paneer Tikka Bowl', price: 285.00, quantity: 1},
    {menu_item_id: 3, name: 'Gulab Jamun', price: 110.00, quantity: 1}
  ],
  payment_attempts = [
    {provider: 'UPI', provider_reference: 'UPI-20260408-1001-A', amount: 449.75, status: 'succeeded'}
  ],
  delivery = {delivery_id: 1, partner_id: 1, status: 'delivered'}
)
```

In a relational table, the nested objects and lists above are not atomic values. Flattening them into repeated columns such as `item1_name`, `item2_name`, or `payment1_status` creates an arbitrary limit and leaves unused columns. Flattening into one row per item while repeating all other order/customer/payment/delivery values creates duplication and can multiply rows when independent lists are combined.

### UNF anomalies

- **Update:** A customer email or restaurant name repeated on many order rows can be changed inconsistently.
- **Insert:** A restaurant, address, menu, or delivery partner cannot be recorded independently if the only storage is an order sheet.
- **Delete:** Removing the last order that mentions a customer or restaurant can remove its only stored profile values.
- **Query:** Lists and repeated columns make joins, filtering, counts, constraints, and aggregations unreliable.

## 2. First Normal Form (1NF)

1NF requires one atomic value per column, no repeating groups, and a primary key that identifies each row.

### Atomic values and repeating groups

The actual schema uses one row per fact:

- One customer profile per `customer` row.
- One postal/geographic address per `address` row.
- One customer/address association per `customer_address` row.
- One menu item per `menu_item` row.
- One purchased line per `order_item` row.
- One payment attempt per `payment` row.
- One delivery fulfillment record per `delivery` row.

The order 1001 example becomes two atomic item rows:

| order_item_id (PK) | order_id (FK) | menu_item_id (FK) | item_name_snapshot | unit_price_snapshot | quantity | line_total |
|---:|---:|---:|---|---:|---:|---:|
| 1 | 1001 | 1 | Paneer Tikka Bowl | 285.00 | 1 | 285.00 |
| 2 | 1001 | 3 | Gulab Jamun | 110.00 | 1 | 110.00 |

Each cell contains one value; an item list is not stored inside `orders`. The customer’s two saved addresses are likewise separate `customer_address` association rows.

### Primary keys in 1NF

The schema’s 1NF row identifiers are `customer_id`, `address_id`, `restaurant_id`, `menu_id`, `menu_item_id`, `order_id`, `order_item_id`, `payment_id`, `delivery_partner_id`, and `delivery_id`. `customer_address` uses its actual composite primary key `(customer_id, address_id)`. SQLite declares generated identifiers as `INTEGER PRIMARY KEY AUTOINCREMENT` and the association key as two non-null integer columns.

## 3. Second Normal Form (2NF)

2NF requires 1NF and that every non-key attribute depend on the whole candidate key, not only part of a composite key. A partial dependency can only occur when a candidate key has multiple columns.

### Actual composite-key example: `customer_address`

The actual table has:

```text
customer_address(
  customer_id PK/FK,
  address_id PK/FK,
  label,
  is_default,
  added_at
)
```

Its functional dependency is:

```text
(customer_id, address_id) -> label, is_default, added_at
```

`label` and `is_default` describe how this customer associates with this address. The schema does not define either `customer_id -> label` or `address_id -> label`; the metadata belongs to the pair. The table therefore has no partial dependency on either component of its composite key.

The customer profile fields depend on `customer_id` and are in `customer`; postal fields depend on `address_id` and are in `address`. They are not copied into the association table. This separation removes the partial-dependency pattern that would exist in a flattened address sheet:

```text
FlattenedCustomerAddress(customer_id, address_id, customer_email, address_city, label)
customer_id -> customer_email                 -- depends on only part of the pair
address_id  -> address_city                   -- depends on only part of the pair
(customer_id, address_id) -> label            -- depends on the whole pair
```

The flattened relation above is an explanatory pre-normalization example. `customer_email` and `address_city` are not columns of the actual `customer_address` table.

### Full dependency in order lines

`order_item` has the single-column primary key `order_item_id`, so it cannot have a partial dependency on a composite primary key. The schema does not declare `(order_id, menu_item_id)` as a key and allows separate lines for the same menu item. Its declared-key dependency is:

```text
order_item_id -> order_id, menu_item_id, item_name_snapshot,
                 unit_price_snapshot, quantity, line_total, special_instructions
```

The order-level facts are in `orders`; current catalog facts are in `menu_item`. `item_name_snapshot` and `unit_price_snapshot` belong to this particular purchased line and can differ from current catalog values. They are not evidence of a partial dependency.

Other entity tables use single-column primary keys, so partial dependency is not applicable to those tables. Their non-key attributes must still be checked for transitive dependencies in 3NF.

## 4. Third Normal Form (3NF)

3NF requires 2NF and no non-key attribute to depend on another non-key attribute instead of directly on a key. The schema separates profiles and independent business entities so their attributes are stored with their own primary keys.

### Before-and-after example: customer and restaurant data

**Before (flattened order row):**

```text
ORDER_FLAT(order_id, customer_id, customer_email, restaurant_id, restaurant_name, ...)
order_id -> customer_id -> customer_email
order_id -> restaurant_id -> restaurant_name
```

`customer_email` and `restaurant_name` are transitively dependent on `order_id` through non-key IDs.

**After (actual tables):**

```text
orders(order_id PK, customer_id FK, restaurant_id FK, ...)
customer(customer_id PK, email UNIQUE, ...)
restaurant(restaurant_id PK, address_id FK, name, ...)
```

The order stores only its customer and restaurant foreign keys. Customer email lives in `customer`; restaurant name and location FK live in `restaurant`.

### Other transitive-dependency reductions

- `menu_item` stores `menu_id`, while `menu` stores `restaurant_id`. The restaurant ID and its attributes are not duplicated in each menu item.
- `delivery` stores `delivery_partner_id`, while partner name, phone, vehicle, and status live in `delivery_partner`.
- `payment` stores `order_id`; customer and restaurant profiles are reached through `orders`, not repeated on each payment attempt.
- `order_item` stores a nullable `menu_item_id` plus purchase-time snapshots. Current catalog name, description, price, availability, and category remain in `menu_item`.
- `customer_address` stores the association and its pair-specific label/default metadata, not copies of customer contact data or address text.

## 5. Table-by-table normalization analysis

`PK` means primary key; `FK` means foreign key; `UK` means unique key. The listed attributes match `database/sqlite/schema.sql`.

| Actual table | Key and functional dependencies | Normalization analysis |
|---|---|---|
| `customer` | `customer_id PK -> full_name, email, phone, created_at, is_active`; `email UK -> customer_id, full_name, phone, created_at, is_active` | One customer profile per row. Address and order data are references elsewhere, not repeated groups. No non-key profile attribute is used to determine another stored profile attribute. |
| `address` | `address_id PK -> line1, line2, city, region, postal_code, country_code, latitude, longitude, created_at` | One address per row. The schema does not assert extra dependencies such as `postal_code -> city`; none are assumed here. Customer and restaurant associations use FKs. |
| `customer_address` | `(customer_id, address_id) PK -> label, is_default, added_at`; both key parts are FKs | Associative table for customer/address M:N. Association metadata depends on the whole composite key. A partial unique index allows at most one row per customer with `is_default = 1`; this is an integrity rule, not a new entity. |
| `restaurant` | `restaurant_id PK -> address_id, name, phone, email, cuisine_type, opens_at, closes_at, is_active, created_at` | Restaurant profile is independent of orders and menus. Registered address details are kept in `address`. Restaurant name is not declared unique. |
| `menu` | `menu_id PK -> restaurant_id, name, valid_from, valid_to, is_active` | A menu belongs to one restaurant through an FK. Restaurant profile details are not duplicated on the menu. |
| `menu_item` | `menu_item_id PK -> menu_id, name, description, current_price, is_available, category` | Current catalog details live here. Menu’s restaurant relationship remains in `menu`; catalog facts do not repeat on order header rows. |
| `orders` | `order_id PK -> customer_id, restaurant_id, status, placed_at, accepted_at, ready_at, completed_at, delivery-address snapshot, subtotal, delivery_fee, tax_amount, total_amount, currency_code` | Transaction header references customer and restaurant. Profile fields do not repeat. Delivery destination is copied as an order-time snapshot by design, so later edits to a saved address do not rewrite an existing order. |
| `order_item` | `order_item_id PK -> order_id, menu_item_id, item_name_snapshot, unit_price_snapshot, quantity, line_total, special_instructions` | One purchased line per row, with historical name/price values. The schema does not declare `(order_id, menu_item_id)` unique. `line_total` is derivable from price and quantity; see the strict-3NF note below. |
| `payment` | `payment_id PK -> order_id, provider, provider_reference, amount, currency_code, status, attempted_at, settled_at`; `UNIQUE(provider, provider_reference)` applies when reference is non-null | Each payment attempt is an independent row, allowing retries. Payment values are not embedded in orders or item lines. The provider/reference uniqueness constraint is composite, not a dependency on either column alone. |
| `delivery_partner` | `delivery_partner_id PK -> full_name, phone, vehicle_type, status, joined_at`; `phone UK -> delivery_partner_id, full_name, vehicle_type, status, joined_at` | Partner profile is kept independently of deliveries. Partner phone is unique. Delivery rows reference the partner rather than repeating partner details. |
| `delivery` | `delivery_id PK -> order_id, delivery_partner_id, status, assigned_at, picked_up_at, delivered_at, pickup_notes, dropoff_notes`; `order_id UK` also determines all delivery attributes | Fulfillment lifecycle is separated from order/payment facts. Unique `order_id` enforces at most one delivery row per order; partner assignment is nullable until assigned. |

## 6. Important functional dependencies

The dependencies below use declared keys and unique constraints, plus the documented transactional facts. They do not assume undeclared uniqueness for restaurant names, menu item names, or `(order_id, menu_item_id)`.

```text
customer_id -> customer profile columns
email -> customer_id and customer profile columns                 (UNIQUE email)
address_id -> address columns
(customer_id, address_id) -> label, is_default, added_at          (composite PK)
restaurant_id -> restaurant profile columns
menu_id -> restaurant_id, menu attributes
menu_item_id -> menu_id, current catalog attributes
order_id -> customer_id, restaurant_id, order lifecycle and totals
order_item_id -> order_id, menu_item_id, line snapshot attributes
payment_id -> order_id, payment-attempt attributes
delivery_partner_id -> partner profile columns
delivery_id -> order_id, partner, delivery lifecycle attributes
order_id -> delivery attributes                                    (UNIQUE in delivery)
```

`UNIQUE(provider, provider_reference)` makes a populated provider/reference pair unique. SQLite permits multiple `NULL` values in a unique index, so a null `provider_reference` is not a candidate key.

## 7. Primary keys, foreign keys, and constraints

- A **primary key** identifies one row. The 10 entity tables use integer surrogate keys. `customer_address` uses `(customer_id, address_id)` as its composite key.
- A **foreign key** requires a child reference to identify a parent row. The SQLite schema enables `PRAGMA foreign_keys = ON` for application connections and uses `ON UPDATE RESTRICT ON DELETE RESTRICT`.
- The `order_item.menu_item_id` and `delivery.delivery_partner_id` FKs are nullable because the catalog reference may be retired and delivery assignment may be pending. They still must reference a valid parent when populated.
- **Unique constraints/indexes:** customer email, delivery-partner phone, payment provider/reference pair, and delivery order ID. A partial unique index enforces at most one default saved address per customer.
- **Checks:** non-empty names/email, boolean 0/1 values, valid coordinate ranges and country/currency code casing/length, menu date order, allowed statuses, nonnegative prices/amounts, positive line quantity, rounded monetary arithmetic, and delivery timestamp/assignment rules.
- A row-level constraint cannot guarantee that every order has at least one order item or that `orders.subtotal` equals the sum of all its item lines. The application creates an order and its line rows in one transaction; no cross-row constraint is declared in SQLite.

## 8. Historical price snapshots and strict 3NF qualification

`menu_item.current_price` is the current catalog price. `order_item.unit_price_snapshot` records the price charged at purchase time, and `item_name_snapshot` records the displayed name at that time. Updating a menu price or retiring a catalog item therefore does not rewrite historical receipts. `menu_item_id` is nullable so the snapshot can remain even if the original menu item is later removed through an allowed future maintenance process.

The schema also stores `order_item.line_total`, and `orders.subtotal` / `orders.total_amount`. These values are constrained by arithmetic checks, but they are derivable (`line_total = unit_price_snapshot * quantity`; total is subtotal plus fee and tax). Under a strict interpretation that includes every arithmetic dependency in the functional-dependency set, these columns are controlled redundancy and are not pure 3NF attributes. They are retained as transaction/receipt values in the existing schema and validated with rounded checks. Removing or replacing them with generated/calculated values would change the approved schema, so this document reports the qualification instead of claiming the stored monetary columns are mathematically irredundant.

Apart from those deliberately retained monetary values and order-address snapshots, the entity decomposition stores each profile/catalog/association fact with its owning key and avoids repeating independent customer, restaurant, menu, payment, partner, and address facts across order rows.

## 9. Validation against the actual SQLite schema

Validation was performed against the configured local `food_delivery.db` using SQLAlchemy and SQLite `PRAGMA` metadata:

- The database contains exactly these 11 tables: `customer`, `address`, `customer_address`, `restaurant`, `menu`, `menu_item`, `orders`, `order_item`, `payment`, `delivery_partner`, and `delivery`.
- Every column listed in the table-by-table analysis was checked against `PRAGMA table_info`.
- Primary-key columns were checked against `PRAGMA table_info(...).pk`; the composite `(customer_id, address_id)` key was confirmed.
- Foreign-key columns and targets were checked against `PRAGMA foreign_key_list`; all 12 references match the documented relationships.
- The actual unique indexes and check clauses were reviewed from `sqlite_master` and the SQLite schema source. No absent columns, keys, or relationships are asserted in this document.
