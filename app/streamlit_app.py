"""Streamlit application for browsing, ordering, and tracking food deliveries."""

from __future__ import annotations

from decimal import Decimal
import os
from pathlib import Path
import sys

# Streamlit may put the script's directory (app/) on sys.path instead of the
# project root. Add the parent directory so `app.*` imports work consistently.
PROJECT_ROOT = Path(__file__).resolve().parent.parent
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

import pandas as pd
import plotly.express as px
import streamlit as st
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app.db import DatabaseConfigurationError, get_app_pricing, get_engine
from app import repository


st.set_page_config(page_title="Food Delivery Tracker", page_icon="🍽️", layout="wide")


def money(value: object, currency: str = "INR") -> str:
    try:
        return f"{currency} {float(value or 0):,.2f}"
    except (TypeError, ValueError):
        return f"{currency} 0.00"


def display_table(rows: list[dict], *, hide: list[str] | None = None) -> None:
    if not rows:
        st.info("No records found.")
        return
    frame = pd.DataFrame(rows)
    if hide:
        frame = frame.drop(columns=[column for column in hide if column in frame.columns])
    st.dataframe(frame, use_container_width=True, hide_index=True)


def render_dashboard(engine) -> None:
    st.title("Delivery dashboard")
    metrics = repository.dashboard_metrics(engine)
    col_orders, col_revenue, col_customers = st.columns(3)
    col_orders.metric("Total orders", f"{int(metrics['total_orders']):,}")
    col_revenue.metric("Completed order revenue (INR)", money(metrics["revenue"]))
    col_customers.metric("Active customers", f"{int(metrics['active_customers']):,}")

    rows = repository.dashboard_daily_orders(engine)
    total_orders = int(metrics["total_orders"])
    if total_orders == 0:
        st.info("There are no orders in the database yet. Place an order or load the seed data to see activity.")
    elif rows:
        frame = pd.DataFrame(rows)
        chart = px.bar(frame, x="order_date", y="order_count", title="Orders per day · last 14 days",
                       labels={"order_date": "Order date", "order_count": "Orders"})
        st.plotly_chart(chart, use_container_width=True)
    else:
        st.info("No orders were placed in the last 14 days. Earlier orders are still included in the total above.")


def render_customers(engine) -> None:
    st.title("Customers")
    search = st.text_input("Search by name, email, or phone", key="customer_search")
    customers = repository.search_customers(engine, search.strip())
    display_table(customers)
    if customers:
        selected_id = st.selectbox(
            "View saved addresses",
            options=[int(customer["customer_id"]) for customer in customers],
            format_func=lambda cid: next(
                f"{customer['full_name']} · {customer['email']}" for customer in customers
                if int(customer["customer_id"]) == cid
            ),
            key="customer_address_view_id",
        )
        addresses = repository.customer_addresses(engine, selected_id)
        st.subheader("Saved addresses")
        display_table(addresses, hide=["address_id"])


def render_restaurants(engine) -> None:
    st.title("Restaurants and menus")
    restaurants = repository.list_restaurants(engine)
    if not restaurants:
        st.info("No active restaurants are available.")
        return
    restaurant_id = st.selectbox(
        "Restaurant",
        options=[int(row["restaurant_id"]) for row in restaurants],
        format_func=lambda rid: next(
            f"{row['name']} · {row.get('cuisine_type') or 'Cuisine not listed'} · {row.get('city') or ''}"
            for row in restaurants if int(row["restaurant_id"]) == rid
        ),
    )
    menu = repository.list_menu_items(engine, restaurant_id)
    st.subheader("Available menu items")
    display_table(menu, hide=["menu_item_id", "menu_id"])


def render_order_placement(engine) -> None:
    st.title("Place an order")
    st.caption("The order uses current menu prices and a saved delivery address for the selected customer.")
    customers = repository.search_customers(engine, active_only=True)
    restaurants = repository.list_restaurants(engine)
    if not customers:
        st.info("Add or load a customer in the database before placing an order.")
        return
    if not restaurants:
        st.info("There are no active restaurants available to order from.")
        return

    customer_id = st.selectbox(
        "Customer", [int(row["customer_id"]) for row in customers],
        format_func=lambda cid: next(
            f"{row['full_name']} · {row['email']}" for row in customers if int(row["customer_id"]) == cid
        ), key="new_order_customer",
    )
    addresses = repository.customer_addresses(engine, customer_id)
    if not addresses:
        st.warning("This customer has no saved address. Add an address association before ordering.")
        return
    address_id = st.selectbox(
        "Delivery address", [int(row["address_id"]) for row in addresses],
        format_func=lambda aid: next(
            f"{row.get('label') or 'Address'}: {row['line1']}, {row['city']} {row['postal_code']}"
            for row in addresses if int(row["address_id"]) == aid
        ), key="new_order_address",
    )
    restaurant_id = st.selectbox(
        "Restaurant", [int(row["restaurant_id"]) for row in restaurants],
        format_func=lambda rid: next(row["name"] for row in restaurants if int(row["restaurant_id"]) == rid),
        key="new_order_restaurant",
    )
    items = repository.list_menu_items(engine, restaurant_id)
    if not items:
        st.info("This restaurant has no currently available menu items.")
        return
    item_ids = [int(row["menu_item_id"]) for row in items]
    selected_item_ids = st.multiselect(
        "Choose menu items", item_ids,
        format_func=lambda item_id: next(
            f"{item['name']} · {money(item['current_price'])}"
            for item in items if int(item["menu_item_id"]) == item_id
        ), key="new_order_items",
    )
    if not selected_item_ids:
        st.info("Select one or more items to enter quantities and submit the order.")
        return

    quantities: dict[int, int] = {}
    with st.form("submit_order_form"):
        st.subheader("Quantities")
        item_by_id = {int(item["menu_item_id"]): item for item in items}
        for item_id in selected_item_ids:
            item = item_by_id[item_id]
            quantities[item_id] = st.number_input(
                f"{item['name']} quantity", min_value=1, max_value=99, value=1, step=1,
                key=f"order_quantity_{item_id}",
            )
        submitted = st.form_submit_button("Place order", type="primary")
    if submitted:
        try:
            fee, tax_rate = get_app_pricing()
            order_id = repository.create_order(
                engine,
                customer_id=customer_id,
                restaurant_id=restaurant_id,
                address_id=address_id,
                item_quantities={int(key): int(value) for key, value in quantities.items()},
                delivery_fee=Decimal(str(fee)),
                tax_rate=Decimal(str(tax_rate)),
            )
            st.success(f"Order #{order_id} was placed. Its status is now **placed**.")
        except (ValueError, DatabaseConfigurationError) as exc:
            st.error(str(exc))


def render_tracking(engine) -> None:
    st.title("Order history and tracking")
    customers = repository.search_customers(engine)
    if not customers:
        st.info("No customers are available.")
        return
    customer_id = st.selectbox(
        "Customer order history", [int(row["customer_id"]) for row in customers],
        format_func=lambda cid: next(
            f"{row['full_name']} · {row['email']}" for row in customers if int(row["customer_id"]) == cid
        ), key="history_customer_id",
    )
    history = repository.customer_order_history(engine, customer_id)
    st.subheader("Order history")
    display_table(history)
    if history:
        st.subheader("Track an order")
        order_id = st.selectbox(
            "Order", [int(row["order_id"]) for row in history],
            format_func=lambda oid: next(
                f"#{row['order_id']} · {row['restaurant_name']} · {row['status']} · {row['placed_at']}"
                for row in history if int(row["order_id"]) == oid
            ), key="tracked_order_id",
        )
        tracking = repository.order_tracking(engine, order_id)
        if tracking:
            st.markdown(f"### Order #{tracking['order_id']} · {tracking['order_status'].replace('_', ' ').title()}")
            st.write(f"**Restaurant:** {tracking['restaurant_name']} · **Customer:** {tracking['customer_name']}")
            st.write(f"**Placed:** {tracking['placed_at']} · **Total:** {money(tracking['total_amount'], tracking['currency_code'])}")
            steps = ["placed", "accepted", "preparing", "ready", "out_for_delivery", "completed"]
            if tracking["order_status"] == "cancelled":
                st.error("This order was cancelled.")
            elif tracking["order_status"] == "rejected":
                st.error("The restaurant rejected this order.")
            else:
                current = tracking["order_status"]
                progress_index = steps.index(current) if current in steps else 0
                st.progress((progress_index + 1) / len(steps), text=current.replace("_", " ").title())
            if tracking.get("delivery_status"):
                partner = tracking.get("delivery_partner_name") or "Awaiting partner assignment"
                st.write(f"**Delivery:** {tracking['delivery_status'].replace('_', ' ').title()} · **Partner:** {partner}")
                if tracking.get("delivery_partner_phone"):
                    st.write(f"**Partner phone:** {tracking['delivery_partner_phone']} ({tracking.get('vehicle_type') or 'Vehicle not listed'})")
                st.write(
                    f"**Pickup:** {tracking.get('picked_up_at') or 'Pending'} · "
                    f"**Delivered:** {tracking.get('delivered_at') or 'Pending'}"
                )


def render_analytics(engine) -> None:
    st.title("Restaurant analytics")
    rows = repository.restaurant_analytics(engine)
    display_table(rows)
    if rows:
        frame = pd.DataFrame(rows)
        chart = px.bar(frame, x="name", y="revenue", title="Completed-order revenue by restaurant",
                       labels={"name": "Restaurant", "revenue": "Revenue (INR)"})
        st.plotly_chart(chart, use_container_width=True)
    popular = repository.restaurant_menu_sales(engine)
    st.subheader("Popular items in completed orders")
    display_table(popular)
    if popular:
        chart = px.bar(pd.DataFrame(popular), x="item_name_snapshot", y="units_sold", color="restaurant_name",
                       title="Completed-order units sold",
                       labels={"item_name_snapshot": "Purchased item name", "units_sold": "Units sold"})
        st.plotly_chart(chart, use_container_width=True)


def render_delivery(engine) -> None:
    st.title("Delivery performance")
    rows = repository.delivery_analytics(engine)
    display_table(rows)
    chart_rows = [row for row in rows if row.get("avg_delivery_minutes") is not None]
    if chart_rows:
        chart = px.bar(pd.DataFrame(chart_rows), x="full_name", y="avg_delivery_minutes",
                       title="Average pickup-to-delivery time by partner",
                       labels={"full_name": "Delivery partner", "avg_delivery_minutes": "Minutes"})
        st.plotly_chart(chart, use_container_width=True)
    st.caption("Delivery time is measured from pickup to delivery. Partners without a completed timed delivery have no average.")


def main() -> None:
    st.sidebar.title("Food Delivery")
    st.sidebar.caption("Online Food Delivery Database Management System")
    page = st.sidebar.radio(
        "Go to",
        ["Dashboard", "Customers", "Restaurants & menus", "Place an order", "Order history & tracking", "Restaurant analytics", "Delivery performance"],
    )
    try:
        engine = get_engine()
        with engine.connect() as connection:
            connection.execute(text("SELECT 1"))
    except (DatabaseConfigurationError, SQLAlchemyError) as exc:
        st.title("Food Delivery Tracker")
        backend = os.getenv("DB_BACKEND", "sqlite").strip().lower()
        st.error(f"Could not connect to the configured {backend} database.")
        st.write(str(exc))
        if backend == "sqlite":
            st.markdown("Check that the SQLite file path is writable and initialize the local schema and sample data.")
            st.code("python database/init_db.py")
        else:
            st.markdown("Check that MySQL is running, `.env` contains valid credentials, and the schema has been installed.")
            st.code("mysql -u your_mysql_user -p < database/schema/schema.sql\nmysql -u your_mysql_user -p < database/seeds/seed_data.sql")
        st.stop()

    pages = {
        "Dashboard": render_dashboard,
        "Customers": render_customers,
        "Restaurants & menus": render_restaurants,
        "Place an order": render_order_placement,
        "Order history & tracking": render_tracking,
        "Restaurant analytics": render_analytics,
        "Delivery performance": render_delivery,
    }
    try:
        pages[page](engine)
    except SQLAlchemyError as exc:
        st.error("A database operation failed. Check the connection and schema, then try again.")
        st.exception(exc)


if __name__ == "__main__":
    main()
