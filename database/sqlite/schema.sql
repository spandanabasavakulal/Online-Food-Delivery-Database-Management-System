-- Local SQLite schema. MySQL deployment schema remains in database/schema/schema.sql.
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS customer (
    customer_id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name TEXT NOT NULL CHECK (length(trim(full_name)) > 0),
    email TEXT NOT NULL UNIQUE CHECK (length(trim(email)) > 0),
    phone TEXT,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
);

CREATE TABLE IF NOT EXISTS address (
    address_id INTEGER PRIMARY KEY AUTOINCREMENT,
    line1 TEXT NOT NULL,
    line2 TEXT,
    city TEXT NOT NULL,
    region TEXT,
    postal_code TEXT NOT NULL,
    country_code TEXT NOT NULL CHECK (length(country_code) = 2 AND country_code = upper(country_code)),
    latitude NUMERIC CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),
    longitude NUMERIC CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS customer_address (
    customer_id INTEGER NOT NULL,
    address_id INTEGER NOT NULL,
    label TEXT,
    is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
    added_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (customer_id, address_id),
    FOREIGN KEY (customer_id) REFERENCES customer (customer_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (address_id) REFERENCES address (address_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_customer_address_one_default
    ON customer_address (customer_id) WHERE is_default = 1;
CREATE INDEX IF NOT EXISTS idx_customer_address_address ON customer_address (address_id);

CREATE TABLE IF NOT EXISTS restaurant (
    restaurant_id INTEGER PRIMARY KEY AUTOINCREMENT,
    address_id INTEGER NOT NULL,
    name TEXT NOT NULL CHECK (length(trim(name)) > 0),
    phone TEXT,
    email TEXT,
    cuisine_type TEXT,
    opens_at TEXT,
    closes_at TEXT,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (address_id) REFERENCES address (address_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS idx_restaurant_address ON restaurant (address_id);
CREATE INDEX IF NOT EXISTS idx_restaurant_active_name ON restaurant (is_active, name);

CREATE TABLE IF NOT EXISTS menu (
    menu_id INTEGER PRIMARY KEY AUTOINCREMENT,
    restaurant_id INTEGER NOT NULL,
    name TEXT NOT NULL CHECK (length(trim(name)) > 0),
    valid_from TEXT,
    valid_to TEXT,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    CHECK (valid_from IS NULL OR valid_to IS NULL OR valid_to >= valid_from),
    FOREIGN KEY (restaurant_id) REFERENCES restaurant (restaurant_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS idx_menu_restaurant_active ON menu (restaurant_id, is_active);

CREATE TABLE IF NOT EXISTS menu_item (
    menu_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
    menu_id INTEGER NOT NULL,
    name TEXT NOT NULL CHECK (length(trim(name)) > 0),
    description TEXT,
    current_price NUMERIC NOT NULL CHECK (current_price >= 0),
    is_available INTEGER NOT NULL DEFAULT 1 CHECK (is_available IN (0, 1)),
    category TEXT,
    FOREIGN KEY (menu_id) REFERENCES menu (menu_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS idx_menu_item_menu_available ON menu_item (menu_id, is_available);
CREATE INDEX IF NOT EXISTS idx_menu_item_category ON menu_item (category);

CREATE TABLE IF NOT EXISTS orders (
    order_id INTEGER PRIMARY KEY AUTOINCREMENT,
    customer_id INTEGER NOT NULL,
    restaurant_id INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'placed'
        CHECK (status IN ('placed', 'accepted', 'preparing', 'ready', 'out_for_delivery', 'completed', 'cancelled', 'rejected')),
    placed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    accepted_at TEXT,
    ready_at TEXT,
    completed_at TEXT,
    delivery_address_line1 TEXT NOT NULL,
    delivery_address_line2 TEXT,
    delivery_city TEXT NOT NULL,
    delivery_region TEXT,
    delivery_postal_code TEXT NOT NULL,
    delivery_country_code TEXT NOT NULL CHECK (length(delivery_country_code) = 2 AND delivery_country_code = upper(delivery_country_code)),
    subtotal NUMERIC NOT NULL CHECK (subtotal >= 0),
    delivery_fee NUMERIC NOT NULL DEFAULT 0 CHECK (delivery_fee >= 0),
    tax_amount NUMERIC NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    total_amount NUMERIC NOT NULL CHECK (total_amount >= 0),
    currency_code TEXT NOT NULL DEFAULT 'INR' CHECK (length(currency_code) = 3 AND currency_code = upper(currency_code)),
    CHECK (round(total_amount, 2) = round(subtotal + delivery_fee + tax_amount, 2)),
    FOREIGN KEY (customer_id) REFERENCES customer (customer_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (restaurant_id) REFERENCES restaurant (restaurant_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS idx_orders_customer_placed ON orders (customer_id, placed_at);
CREATE INDEX IF NOT EXISTS idx_orders_restaurant_placed ON orders (restaurant_id, placed_at);
CREATE INDEX IF NOT EXISTS idx_orders_status_placed ON orders (status, placed_at);

CREATE TABLE IF NOT EXISTS order_item (
    order_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id INTEGER NOT NULL,
    menu_item_id INTEGER,
    item_name_snapshot TEXT NOT NULL CHECK (length(trim(item_name_snapshot)) > 0),
    unit_price_snapshot NUMERIC NOT NULL CHECK (unit_price_snapshot >= 0),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    line_total NUMERIC NOT NULL CHECK (line_total >= 0),
    special_instructions TEXT,
    CHECK (round(line_total, 2) = round(unit_price_snapshot * quantity, 2)),
    FOREIGN KEY (order_id) REFERENCES orders (order_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (menu_item_id) REFERENCES menu_item (menu_item_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS idx_order_item_order ON order_item (order_id);
CREATE INDEX IF NOT EXISTS idx_order_item_menu_item ON order_item (menu_item_id);

CREATE TABLE IF NOT EXISTS payment (
    payment_id INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id INTEGER NOT NULL,
    provider TEXT NOT NULL,
    provider_reference TEXT,
    amount NUMERIC NOT NULL CHECK (amount >= 0),
    currency_code TEXT NOT NULL DEFAULT 'INR' CHECK (length(currency_code) = 3 AND currency_code = upper(currency_code)),
    status TEXT NOT NULL CHECK (status IN ('pending', 'authorized', 'succeeded', 'failed', 'cancelled', 'refunded')),
    attempted_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    settled_at TEXT,
    CHECK (settled_at IS NULL OR settled_at >= attempted_at),
    UNIQUE (provider, provider_reference),
    FOREIGN KEY (order_id) REFERENCES orders (order_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS idx_payment_order_attempted ON payment (order_id, attempted_at);
CREATE INDEX IF NOT EXISTS idx_payment_status_attempted ON payment (status, attempted_at);

CREATE TABLE IF NOT EXISTS delivery_partner (
    delivery_partner_id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name TEXT NOT NULL CHECK (length(trim(full_name)) > 0),
    phone TEXT NOT NULL UNIQUE,
    vehicle_type TEXT,
    status TEXT NOT NULL DEFAULT 'available' CHECK (status IN ('available', 'busy', 'inactive')),
    joined_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_delivery_partner_status ON delivery_partner (status);

CREATE TABLE IF NOT EXISTS delivery (
    delivery_id INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id INTEGER NOT NULL UNIQUE,
    delivery_partner_id INTEGER,
    status TEXT NOT NULL DEFAULT 'awaiting_assignment'
        CHECK (status IN ('awaiting_assignment', 'assigned', 'picked_up', 'delivered', 'failed', 'cancelled')),
    assigned_at TEXT,
    picked_up_at TEXT,
    delivered_at TEXT,
    pickup_notes TEXT,
    dropoff_notes TEXT,
    CHECK (picked_up_at IS NULL OR assigned_at IS NULL OR picked_up_at >= assigned_at),
    CHECK (delivered_at IS NULL OR picked_up_at IS NULL OR delivered_at >= picked_up_at),
    CHECK (status IN ('awaiting_assignment', 'cancelled') OR delivery_partner_id IS NOT NULL),
    FOREIGN KEY (order_id) REFERENCES orders (order_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (delivery_partner_id) REFERENCES delivery_partner (delivery_partner_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS idx_delivery_partner_status ON delivery (delivery_partner_id, status);
CREATE INDEX IF NOT EXISTS idx_delivery_status_assigned ON delivery (status, assigned_at);
