-- Online Food Delivery Database Management System
-- Target: MySQL 8.0.16+ (CHECK constraints are enforced from 8.0.16)
-- Safe to rerun: tables are created only if absent. This script does not drop data.

CREATE DATABASE IF NOT EXISTS food_delivery_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE food_delivery_db;

CREATE TABLE IF NOT EXISTS customer (
    customer_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(254) NOT NULL,
    phone VARCHAR(30) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (customer_id),
    CONSTRAINT uq_customer_email UNIQUE (email),
    CONSTRAINT chk_customer_email_nonempty CHECK (CHAR_LENGTH(TRIM(email)) > 0),
    CONSTRAINT chk_customer_name_nonempty CHECK (CHAR_LENGTH(TRIM(full_name)) > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS address (
    address_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    line1 VARCHAR(200) NOT NULL,
    line2 VARCHAR(200) NULL,
    city VARCHAR(100) NOT NULL,
    region VARCHAR(100) NULL,
    postal_code VARCHAR(20) NOT NULL,
    country_code CHAR(2) NOT NULL,
    latitude DECIMAL(9,6) NULL,
    longitude DECIMAL(9,6) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (address_id),
    CONSTRAINT chk_address_latitude CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),
    CONSTRAINT chk_address_longitude CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180),
    CONSTRAINT chk_address_country_code CHECK (country_code = UPPER(country_code))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS customer_address (
    customer_id BIGINT UNSIGNED NOT NULL,
    address_id BIGINT UNSIGNED NOT NULL,
    label VARCHAR(50) NULL,
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    added_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    -- MySQL permits multiple NULLs in a unique index: this allows many non-default
    -- addresses while enforcing at most one default address per customer.
    default_customer_id BIGINT UNSIGNED
      GENERATED ALWAYS AS (CASE WHEN is_default THEN customer_id ELSE NULL END) STORED,
    PRIMARY KEY (customer_id, address_id),
    CONSTRAINT uq_customer_address_one_default UNIQUE (default_customer_id),
    CONSTRAINT fk_customer_address_customer FOREIGN KEY (customer_id)
      REFERENCES customer (customer_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_customer_address_address FOREIGN KEY (address_id)
      REFERENCES address (address_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    INDEX idx_customer_address_address (address_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS restaurant (
    restaurant_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    address_id BIGINT UNSIGNED NOT NULL,
    name VARCHAR(150) NOT NULL,
    phone VARCHAR(30) NULL,
    email VARCHAR(254) NULL,
    cuisine_type VARCHAR(80) NULL,
    opens_at TIME NULL,
    closes_at TIME NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (restaurant_id),
    CONSTRAINT fk_restaurant_address FOREIGN KEY (address_id)
      REFERENCES address (address_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    INDEX idx_restaurant_address (address_id),
    INDEX idx_restaurant_active_name (is_active, name),
    CONSTRAINT chk_restaurant_name_nonempty CHECK (CHAR_LENGTH(TRIM(name)) > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS menu (
    menu_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    restaurant_id BIGINT UNSIGNED NOT NULL,
    name VARCHAR(100) NOT NULL,
    valid_from DATE NULL,
    valid_to DATE NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (menu_id),
    CONSTRAINT fk_menu_restaurant FOREIGN KEY (restaurant_id)
      REFERENCES restaurant (restaurant_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    INDEX idx_menu_restaurant_active (restaurant_id, is_active),
    CONSTRAINT chk_menu_dates CHECK (valid_from IS NULL OR valid_to IS NULL OR valid_to >= valid_from),
    CONSTRAINT chk_menu_name_nonempty CHECK (CHAR_LENGTH(TRIM(name)) > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS menu_item (
    menu_item_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    menu_id BIGINT UNSIGNED NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT NULL,
    current_price DECIMAL(10,2) NOT NULL,
    is_available BOOLEAN NOT NULL DEFAULT TRUE,
    category VARCHAR(80) NULL,
    PRIMARY KEY (menu_item_id),
    CONSTRAINT fk_menu_item_menu FOREIGN KEY (menu_id)
      REFERENCES menu (menu_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    INDEX idx_menu_item_menu_available (menu_id, is_available),
    INDEX idx_menu_item_category (category),
    CONSTRAINT chk_menu_item_price CHECK (current_price >= 0),
    CONSTRAINT chk_menu_item_name_nonempty CHECK (CHAR_LENGTH(TRIM(name)) > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS orders (
    order_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    customer_id BIGINT UNSIGNED NOT NULL,
    restaurant_id BIGINT UNSIGNED NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'placed',
    placed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    accepted_at DATETIME NULL,
    ready_at DATETIME NULL,
    completed_at DATETIME NULL,
    delivery_address_line1 VARCHAR(200) NOT NULL,
    delivery_address_line2 VARCHAR(200) NULL,
    delivery_city VARCHAR(100) NOT NULL,
    delivery_region VARCHAR(100) NULL,
    delivery_postal_code VARCHAR(20) NOT NULL,
    delivery_country_code CHAR(2) NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    delivery_fee DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    tax_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total_amount DECIMAL(10,2) NOT NULL,
    currency_code CHAR(3) NOT NULL DEFAULT 'INR',
    PRIMARY KEY (order_id),
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id)
      REFERENCES customer (customer_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_orders_restaurant FOREIGN KEY (restaurant_id)
      REFERENCES restaurant (restaurant_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    INDEX idx_orders_customer_placed (customer_id, placed_at),
    INDEX idx_orders_restaurant_placed (restaurant_id, placed_at),
    INDEX idx_orders_status_placed (status, placed_at),
    CONSTRAINT chk_orders_status CHECK (status IN
      ('placed', 'accepted', 'preparing', 'ready', 'out_for_delivery', 'completed', 'cancelled', 'rejected')),
    CONSTRAINT chk_orders_amounts CHECK
      (subtotal >= 0 AND delivery_fee >= 0 AND tax_amount >= 0 AND total_amount >= 0
       AND total_amount = subtotal + delivery_fee + tax_amount),
    CONSTRAINT chk_orders_currency CHECK (currency_code = UPPER(currency_code)),
    CONSTRAINT chk_orders_country CHECK (delivery_country_code = UPPER(delivery_country_code))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS order_item (
    order_item_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    menu_item_id BIGINT UNSIGNED NULL,
    item_name_snapshot VARCHAR(150) NOT NULL,
    unit_price_snapshot DECIMAL(10,2) NOT NULL,
    quantity INT UNSIGNED NOT NULL,
    line_total DECIMAL(10,2) NOT NULL,
    special_instructions VARCHAR(500) NULL,
    PRIMARY KEY (order_item_id),
    CONSTRAINT fk_order_item_order FOREIGN KEY (order_id)
      REFERENCES orders (order_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_order_item_menu_item FOREIGN KEY (menu_item_id)
      REFERENCES menu_item (menu_item_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    INDEX idx_order_item_order (order_id),
    INDEX idx_order_item_menu_item (menu_item_id),
    CONSTRAINT chk_order_item_quantity CHECK (quantity > 0),
    CONSTRAINT chk_order_item_prices CHECK
      (unit_price_snapshot >= 0 AND line_total >= 0
       AND line_total = unit_price_snapshot * quantity),
    CONSTRAINT chk_order_item_name_nonempty CHECK (CHAR_LENGTH(TRIM(item_name_snapshot)) > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payment (
    payment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    provider VARCHAR(60) NOT NULL,
    provider_reference VARCHAR(150) NULL,
    amount DECIMAL(10,2) NOT NULL,
    currency_code CHAR(3) NOT NULL DEFAULT 'INR',
    status VARCHAR(30) NOT NULL,
    attempted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    settled_at DATETIME NULL,
    PRIMARY KEY (payment_id),
    CONSTRAINT fk_payment_order FOREIGN KEY (order_id)
      REFERENCES orders (order_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    INDEX idx_payment_order_attempted (order_id, attempted_at),
    INDEX idx_payment_status_attempted (status, attempted_at),
    UNIQUE KEY uq_payment_provider_reference (provider, provider_reference),
    CONSTRAINT chk_payment_amount CHECK (amount >= 0),
    CONSTRAINT chk_payment_status CHECK (status IN
      ('pending', 'authorized', 'succeeded', 'failed', 'cancelled', 'refunded')),
    CONSTRAINT chk_payment_settled_at CHECK (settled_at IS NULL OR settled_at >= attempted_at),
    CONSTRAINT chk_payment_currency CHECK (currency_code = UPPER(currency_code))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS delivery_partner (
    delivery_partner_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(30) NOT NULL,
    vehicle_type VARCHAR(50) NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'available',
    joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (delivery_partner_id),
    CONSTRAINT uq_delivery_partner_phone UNIQUE (phone),
    INDEX idx_delivery_partner_status (status),
    CONSTRAINT chk_delivery_partner_status CHECK (status IN ('available', 'busy', 'inactive')),
    CONSTRAINT chk_delivery_partner_name_nonempty CHECK (CHAR_LENGTH(TRIM(full_name)) > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS delivery (
    delivery_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    order_id BIGINT UNSIGNED NOT NULL,
    delivery_partner_id BIGINT UNSIGNED NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'awaiting_assignment',
    assigned_at DATETIME NULL,
    picked_up_at DATETIME NULL,
    delivered_at DATETIME NULL,
    pickup_notes VARCHAR(500) NULL,
    dropoff_notes VARCHAR(500) NULL,
    PRIMARY KEY (delivery_id),
    CONSTRAINT uq_delivery_order UNIQUE (order_id),
    CONSTRAINT fk_delivery_order FOREIGN KEY (order_id)
      REFERENCES orders (order_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_delivery_partner FOREIGN KEY (delivery_partner_id)
      REFERENCES delivery_partner (delivery_partner_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    INDEX idx_delivery_partner_status (delivery_partner_id, status),
    INDEX idx_delivery_status_created (status, assigned_at),
    CONSTRAINT chk_delivery_status CHECK (status IN
      ('awaiting_assignment', 'assigned', 'picked_up', 'delivered', 'failed', 'cancelled')),
    CONSTRAINT chk_delivery_timestamps CHECK
      ((picked_up_at IS NULL OR assigned_at IS NULL OR picked_up_at >= assigned_at)
       AND (delivered_at IS NULL OR picked_up_at IS NULL OR delivered_at >= picked_up_at)),
    CONSTRAINT chk_delivery_assignment CHECK
      (status IN ('awaiting_assignment', 'cancelled') OR delivery_partner_id IS NOT NULL)
) ENGINE=InnoDB;

