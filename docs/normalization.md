# Database normalization

This document normalizes the food delivery data from a single order-entry structure to a 3NF relational design. The final structure is a logical design; SQL data types, indexes, constraints, and scripts will be handled in a later implementation phase.

## 1. Initial unnormalized structure (UNF)

A common first draft is one wide order sheet or table with customer, restaurant, delivery, payment, and menu details all in the same row. Repeating item columns might be represented as `item1`, `item2`, and so on, or as a repeating list inside one field.

```text
ORDER_RECORD_UNF(
  order_id,
  order_date,
  customer_id, customer_name, customer_email, customer_phone,
  customer_addresses[{address_id, label, line1, city, postal_code, ...}],
  restaurant_id, restaurant_name, restaurant_phone,
  restaurant_address_id, restaurant_address_line1, restaurant_address_city,
  menu_id, menu_name,
  items[{menu_item_id, item_name, current_price, quantity, line_total}],
  payment_attempts[{provider, reference, amount, status, attempted_at}],
  delivery_id, partner_id, partner_name, partner_phone,
  delivery_status, assigned_at, picked_up_at, delivered_at,
  delivery_address[{line1, city, postal_code, ...}],
  subtotal, delivery_fee, tax_amount, total_amount
)
```

This is unnormalized because several attributes contain lists or repeating groups. A fixed number of item columns would only hide the same issue and impose an arbitrary limit. The wide layout also duplicates customer, restaurant, menu, and partner facts across orders.

### Anomalies in the unnormalized structure

- **Update anomaly:** Changing a restaurant phone or a customer's email requires updating every order row containing that fact. A missed row creates conflicting values.
- **Insertion anomaly:** A restaurant cannot be recorded until it has an order; a menu item cannot be recorded until it appears in an order.
- **Deletion anomaly:** Deleting a customer's last order can accidentally delete the only stored copy of their profile, or deleting an order can remove the only copy of a menu item or restaurant detail.
- **Query anomaly:** Values packed into lists are difficult to filter, aggregate, validate, and join reliably.

## 2. First Normal Form (1NF)

1NF requires each cell to hold one value from its domain and every row to be identifiable. Repeating groups become separate rows. The immediate 1NF representation uses one order-item row per selected item, one payment-attempt row per attempt, and one saved-address association per customer/address pair.

```text
ORDER_LINE_1NF(
  order_id, menu_item_id, order_date,
  customer_id, customer_name, customer_email, customer_phone,
  restaurant_id, restaurant_name, restaurant_phone,
  menu_id, menu_name,
  item_name_snapshot, unit_price_snapshot, quantity, line_total,
  payment_id, provider, provider_reference, payment_amount,
  payment_status, attempted_at,
  delivery_id, partner_id, partner_name, partner_phone,
  delivery_status, assigned_at, picked_up_at, delivered_at,
  delivery_address_snapshot, subtotal, delivery_fee, tax_amount, total_amount
)
```

The candidate key for the item fact is `(order_id, menu_item_id)` if each menu item can appear only once in an order. If the same menu item can appear on multiple separately instructed lines, add a line number or use a surrogate `order_item_id`. A payment attempt and delivery are not properties of an individual item; repeating their values on each order line still causes duplication. Likewise, a customer can have multiple saved addresses, and an order may have multiple payment attempts, so combining these independently repeating collections can multiply rows (for example, two items by two payment attempts gives four combinations). 1NF alone does not eliminate these dependencies or duplication.

## 3. Second Normal Form (2NF)

2NF requires 1NF and no non-key attribute to depend on only part of a composite candidate key. With the composite key `(order_id, menu_item_id)` in the 1NF line relation, the following are partial dependencies:

```text
order_id -> order_date, customer_id, restaurant_id, status, totals, delivery address snapshot
menu_item_id -> current catalog item attributes (when menu_item_id identifies one catalog row)
(order_id, menu_item_id) -> quantity, item_name_snapshot, unit_price_snapshot, line_total
```

Order-level facts depend only on `order_id`, and catalog facts depend only on the menu-item key; neither belongs in every line row. Split the data into entity/transaction relations:

- `Orders` holds order-level facts.
- `Order_Item` holds per-order item facts and purchase-time snapshots.
- `Menu_Item` holds current catalog facts.
- `Payment` holds one row per payment attempt.
- `Delivery` holds fulfillment facts.
- `Customer`, `Restaurant`, `Menu`, `Address`, and `Delivery_Partner` hold their own attributes.
- `Customer_Address` resolves the many-to-many saved-address relationship.

After this decomposition, each non-key attribute in a table depends on the whole key of that table. Snapshot columns in `Order_Item` deliberately depend on the order-item row because they capture the terms at purchase time, while catalog values remain in `Menu_Item`.

## 4. Third Normal Form (3NF)

3NF requires 2NF and no non-key attribute to depend transitively on a key through another non-key attribute. The final design separates facts so customer, restaurant, menu item, payment-provider transaction, and delivery-partner details are stored in their own relations, referenced by keys.

For example, this should not be stored as one relation:

```text
ORDERS(order_id, customer_id, customer_email, restaurant_id, restaurant_name, ...)
```

Given `order_id -> customer_id` and `customer_id -> customer_email`, email is transitively dependent on `order_id`. Store the email only in `Customer`, and keep `customer_id` in `Orders`. The same logic applies to restaurant name/phone, menu item catalog name/current price, and delivery partner name/phone.

The delivery address copied onto `Orders` is a deliberate historical snapshot, not the mutable profile address relation. It records where this order was sent even if the customer later edits or removes the saved address. Likewise, `Order_Item.item_name_snapshot` and `unit_price_snapshot` record the purchase-time terms. These do not replace the current catalog attributes and should not be updated when the catalog changes.

`subtotal`, `delivery_fee`, `tax_amount`, and `total_amount` are transaction-time monetary facts retained for the receipt. Although totals can be calculated from line rows and pricing rules, recomputing them later from changed tax/fee rules could alter history. At placement time, application/database logic should verify the stored amounts against the submitted order calculation. Avoid storing additional derivable values that are not needed as historical facts.

## 5. Functional dependencies

The principal functional dependencies are below. `X -> Y` means that a value of `X` determines exactly one value of `Y` in the relation.

| Relation | Functional dependencies |
|---|---|
| `Customer` | `customer_id -> full_name, email, phone, created_at, is_active`; `email -> customer_id, full_name, phone, created_at, is_active` (email is unique) |
| `Address` | `address_id -> line1, line2, city, region, postal_code, country_code, latitude, longitude, created_at` |
| `Customer_Address` | `(customer_id, address_id) -> label, is_default, added_at` |
| `Restaurant` | `restaurant_id -> address_id, name, phone, email, cuisine_type, opens_at, closes_at, is_active, created_at` |
| `Menu` | `menu_id -> restaurant_id, name, valid_from, valid_to, is_active` |
| `Menu_Item` | `menu_item_id -> menu_id, name, description, current_price, is_available, category` |
| `Orders` | `order_id -> customer_id, restaurant_id, status, order timestamps, delivery address snapshot, monetary totals, currency_code` |
| `Order_Item` | `order_item_id -> order_id, menu_item_id, item_name_snapshot, unit_price_snapshot, quantity, line_total, special_instructions` |
| `Payment` | `payment_id -> order_id, provider, provider_reference, amount, currency_code, status, attempted_at, settled_at` |
| `Delivery_Partner` | `delivery_partner_id -> full_name, phone, vehicle_type, status, joined_at`; `phone -> delivery_partner_id, full_name, vehicle_type, status, joined_at` (phone is unique) |
| `Delivery` | `delivery_id -> order_id, delivery_partner_id, status, assigned_at, picked_up_at, delivered_at, pickup_notes, dropoff_notes`; `order_id -> delivery_id, delivery_partner_id, status, assigned_at, picked_up_at, delivered_at, pickup_notes, dropoff_notes` (`order_id` is unique) |

Where a relation uses the composite key `(customer_id, address_id)`, neither FK alone determines its association metadata. Where an order item uses a surrogate key, `(order_id, menu_item_id)` is not assumed unique; that permits multiple lines for the same item when business needs require it.

## 6. Partial and transitive dependencies

### Partial dependency

A partial dependency occurs when a non-key attribute depends on only part of a composite candidate key. In a line table keyed by `(order_id, menu_item_id)`, `order_date` depends on `order_id` alone. Restaurant name depends on the restaurant identifier, which is itself determined by `order_id`; menu catalog details depend on `menu_item_id` alone. These facts are moved out of the line relation to reach 2NF. A table whose primary key is a single column cannot have a partial dependency on that single-column key, though it can still have transitive dependencies.

### Transitive dependency

A transitive dependency occurs when a key determines a non-key attribute that determines another non-key attribute. For example:

```text
order_id -> restaurant_id -> restaurant_name, restaurant_phone
order_id -> customer_id -> customer_email
delivery_id -> delivery_partner_id -> partner_name, partner_phone
menu_item_id -> menu_id -> restaurant_id
```

The right-hand-side profile/catalog values live in their parent relations. The child relation keeps the FK. This prevents profile edits from requiring updates to every order or delivery.

## 7. Final normalized relational schema (3NF)

`PK` marks the primary key, `FK` a foreign key, `UQ` a unique key, and `NULL` an optional value. Composite keys are shown in parentheses. Order and order-item snapshots are retained intentionally for historical correctness.

```text
CUSTOMER(
  customer_id PK,
  full_name, email UQ, phone, created_at, is_active
)

ADDRESS(
  address_id PK,
  line1, line2, city, region, postal_code, country_code,
  latitude, longitude, created_at
)

CUSTOMER_ADDRESS(
  customer_id PK/FK -> CUSTOMER.customer_id,
  address_id PK/FK -> ADDRESS.address_id,
  label, is_default, added_at
)

RESTAURANT(
  restaurant_id PK,
  address_id FK -> ADDRESS.address_id,
  name, phone, email, cuisine_type, opens_at, closes_at,
  is_active, created_at
)

MENU(
  menu_id PK,
  restaurant_id FK -> RESTAURANT.restaurant_id,
  name, valid_from, valid_to, is_active
)

MENU_ITEM(
  menu_item_id PK,
  menu_id FK -> MENU.menu_id,
  name, description, current_price, is_available, category
)

ORDERS(
  order_id PK,
  customer_id FK -> CUSTOMER.customer_id,
  restaurant_id FK -> RESTAURANT.restaurant_id,
  status, placed_at, accepted_at, ready_at, completed_at,
  delivery_address_line1, delivery_address_line2,
  delivery_city, delivery_region, delivery_postal_code,
  delivery_country_code,
  subtotal, delivery_fee, tax_amount, total_amount, currency_code
)

ORDER_ITEM(
  order_item_id PK,
  order_id FK -> ORDERS.order_id,
  menu_item_id NULL/FK -> MENU_ITEM.menu_item_id,
  item_name_snapshot, unit_price_snapshot, quantity, line_total,
  special_instructions
)

PAYMENT(
  payment_id PK,
  order_id FK -> ORDERS.order_id,
  provider, provider_reference, amount, currency_code,
  status, attempted_at, settled_at
)

DELIVERY_PARTNER(
  delivery_partner_id PK,
  full_name, phone UQ, vehicle_type, status, joined_at
)

DELIVERY(
  delivery_id PK,
  order_id UQ/FK -> ORDERS.order_id,
  delivery_partner_id NULL/FK -> DELIVERY_PARTNER.delivery_partner_id,
  status, assigned_at, picked_up_at, delivered_at,
  pickup_notes, dropoff_notes
)
```

## 8. How the decomposition prevents anomalies

- Customer, restaurant, partner, and catalog facts each have one authoritative row. Their updates do not require rewriting historical orders.
- Restaurants, menus, menu items, addresses, and delivery partners can be added before any order exists, avoiding insertion dependence on a transaction.
- Removing an order does not erase customer or restaurant profiles. Parent-row deletion behavior should be chosen explicitly during implementation; historical order rows should generally be retained or archived rather than cascade-deleted.
- One row per order item and payment attempt supports ordinary joins and aggregates without parsing list-valued fields. Independent repeating groups are not cross-multiplied in one relation.
- FKs maintain referential integrity. Unique constraints express true alternate identifiers and the optional one-to-one order/delivery relationship.

The model is at 3NF for the stated dependencies. Specific business rules—such as at most one default saved address per customer, order item belonging to the order's restaurant, one successful payment per order, or valid status transitions—need explicit constraints or transactional validation during SQL implementation; normalization alone does not enforce them.
