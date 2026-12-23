-- SQLite sample rows corresponding to database/seeds/seed_data.sql (MySQL).
PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

INSERT INTO address
  (address_id, line1, line2, city, region, postal_code, country_code, latitude, longitude)
VALUES
  (1, '12 Lake View Road', 'Apt 3B', 'Bengaluru', 'Karnataka', '560001', 'IN', 12.976700, 77.599300),
  (2, '45 Green Park', NULL, 'Bengaluru', 'Karnataka', '560034', 'IN', 12.918100, 77.610100),
  (3, '8 Church Street', NULL, 'Bengaluru', 'Karnataka', '560001', 'IN', 12.975200, 77.604500),
  (4, '220 Indiranagar 100 Feet Road', NULL, 'Bengaluru', 'Karnataka', '560038', 'IN', 12.971900, 77.641200),
  (5, '17 Jayanagar 4th Block', NULL, 'Bengaluru', 'Karnataka', '560011', 'IN', 12.925000, 77.583800)
ON CONFLICT(address_id) DO UPDATE SET line1=excluded.line1, line2=excluded.line2, city=excluded.city,
  region=excluded.region, postal_code=excluded.postal_code, country_code=excluded.country_code,
  latitude=excluded.latitude, longitude=excluded.longitude;

INSERT INTO customer (customer_id, full_name, email, phone, is_active)
VALUES
  (1, 'Aarav Sharma', 'aarav.sharma@example.com', '+919876500101', 1),
  (2, 'Meera Iyer', 'meera.iyer@example.com', '+919876500102', 1),
  (3, 'Kabir Rao', 'kabir.rao@example.com', '+919876500103', 1),
  (4, 'Nisha Patel', 'nisha.patel@example.com', '+919876500104', 1)
ON CONFLICT(customer_id) DO UPDATE SET full_name=excluded.full_name, email=excluded.email,
  phone=excluded.phone, is_active=excluded.is_active;

INSERT INTO customer_address (customer_id, address_id, label, is_default)
VALUES (1,1,'Home',1), (1,2,'Work',0), (2,2,'Home',1), (3,5,'Home',1), (4,1,'Home',1)
ON CONFLICT(customer_id, address_id) DO UPDATE SET label=excluded.label, is_default=excluded.is_default;

INSERT INTO restaurant
  (restaurant_id, address_id, name, phone, email, cuisine_type, opens_at, closes_at, is_active)
VALUES
  (1, 3, 'Cedar & Spice', '+918040001001', 'hello@cedarspice.example', 'North Indian', '11:00:00', '23:00:00', 1),
  (2, 4, 'Basil Bento', '+918040001002', 'orders@basilbento.example', 'Asian Fusion', '10:30:00', '22:30:00', 1),
  (3, 5, 'Dosa Corner', '+918040001003', 'team@dosacorner.example', 'South Indian', '07:00:00', '22:00:00', 1)
ON CONFLICT(restaurant_id) DO UPDATE SET address_id=excluded.address_id, name=excluded.name,
  phone=excluded.phone, email=excluded.email, cuisine_type=excluded.cuisine_type,
  opens_at=excluded.opens_at, closes_at=excluded.closes_at, is_active=excluded.is_active;

INSERT INTO menu (menu_id, restaurant_id, name, valid_from, valid_to, is_active)
VALUES
  (1, 1, 'All Day Menu', '2026-01-01', NULL, 1),
  (2, 2, 'Lunch and Dinner', '2026-01-01', NULL, 1),
  (3, 3, 'Everyday Menu', '2026-01-01', NULL, 1)
ON CONFLICT(menu_id) DO UPDATE SET restaurant_id=excluded.restaurant_id, name=excluded.name,
  valid_from=excluded.valid_from, valid_to=excluded.valid_to, is_active=excluded.is_active;

INSERT INTO menu_item (menu_item_id, menu_id, name, description, current_price, is_available, category)
VALUES
  (1, 1, 'Paneer Tikka Bowl', 'Char-grilled paneer with rice and mint yogurt.', 285.00, 1, 'Main'),
  (2, 1, 'Butter Chicken', 'Chicken in a mildly spiced tomato butter sauce.', 340.00, 1, 'Main'),
  (3, 1, 'Gulab Jamun', 'Two warm milk-solid dumplings in syrup.', 110.00, 1, 'Dessert'),
  (4, 2, 'Teriyaki Tofu Bento', 'Tofu, steamed rice, greens, and sesame dressing.', 310.00, 1, 'Main'),
  (5, 2, 'Chicken Katsu Bento', 'Panko chicken with rice and cabbage slaw.', 365.00, 1, 'Main'),
  (6, 3, 'Masala Dosa', 'Crisp rice crepe with potato masala and chutney.', 145.00, 1, 'Breakfast'),
  (7, 3, 'Filter Coffee', 'Traditional South Indian filter coffee.', 45.00, 1, 'Beverage')
ON CONFLICT(menu_item_id) DO UPDATE SET menu_id=excluded.menu_id, name=excluded.name,
  description=excluded.description, current_price=excluded.current_price,
  is_available=excluded.is_available, category=excluded.category;

INSERT INTO orders
  (order_id, customer_id, restaurant_id, status, placed_at, accepted_at, ready_at, completed_at,
   delivery_address_line1, delivery_address_line2, delivery_city, delivery_region,
   delivery_postal_code, delivery_country_code, subtotal, delivery_fee, tax_amount, total_amount, currency_code)
VALUES
  (1001, 1, 1, 'completed', '2026-04-08 12:15:00', '2026-04-08 12:19:00', '2026-04-08 12:43:00', '2026-04-08 13:02:00', '12 Lake View Road', 'Apt 3B', 'Bengaluru', 'Karnataka', '560001', 'IN', 395.00, 35.00, 19.75, 449.75, 'INR'),
  (1002, 2, 2, 'completed', '2026-04-08 19:05:00', '2026-04-08 19:11:00', '2026-04-08 19:36:00', '2026-04-08 19:58:00', '45 Green Park', NULL, 'Bengaluru', 'Karnataka', '560034', 'IN', 675.00, 25.00, 33.75, 733.75, 'INR'),
  (1003, 3, 3, 'out_for_delivery', '2026-04-09 08:20:00', '2026-04-09 08:24:00', '2026-04-09 08:40:00', NULL, '17 Jayanagar 4th Block', NULL, 'Bengaluru', 'Karnataka', '560011', 'IN', 335.00, 20.00, 16.75, 371.75, 'INR'),
  (1004, 1, 2, 'accepted', '2026-04-09 13:10:00', '2026-04-09 13:14:00', NULL, NULL, '12 Lake View Road', 'Apt 3B', 'Bengaluru', 'Karnataka', '560001', 'IN', 310.00, 30.00, 15.50, 355.50, 'INR'),
  (1005, 4, 1, 'cancelled', '2026-04-09 20:45:00', NULL, NULL, NULL, '12 Lake View Road', 'Apt 3B', 'Bengaluru', 'Karnataka', '560001', 'IN', 340.00, 0.00, 0.00, 340.00, 'INR')
ON CONFLICT(order_id) DO UPDATE SET customer_id=excluded.customer_id, restaurant_id=excluded.restaurant_id,
  status=excluded.status, placed_at=excluded.placed_at, accepted_at=excluded.accepted_at,
  ready_at=excluded.ready_at, completed_at=excluded.completed_at,
  delivery_address_line1=excluded.delivery_address_line1, delivery_address_line2=excluded.delivery_address_line2,
  delivery_city=excluded.delivery_city, delivery_region=excluded.delivery_region,
  delivery_postal_code=excluded.delivery_postal_code, delivery_country_code=excluded.delivery_country_code,
  subtotal=excluded.subtotal, delivery_fee=excluded.delivery_fee, tax_amount=excluded.tax_amount,
  total_amount=excluded.total_amount, currency_code=excluded.currency_code;

INSERT INTO order_item
  (order_item_id, order_id, menu_item_id, item_name_snapshot, unit_price_snapshot, quantity, line_total, special_instructions)
VALUES
  (1, 1001, 1, 'Paneer Tikka Bowl', 285.00, 1, 285.00, 'Mint chutney on the side'),
  (2, 1001, 3, 'Gulab Jamun', 110.00, 1, 110.00, NULL),
  (3, 1002, 4, 'Teriyaki Tofu Bento', 310.00, 1, 310.00, NULL),
  (4, 1002, 5, 'Chicken Katsu Bento', 365.00, 1, 365.00, 'No extra sauce'),
  (5, 1003, 6, 'Masala Dosa', 145.00, 2, 290.00, 'Chutney separate'),
  (6, 1003, 7, 'Filter Coffee', 45.00, 1, 45.00, 'Less sugar'),
  (7, 1004, 4, 'Teriyaki Tofu Bento', 310.00, 1, 310.00, NULL),
  (8, 1005, 2, 'Butter Chicken', 340.00, 1, 340.00, NULL)
ON CONFLICT(order_item_id) DO UPDATE SET order_id=excluded.order_id, menu_item_id=excluded.menu_item_id,
  item_name_snapshot=excluded.item_name_snapshot, unit_price_snapshot=excluded.unit_price_snapshot,
  quantity=excluded.quantity, line_total=excluded.line_total, special_instructions=excluded.special_instructions;

INSERT INTO payment
  (payment_id, order_id, provider, provider_reference, amount, currency_code, status, attempted_at, settled_at)
VALUES
  (1, 1001, 'UPI', 'UPI-20260408-1001-A', 449.75, 'INR', 'succeeded', '2026-04-08 12:15:30', '2026-04-08 12:15:45'),
  (2, 1002, 'Card', 'CARD-20260408-1002-A', 733.75, 'INR', 'failed', '2026-04-08 19:05:30', NULL),
  (3, 1002, 'UPI', 'UPI-20260408-1002-B', 733.75, 'INR', 'succeeded', '2026-04-08 19:07:00', '2026-04-08 19:07:12'),
  (4, 1003, 'UPI', 'UPI-20260409-1003-A', 371.75, 'INR', 'succeeded', '2026-04-09 08:20:20', '2026-04-09 08:20:35'),
  (5, 1004, 'Card', 'CARD-20260409-1004-A', 355.50, 'INR', 'authorized', '2026-04-09 13:10:30', '2026-04-09 13:10:45')
ON CONFLICT(payment_id) DO UPDATE SET order_id=excluded.order_id, provider=excluded.provider,
  provider_reference=excluded.provider_reference, amount=excluded.amount, currency_code=excluded.currency_code,
  status=excluded.status, attempted_at=excluded.attempted_at, settled_at=excluded.settled_at;

INSERT INTO delivery_partner (delivery_partner_id, full_name, phone, vehicle_type, status, joined_at)
VALUES
  (1, 'Rohan Das', '+919900001001', 'Motorcycle', 'available', '2025-08-12 09:00:00'),
  (2, 'Pooja Nair', '+919900001002', 'Scooter', 'busy', '2025-11-03 09:00:00'),
  (3, 'Imran Khan', '+919900001003', 'Motorcycle', 'available', '2026-01-18 09:00:00')
ON CONFLICT(delivery_partner_id) DO UPDATE SET full_name=excluded.full_name, phone=excluded.phone,
  vehicle_type=excluded.vehicle_type, status=excluded.status, joined_at=excluded.joined_at;

INSERT INTO delivery
  (delivery_id, order_id, delivery_partner_id, status, assigned_at, picked_up_at, delivered_at, pickup_notes, dropoff_notes)
VALUES
  (1, 1001, 1, 'delivered', '2026-04-08 12:31:00', '2026-04-08 12:43:00', '2026-04-08 13:02:00', 'Collected at front counter', 'Handed to customer'),
  (2, 1002, 2, 'delivered', '2026-04-08 19:25:00', '2026-04-08 19:36:00', '2026-04-08 19:58:00', NULL, 'Called on arrival'),
  (3, 1003, 3, 'picked_up', '2026-04-09 08:34:00', '2026-04-09 08:40:00', NULL, NULL, NULL),
  (4, 1004, NULL, 'awaiting_assignment', NULL, NULL, NULL, NULL, NULL)
ON CONFLICT(delivery_id) DO UPDATE SET order_id=excluded.order_id, delivery_partner_id=excluded.delivery_partner_id,
  status=excluded.status, assigned_at=excluded.assigned_at, picked_up_at=excluded.picked_up_at,
  delivered_at=excluded.delivered_at, pickup_notes=excluded.pickup_notes, dropoff_notes=excluded.dropoff_notes;

COMMIT;
