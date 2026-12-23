# Business workflow and data model

## End-to-end workflow

1. **Customer setup:** A customer account is created and one or more delivery addresses are saved. A restaurant also has a business location stored as an address.
2. **Restaurant and menu publishing:** A restaurant publishes one or more menus. Each menu contains menu items with names, descriptions, prices, availability, and optional dietary/category details.
3. **Order placement:** The customer chooses a restaurant, selects one or more items from its menu, and submits an order for a saved delivery address. The order records the address and item prices as snapshots so later edits to profile addresses or menu prices do not rewrite history.
4. **Order acceptance and preparation:** The restaurant accepts or rejects the order and updates its preparation status. The order has an explicit lifecycle status and timestamps.
5. **Payment:** A payment attempt is recorded for the order. Failed attempts remain in history; an order may therefore have multiple payment records, while successful payment state is represented on the payment record.
6. **Delivery assignment and fulfillment:** A delivery is created for an accepted order and may be assigned to a delivery partner. Assignment may be pending, and partner availability can change independently. Pickup and dropoff timestamps support delivery-time analysis.
7. **Completion or cancellation:** Order, payment, and delivery statuses record their own lifecycle outcomes. Cancellation/refund policy and status transition rules should be defined before implementation.

## Modeling decisions

- One order is placed with one restaurant. A multi-restaurant cart is represented as separate orders, which keeps restaurant fulfillment and delivery assignment clear.
- `Menu_Item` is a line in a particular menu, rather than a globally shared product. This allows different menus to have their own item name, price, and availability.
- Order item rows retain an item name and unit-price snapshot. The referenced menu item is nullable so historical orders can remain intact if a menu item is retired.
- `Address` stores an address record. `Customer_Address` associates saved addresses with customers and supports optional labels/default selection. An order copies delivery address fields into a snapshot, so later address edits do not alter order history.
- Restaurant has one registered address. If multiple branches are needed later, introduce `Restaurant_Location` and have menus/orders refer to a location.
- Payment attempts are separate from order status. Delivery is a separate record because an accepted order may be awaiting assignment and delivery has its own timeline.
- Amounts should use fixed precision (for example, `DECIMAL(10,2)`), not floating point. Currency should be explicit at the order/payment level if more than one currency is supported.

## Participation and cardinality summary

| Relationship | Cardinality | Participation |
|---|---|---|
| Restaurant to Address (registered location) | Restaurant 1:1 Address; an address may be used by 0..N restaurants | Restaurant must have one address; address participation is optional |
| Customer to Address through Customer_Address | Customer 0..N addresses; Address 0..N customers | Optional on both sides; each association row requires both parents |
| Restaurant to Menu | 1:N | Every menu belongs to exactly one restaurant; a restaurant may have no menus yet |
| Menu to Menu_Item | 1:N | Every menu item belongs to exactly one menu; a menu may be empty while being drafted |
| Customer to Orders | 1:N | Every order has exactly one customer; a customer may have no orders |
| Restaurant to Orders | 1:N | Every order has exactly one restaurant; a restaurant may have no orders |
| Orders to Order_Item | 1:N | An order must contain at least one item at submission; draft orders may temporarily have zero |
| Menu_Item to Order_Item | 1:N | An order item references zero or one current menu item; a menu item can appear in many order rows |
| Orders to Payment | 1:N | An order may have zero or many attempts; every payment attempt belongs to one order |
| Orders to Delivery | 1:0..1 | Delivery is optional before fulfillment; each delivery belongs to one order |
| Delivery_Partner to Delivery | 1:N | A delivery may be unassigned; once assigned it has one partner; a partner can fulfill many deliveries over time |

Customer and menu item are many-to-many through `Orders`/`Order_Item` (an order is the transaction header and `Order_Item` is the associative line entity). Customer and restaurant are also indirectly many-to-many through orders.

## Keys and constraints

Every entity uses a surrogate integer primary key except the customer-address association, which uses the composite primary key `(customer_id, address_id)`. Foreign keys point from child rows to parent primary keys. Unique constraints should protect natural identifiers such as customer email, restaurant name/slug as appropriate, and menu-item identity within its menu if the business requires it. Check constraints should limit positive prices/quantities and valid rating ranges. Status values should be constrained with enums or lookup tables consistently.

The ER diagram is in [`er-diagram/food_delivery.mmd`](er-diagram/food_delivery.mmd). The proposed relational schemas are in [`relational-schema.md`](relational-schema.md).
