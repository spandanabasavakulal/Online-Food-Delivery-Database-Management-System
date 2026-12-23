-- Sample data for food_delivery_db. Intended for a fresh schema or rerun-safe IDs.
-- Execute after database/schema/schema.sql.
USE food_delivery_db;

START TRANSACTION;

INSERT INTO address
  (address_id, line1, line2, city, region, postal_code, country_code, latitude, longitude)
VALUES
  (1, '12 Lake View Road', 'Apt 3B', 'Bengaluru', 'Karnataka', '560001', 'IN', 12.976700, 77.599300),
  (2, '45 Green Park', NULL, 'Bengaluru', 'Karnataka', '560034', 'IN', 12.918100, 77.610100),
  (3, '8 Church Street', NULL, 'Bengaluru', 'Karnataka', '560001', 'IN', 12.975200, 77.604500),
  (4, '220 Indiranagar 100 Feet Road', NULL, 'Bengaluru', 'Karnataka', '560038', 'IN', 12.971900, 77.641200),
  (5, '17 Jayanagar 4th Block', NULL, 'Bengaluru', 'Karnataka', '560011', 'IN', 12.925000, 77.583800)
ON DUPLICATE KEY UPDATE
  line1 = VALUES(line1), line2 = VALUES(line2), city = VALUES(city), region = VALUES(region),
  postal_code = VALUES(postal_code), country_code = VALUES(country_code),
  latitude = VALUES(latitude), longitude = VALUES(longitude);

INSERT INTO customer
  (customer_id, full_name, email, phone, is_active)
VALUES
  (1, 'Aarav Sharma', 'aarav.sharma@example.com', '+919876500101', TRUE),
  (2, 'Meera Iyer', 'meera.iyer@example.com', '+919876500102', TRUE),
  (3, 'Kabir Rao', 'kabir.rao@example.com', '+919876500103', TRUE),
  (4, 'Nisha Patel', 'nisha.patel@example.com', '+919876500104', TRUE)
ON DUPLICATE KEY UPDATE
  full_name = VALUES(full_name), phone = VALUES(phone), is_active = VALUES(is_active);

INSERT INTO customer_address (customer_id, address_id, label, is_default)
VALUES
  (1, 1, 'Home', TRUE), (1, 2, 'Work', FALSE),
  (2, 2, 'Home', TRUE), (3, 5, 'Home', TRUE), (4, 1, 'Home', TRUE)
ON DUPLICATE KEY UPDATE label = VALUES(label), is_default = VALUES(is_default);

INSERT INTO restaurant
  (restaurant_id, address_id, name, phone, email, cuisine_type, opens_at, closes_at, is_active)
VALUES
  (1, 3, 'Cedar & Spice', '+918040001001', 'hello@cedarspice.example', 'North Indian', '11:00:00', '23:00:00', TRUE),
  (2, 4, 'Basil Bento', '+918040001002', 'orders@basilbento.example', 'Asian Fusion', '10:30:00', '22:30:00', TRUE),
  (3, 5, 'Dosa Corner', '+918040001003', 'team@dosacorner.example', 'South Indian', '07:00:00', '22:00:00', TRUE)
ON DUPLICATE KEY UPDATE
  address_id = VALUES(address_id), name = VALUES(name), phone = VALUES(phone), email = VALUES(email),
  cuisine_type = VALUES(cuisine_type), opens_at = VALUES(opens_at), closes_at = VALUES(closes_at), is_active = VALUES(is_active);

INSERT INTO menu (menu_id, restaurant_id, name, valid_from, valid_to, is_active)
VALUES
  (1, 1, 'All Day Menu', '2026-01-01', NULL, TRUE),
  (2, 2, 'Lunch and Dinner', '2026-01-01', NULL, TRUE),
  (3, 3, 'Everyday Menu', '2026-01-01', NULL, TRUE)
ON DUPLICATE KEY UPDATE
  restaurant_id = VALUES(restaurant_id), name = VALUES(name), valid_from = VALUES(valid_from),
  valid_to = VALUES(valid_to), is_active = VALUES(is_active);

INSERT INTO menu_item (menu_item_id, menu_id, name, description, current_price, is_available, category)
VALUES
  (1, 1, 'Paneer Tikka Bowl', 'Char-grilled paneer with rice and mint yogurt.', 285.00, TRUE, 'Main'),
  (2, 1, 'Butter Chicken', 'Chicken in a mildly spiced tomato butter sauce.', 340.00, TRUE, 'Main'),
  (3, 1, 'Gulab Jamun', 'Two warm milk-solid dumplings in syrup.', 110.00, TRUE, 'Dessert'),
  (4, 2, 'Teriyaki Tofu Bento', 'Tofu, steamed rice, greens, and sesame dressing.', 310.00, TRUE, 'Main'),
  (5, 2, 'Chicken Katsu Bento', 'Panko chicken with rice and cabbage slaw.', 365.00, TRUE, 'Main'),
  (6, 3, 'Masala Dosa', 'Crisp rice crepe with potato masala and chutney.', 145.00, TRUE, 'Breakfast'),
  (7, 3, 'Filter Coffee', 'Traditional South Indian filter coffee.', 45.00, TRUE, 'Beverage')
ON DUPLICATE KEY UPDATE
  menu_id = VALUES(menu_id), name = VALUES(name), description = VALUES(description),
  current_price = VALUES(current_price), is_available = VALUES(is_available), category = VALUES(category);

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
ON DUPLICATE KEY UPDATE
  customer_id = VALUES(customer_id), restaurant_id = VALUES(restaurant_id), status = VALUES(status),
  placed_at = VALUES(placed_at), accepted_at = VALUES(accepted_at), ready_at = VALUES(ready_at), completed_at = VALUES(completed_at),
  delivery_address_line1 = VALUES(delivery_address_line1), delivery_address_line2 = VALUES(delivery_address_line2),
  delivery_city = VALUES(delivery_city), delivery_region = VALUES(delivery_region), delivery_postal_code = VALUES(delivery_postal_code),
  delivery_country_code = VALUES(delivery_country_code), subtotal = VALUES(subtotal), delivery_fee = VALUES(delivery_fee),
  tax_amount = VALUES(tax_amount), total_amount = VALUES(total_amount), currency_code = VALUES(currency_code);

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
ON DUPLICATE KEY UPDATE
  order_id = VALUES(order_id), menu_item_id = VALUES(menu_item_id), item_name_snapshot = VALUES(item_name_snapshot),
  unit_price_snapshot = VALUES(unit_price_snapshot), quantity = VALUES(quantity), line_total = VALUES(line_total),
  special_instructions = VALUES(special_instructions);

INSERT INTO payment
  (payment_id, order_id, provider, provider_reference, amount, currency_code, status, attempted_at, settled_at)
VALUES
  (1, 1001, 'UPI', 'UPI-20260408-1001-A', 449.75, 'INR', 'succeeded', '2026-04-08 12:15:30', '2026-04-08 12:15:45'),
  (2, 1002, 'Card', 'CARD-20260408-1002-A', 733.75, 'INR', 'failed', '2026-04-08 19:05:30', NULL),
  (3, 1002, 'UPI', 'UPI-20260408-1002-B', 733.75, 'INR', 'succeeded', '2026-04-08 19:07:00', '2026-04-08 19:07:12'),
  (4, 1003, 'UPI', 'UPI-20260409-1003-A', 371.75, 'INR', 'succeeded', '2026-04-09 08:20:20', '2026-04-09 08:20:35'),
  (5, 1004, 'Card', 'CARD-20260409-1004-A', 355.50, 'INR', 'authorized', '2026-04-09 13:10:30', '2026-04-09 13:10:45')
ON DUPLICATE KEY UPDATE
  order_id = VALUES(order_id), provider = VALUES(provider), provider_reference = VALUES(provider_reference),
  amount = VALUES(amount), currency_code = VALUES(currency_code), status = VALUES(status),
  attempted_at = VALUES(attempted_at), settled_at = VALUES(settled_at);

INSERT INTO delivery_partner
  (delivery_partner_id, full_name, phone, vehicle_type, status, joined_at)
VALUES
  (1, 'Rohan Das', '+919900001001', 'Motorcycle', 'available', '2025-08-12 09:00:00'),
  (2, 'Pooja Nair', '+919900001002', 'Scooter', 'busy', '2025-11-03 09:00:00'),
  (3, 'Imran Khan', '+919900001003', 'Motorcycle', 'available', '2026-01-18 09:00:00')
ON DUPLICATE KEY UPDATE
  full_name = VALUES(full_name), phone = VALUES(phone), vehicle_type = VALUES(vehicle_type),
  status = VALUES(status), joined_at = VALUES(joined_at);

INSERT INTO delivery
  (delivery_id, order_id, delivery_partner_id, status, assigned_at, picked_up_at, delivered_at, pickup_notes, dropoff_notes)
VALUES
  (1, 1001, 1, 'delivered', '2026-04-08 12:31:00', '2026-04-08 12:43:00', '2026-04-08 13:02:00', 'Collected at front counter', 'Handed to customer'),
  (2, 1002, 2, 'delivered', '2026-04-08 19:25:00', '2026-04-08 19:36:00', '2026-04-08 19:58:00', NULL, 'Called on arrival'),
  (3, 1003, 3, 'picked_up', '2026-04-09 08:34:00', '2026-04-09 08:40:00', NULL, NULL, NULL),
  (4, 1004, NULL, 'awaiting_assignment', NULL, NULL, NULL, NULL, NULL)
ON DUPLICATE KEY UPDATE
  delivery_partner_id = VALUES(delivery_partner_id), status = VALUES(status), assigned_at = VALUES(assigned_at),
  picked_up_at = VALUES(picked_up_at), delivered_at = VALUES(delivered_at),
  pickup_notes = VALUES(pickup_notes), dropoff_notes = VALUES(dropoff_notes);

COMMIT;
