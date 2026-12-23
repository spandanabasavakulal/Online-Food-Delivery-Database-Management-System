"""Database reads and transactional order creation."""

from __future__ import annotations

from decimal import Decimal, ROUND_HALF_UP
from typing import Any

from sqlalchemy import Engine, text


CENT = Decimal("0.01")


def _rows(engine: Engine, statement: str, params: dict[str, Any] | None = None) -> list[dict[str, Any]]:
    with engine.connect() as connection:
        return [dict(row) for row in connection.execute(text(statement), params or {}).mappings().all()]


def dashboard_metrics(engine: Engine) -> dict[str, Any]:
    statement = """
        SELECT COUNT(*) AS total_orders,
               COALESCE(SUM(CASE WHEN status = 'completed' AND currency_code = 'INR' THEN total_amount ELSE 0 END), 0) AS revenue,
               (SELECT COUNT(*) FROM customer WHERE is_active = TRUE) AS active_customers
        FROM orders
    """
    with engine.connect() as connection:
        return dict(connection.execute(text(statement)).mappings().one())


def dashboard_daily_orders(engine: Engine) -> list[dict[str, Any]]:
    date_cutoff = "date('now', '-13 days')" if engine.dialect.name == "sqlite" else "CURRENT_DATE - INTERVAL 13 DAY"
    return _rows(engine, """
        SELECT DATE(placed_at) AS order_date, COUNT(*) AS order_count,
               COALESCE(SUM(CASE WHEN status = 'completed' AND currency_code = 'INR' THEN total_amount ELSE 0 END), 0) AS revenue
        FROM orders
        WHERE placed_at >= """ + date_cutoff + """
        GROUP BY DATE(placed_at)
        ORDER BY order_date
    """)


def search_customers(engine: Engine, search: str = "", active_only: bool = False) -> list[dict[str, Any]]:
    return _rows(engine, """
        SELECT customer_id, full_name, email, phone, is_active, created_at
        FROM customer
        WHERE (:active_only = FALSE OR is_active = TRUE)
          AND (:search = '' OR full_name LIKE :pattern OR email LIKE :pattern OR phone LIKE :pattern)
        ORDER BY full_name, customer_id
        LIMIT 200
    """, {"search": search, "pattern": f"%{search}%", "active_only": active_only})


def list_restaurants(engine: Engine, active_only: bool = True) -> list[dict[str, Any]]:
    return _rows(engine, """
        SELECT r.restaurant_id, r.name, r.cuisine_type, r.phone, r.email,
               r.is_active, a.city, a.region
        FROM restaurant AS r
        JOIN address AS a ON a.address_id = r.address_id
        WHERE (:active_only = FALSE OR r.is_active = TRUE)
        ORDER BY r.name
    """, {"active_only": active_only})


def list_menu_items(engine: Engine, restaurant_id: int) -> list[dict[str, Any]]:
    return _rows(engine, """
        SELECT mi.menu_item_id, mi.menu_id, m.name AS menu_name,
               mi.name, mi.description, mi.current_price, mi.category
        FROM menu_item AS mi
        JOIN menu AS m ON m.menu_id = mi.menu_id
        WHERE m.restaurant_id = :restaurant_id
          AND m.is_active = TRUE
          AND mi.is_available = TRUE
          AND (m.valid_from IS NULL OR m.valid_from <= CURRENT_DATE)
          AND (m.valid_to IS NULL OR m.valid_to >= CURRENT_DATE)
        ORDER BY m.name, mi.category, mi.name
    """, {"restaurant_id": restaurant_id})


def customer_addresses(engine: Engine, customer_id: int) -> list[dict[str, Any]]:
    return _rows(engine, """
        SELECT a.address_id, ca.label, ca.is_default,
               a.line1, a.line2, a.city, a.region, a.postal_code, a.country_code
        FROM customer_address AS ca
        JOIN address AS a ON a.address_id = ca.address_id
        WHERE ca.customer_id = :customer_id
        ORDER BY ca.is_default DESC, ca.label, a.address_id
    """, {"customer_id": customer_id})


def customer_order_history(engine: Engine, customer_id: int) -> list[dict[str, Any]]:
    return _rows(engine, """
        SELECT o.order_id, o.placed_at, o.status, o.total_amount, o.currency_code,
               r.name AS restaurant_name, d.status AS delivery_status,
               dp.full_name AS delivery_partner_name, dp.phone AS delivery_partner_phone,
               d.assigned_at, d.picked_up_at, d.delivered_at
        FROM orders AS o
        JOIN restaurant AS r ON r.restaurant_id = o.restaurant_id
        LEFT JOIN delivery AS d ON d.order_id = o.order_id
        LEFT JOIN delivery_partner AS dp ON dp.delivery_partner_id = d.delivery_partner_id
        WHERE o.customer_id = :customer_id
        ORDER BY o.placed_at DESC, o.order_id DESC
        LIMIT 200
    """, {"customer_id": customer_id})


def order_tracking(engine: Engine, order_id: int) -> dict[str, Any] | None:
    rows = _rows(engine, """
        SELECT o.order_id, o.status AS order_status, o.placed_at, o.accepted_at,
               o.ready_at, o.completed_at, o.total_amount, o.currency_code,
               r.name AS restaurant_name, c.full_name AS customer_name,
               d.status AS delivery_status, d.assigned_at, d.picked_up_at, d.delivered_at,
               dp.full_name AS delivery_partner_name, dp.phone AS delivery_partner_phone,
               dp.vehicle_type
        FROM orders AS o
        JOIN restaurant AS r ON r.restaurant_id = o.restaurant_id
        JOIN customer AS c ON c.customer_id = o.customer_id
        LEFT JOIN delivery AS d ON d.order_id = o.order_id
        LEFT JOIN delivery_partner AS dp ON dp.delivery_partner_id = d.delivery_partner_id
        WHERE o.order_id = :order_id
    """, {"order_id": order_id})
    return rows[0] if rows else None


def restaurant_analytics(engine: Engine) -> list[dict[str, Any]]:
    return _rows(engine, """
        SELECT r.restaurant_id, r.name,
               COUNT(o.order_id) AS all_orders,
               SUM(CASE WHEN o.status = 'completed' THEN 1 ELSE 0 END) AS completed_orders,
               COALESCE(SUM(CASE WHEN o.status = 'completed' AND o.currency_code = 'INR' THEN o.total_amount ELSE 0 END), 0) AS revenue,
               ROUND(AVG(CASE WHEN o.status = 'completed' AND o.currency_code = 'INR' THEN o.total_amount END), 2) AS average_completed_order
        FROM restaurant AS r
        LEFT JOIN orders AS o ON o.restaurant_id = r.restaurant_id
        GROUP BY r.restaurant_id, r.name
        ORDER BY revenue DESC, r.name
    """)


def delivery_analytics(engine: Engine) -> list[dict[str, Any]]:
    duration_minutes = (
        "(julianday(d.delivered_at) - julianday(d.picked_up_at)) * 1440"
        if engine.dialect.name == "sqlite"
        else "TIMESTAMPDIFF(SECOND, d.picked_up_at, d.delivered_at) / 60"
    )
    return _rows(engine, """
        SELECT dp.delivery_partner_id, dp.full_name, dp.phone, dp.vehicle_type, dp.status AS partner_status,
               COUNT(d.delivery_id) AS assigned_deliveries,
               SUM(CASE WHEN d.status = 'delivered' THEN 1 ELSE 0 END) AS delivered_count,
               SUM(CASE WHEN d.status = 'failed' THEN 1 ELSE 0 END) AS failed_count,
               ROUND(AVG(CASE WHEN d.status = 'delivered' AND d.picked_up_at IS NOT NULL AND d.delivered_at IS NOT NULL
                              THEN """ + duration_minutes + """ END), 2) AS avg_delivery_minutes
        FROM delivery_partner AS dp
        LEFT JOIN delivery AS d ON d.delivery_partner_id = dp.delivery_partner_id
        GROUP BY dp.delivery_partner_id, dp.full_name, dp.phone, dp.vehicle_type, dp.status
        ORDER BY delivered_count DESC, dp.full_name
    """)


def restaurant_menu_sales(engine: Engine) -> list[dict[str, Any]]:
    return _rows(engine, """
        SELECT r.restaurant_id, r.name AS restaurant_name,
               oi.item_name_snapshot,
               SUM(oi.quantity) AS units_sold,
               SUM(oi.line_total) AS sales
        FROM order_item AS oi
        JOIN orders AS o ON o.order_id = oi.order_id
        JOIN restaurant AS r ON r.restaurant_id = o.restaurant_id
        WHERE o.status = 'completed' AND o.currency_code = 'INR'
        GROUP BY r.restaurant_id, r.name, oi.item_name_snapshot
        ORDER BY units_sold DESC, sales DESC
        LIMIT 20
    """)


def create_order(
    engine: Engine,
    *,
    customer_id: int,
    restaurant_id: int,
    address_id: int,
    item_quantities: dict[int, int],
    delivery_fee: Decimal,
    tax_rate: Decimal,
    currency_code: str = "INR",
) -> int:
    """Create an order and its item/delivery records in one transaction.

    Prices are read from the database inside the transaction; client-supplied prices
    are never accepted. ``item_quantities`` must map menu item IDs to positive counts.
    """
    if not item_quantities:
        raise ValueError("Choose at least one available menu item.")
    if len(item_quantities) > 30:
        raise ValueError("An order can contain at most 30 distinct items.")
    if any(not isinstance(qty, int) or qty < 1 or qty > 99 for qty in item_quantities.values()):
        raise ValueError("Each item quantity must be a whole number from 1 to 99.")
    if delivery_fee < 0 or tax_rate < 0 or tax_rate > 1:
        raise ValueError("Delivery fee or tax configuration is outside the allowed range.")

    ids = list(item_quantities)
    placeholders = ", ".join(f":item_{index}" for index in range(len(ids)))
    params = {f"item_{index}": item_id for index, item_id in enumerate(ids)}
    params["restaurant_id"] = restaurant_id

    with engine.begin() as connection:
        customer = connection.execute(text("""
            SELECT is_active FROM customer WHERE customer_id = :customer_id
        """), {"customer_id": customer_id}).mappings().one_or_none()
        if customer is None or not customer["is_active"]:
            raise ValueError("Select an active customer to place an order.")

        address = connection.execute(text("""
            SELECT a.line1, a.line2, a.city, a.region, a.postal_code, a.country_code
            FROM customer_address AS ca
            JOIN address AS a ON a.address_id = ca.address_id
            WHERE ca.customer_id = :customer_id AND ca.address_id = :address_id
        """), {"customer_id": customer_id, "address_id": address_id}).mappings().one_or_none()
        if address is None:
            raise ValueError("That address is not saved for the selected customer.")

        item_rows = connection.execute(text(f"""
            SELECT mi.menu_item_id, mi.name, mi.current_price
            FROM menu_item AS mi
            JOIN menu AS m ON m.menu_id = mi.menu_id
            JOIN restaurant AS r ON r.restaurant_id = m.restaurant_id
            WHERE mi.menu_item_id IN ({placeholders})
              AND m.restaurant_id = :restaurant_id
              AND m.is_active = TRUE AND mi.is_available = TRUE
              AND r.is_active = TRUE
              AND (m.valid_from IS NULL OR m.valid_from <= CURRENT_DATE)
              AND (m.valid_to IS NULL OR m.valid_to >= CURRENT_DATE)
        """), params).mappings().all()
        items = {int(row["menu_item_id"]): row for row in item_rows}
        if set(items) != set(ids):
            raise ValueError("One or more selected items are no longer available at this restaurant.")

        subtotal = sum(
            (Decimal(str(items[item_id]["current_price"])) * quantity
             for item_id, quantity in item_quantities.items()),
            start=Decimal("0.00"),
        ).quantize(CENT, rounding=ROUND_HALF_UP)
        fee = delivery_fee.quantize(CENT, rounding=ROUND_HALF_UP)
        tax = (subtotal * tax_rate).quantize(CENT, rounding=ROUND_HALF_UP)
        total = subtotal + fee + tax

        order_result = connection.execute(text("""
            INSERT INTO orders (
                customer_id, restaurant_id, status, placed_at,
                delivery_address_line1, delivery_address_line2,
                delivery_city, delivery_region, delivery_postal_code,
                delivery_country_code, subtotal, delivery_fee, tax_amount,
                total_amount, currency_code
            ) VALUES (
                :customer_id, :restaurant_id, 'placed', CURRENT_TIMESTAMP,
                :line1, :line2, :city, :region, :postal_code,
                :country_code, :subtotal, :delivery_fee, :tax_amount,
                :total_amount, :currency_code
            )
        """), {
            "customer_id": customer_id,
            "restaurant_id": restaurant_id,
            "line1": address["line1"], "line2": address["line2"],
            "city": address["city"], "region": address["region"],
            "postal_code": address["postal_code"], "country_code": address["country_code"],
            "subtotal": str(subtotal), "delivery_fee": str(fee), "tax_amount": str(tax),
            "total_amount": str(total), "currency_code": currency_code,
        })
        order_id = int(order_result.lastrowid)

        for item_id, quantity in item_quantities.items():
            item = items[item_id]
            unit_price = Decimal(str(item["current_price"])).quantize(CENT)
            connection.execute(text("""
                INSERT INTO order_item (
                    order_id, menu_item_id, item_name_snapshot,
                    unit_price_snapshot, quantity, line_total
                ) VALUES (
                    :order_id, :menu_item_id, :item_name,
                    :unit_price, :quantity, :line_total
                )
            """), {
                "order_id": order_id,
                "menu_item_id": item_id,
                "item_name": item["name"],
                "unit_price": str(unit_price),
                "quantity": quantity,
                "line_total": str(unit_price * quantity),
            })

        connection.execute(text("""
            INSERT INTO delivery (order_id, status)
            VALUES (:order_id, 'awaiting_assignment')
        """), {"order_id": order_id})
    return order_id
