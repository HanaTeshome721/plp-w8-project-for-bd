-- ecommerce_schema.sql
-- Complete relational schema for an E-commerce Store
-- MySQL (InnoDB), UTF8MB4

CREATE DATABASE IF NOT EXISTS `ecommerce_db`
  DEFAULT CHARACTER SET = 'utf8mb4'
  DEFAULT COLLATE = 'utf8mb4_unicode_ci';
USE `ecommerce_db`;

-- ----------------------------------------------------------------
-- Lookup / supporting tables (create first so FK references work)
-- ----------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `countries` (
  `country_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(100) NOT NULL,
  `iso2` CHAR(2) DEFAULT NULL,
  UNIQUE KEY (`name`)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS `shipping_methods` (
  `shipping_method_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(80) NOT NULL,
  `description` TEXT,
  `base_cost` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `estimated_days` TINYINT UNSIGNED NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS `order_statuses` (
  `order_status_id` TINYINT UNSIGNED PRIMARY KEY,
  `status_name` VARCHAR(40) NOT NULL,
  `is_final` BOOLEAN NOT NULL DEFAULT FALSE
) ENGINE=InnoDB;

-- seed common statuses (optional)
INSERT INTO `order_statuses` (`order_status_id`,`status_name`,`is_final`)
  SELECT 1,'Pending',FALSE UNION SELECT 2,'Processing',FALSE UNION
  SELECT 3,'Shipped',FALSE UNION SELECT 4,'Delivered',TRUE UNION
  SELECT 5,'Cancelled',TRUE
ON DUPLICATE KEY UPDATE status_name=VALUES(status_name);

-- ----------------------------------------------------------------
-- Core domain tables
-- ----------------------------------------------------------------

-- Users / Customers
CREATE TABLE IF NOT EXISTS `users` (
  `user_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `email` VARCHAR(255) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_login` DATETIME NULL,
  `is_active` BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE KEY `uq_users_email` (`email`)
) ENGINE=InnoDB;

-- One-to-one: user_profiles (each user has at most one profile)
CREATE TABLE IF NOT EXISTS `user_profiles` (
  `user_id` INT UNSIGNED PRIMARY KEY,
  `first_name` VARCHAR(80),
  `last_name` VARCHAR(80),
  `phone` VARCHAR(30),
  `dob` DATE,
  `preferred_language` VARCHAR(10) DEFAULT 'en',
  CONSTRAINT `fk_user_profiles_user` FOREIGN KEY (`user_id`)
    REFERENCES `users` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Addresses (one user may have many addresses)
CREATE TABLE IF NOT EXISTS `addresses` (
  `address_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT UNSIGNED NOT NULL,
  `label` VARCHAR(50) DEFAULT 'home', -- e.g., home, work
  `line1` VARCHAR(255) NOT NULL,
  `line2` VARCHAR(255),
  `city` VARCHAR(100) NOT NULL,
  `state` VARCHAR(100),
  `postal_code` VARCHAR(30),
  `country_id` INT UNSIGNED,
  `is_default` BOOLEAN NOT NULL DEFAULT FALSE,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_addresses_user` FOREIGN KEY (`user_id`)
    REFERENCES `users` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_addresses_country` FOREIGN KEY (`country_id`)
    REFERENCES `countries` (`country_id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Categories (hierarchical using parent_id)
CREATE TABLE IF NOT EXISTS `categories` (
  `category_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(120) NOT NULL,
  `slug` VARCHAR(140) NOT NULL,
  `parent_id` INT UNSIGNED DEFAULT NULL,
  `description` TEXT,
  `is_active` BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE KEY (`slug`),
  CONSTRAINT `fk_categories_parent` FOREIGN KEY (`parent_id`)
    REFERENCES `categories` (`category_id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Suppliers
CREATE TABLE IF NOT EXISTS `suppliers` (
  `supplier_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(200) NOT NULL,
  `contact_email` VARCHAR(255),
  `phone` VARCHAR(50),
  `website` VARCHAR(255),
  UNIQUE KEY (`name`)
) ENGINE=InnoDB;

-- Products
CREATE TABLE IF NOT EXISTS `products` (
  `product_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `sku` VARCHAR(64) NOT NULL,
  `name` VARCHAR(255) NOT NULL,
  `short_description` VARCHAR(512),
  `long_description` TEXT,
  `price` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `is_active` BOOLEAN NOT NULL DEFAULT TRUE,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY `uq_products_sku` (`sku`)
) ENGINE=InnoDB;

-- Many-to-Many: product_categories
CREATE TABLE IF NOT EXISTS `product_categories` (
  `product_id` INT UNSIGNED NOT NULL,
  `category_id` INT UNSIGNED NOT NULL,
  `assigned_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`product_id`,`category_id`),
  CONSTRAINT `fk_pc_product` FOREIGN KEY (`product_id`)
    REFERENCES `products` (`product_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_pc_category` FOREIGN KEY (`category_id`)
    REFERENCES `categories` (`category_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Many-to-Many: product_suppliers (product can have multiple suppliers)
CREATE TABLE IF NOT EXISTS `product_suppliers` (
  `product_id` INT UNSIGNED NOT NULL,
  `supplier_id` INT UNSIGNED NOT NULL,
  `supplier_sku` VARCHAR(128),
  `lead_time_days` SMALLINT UNSIGNED DEFAULT NULL,
  PRIMARY KEY (`product_id`,`supplier_id`),
  CONSTRAINT `fk_ps_product` FOREIGN KEY (`product_id`)
    REFERENCES `products` (`product_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_ps_supplier` FOREIGN KEY (`supplier_id`)
    REFERENCES `suppliers` (`supplier_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Product images (one-to-many)
CREATE TABLE IF NOT EXISTS `product_images` (
  `image_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `product_id` INT UNSIGNED NOT NULL,
  `url` VARCHAR(1024) NOT NULL,
  `alt_text` VARCHAR(255),
  `is_primary` BOOLEAN NOT NULL DEFAULT FALSE,
  `sort_order` INT NOT NULL DEFAULT 0,
  CONSTRAINT `fk_product_images_product` FOREIGN KEY (`product_id`)
    REFERENCES `products` (`product_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Inventory (per product per warehouse)
CREATE TABLE IF NOT EXISTS `warehouses` (
  `warehouse_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(140) NOT NULL,
  `location` VARCHAR(255),
  `is_active` BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS `inventory` (
  `inventory_id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `product_id` INT UNSIGNED NOT NULL,
  `warehouse_id` INT UNSIGNED NOT NULL,
  `quantity` INT NOT NULL DEFAULT 0,
  `reorder_threshold` INT NOT NULL DEFAULT 0,
  UNIQUE KEY `uq_inventory_product_warehouse` (`product_id`,`warehouse_id`),
  CONSTRAINT `fk_inventory_product` FOREIGN KEY (`product_id`)
    REFERENCES `products` (`product_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_inventory_warehouse` FOREIGN KEY (`warehouse_id`)
    REFERENCES `warehouses` (`warehouse_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------------
-- Orders & Payments
-- ----------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `orders` (
  `order_id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT UNSIGNED NOT NULL,
  `billing_address_id` INT UNSIGNED,
  `shipping_address_id` INT UNSIGNED,
  `shipping_method_id` INT UNSIGNED,
  `order_status_id` TINYINT UNSIGNED NOT NULL DEFAULT 1,
  `placed_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `subtotal` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `shipping_cost` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `tax` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `discount` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `total` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `notes` TEXT,
  CONSTRAINT `fk_orders_user` FOREIGN KEY (`user_id`)
    REFERENCES `users` (`user_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_orders_billing_address` FOREIGN KEY (`billing_address_id`)
    REFERENCES `addresses` (`address_id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_orders_shipping_address` FOREIGN KEY (`shipping_address_id`)
    REFERENCES `addresses` (`address_id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_orders_shipping_method` FOREIGN KEY (`shipping_method_id`)
    REFERENCES `shipping_methods` (`shipping_method_id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_orders_status` FOREIGN KEY (`order_status_id`)
    REFERENCES `order_statuses` (`order_status_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  INDEX `idx_orders_user` (`user_id`),
  INDEX `idx_orders_placed_at` (`placed_at`)
) ENGINE=InnoDB;

-- Order items (one order -> many items)
CREATE TABLE IF NOT EXISTS `order_items` (
  `order_item_id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `order_id` BIGINT UNSIGNED NOT NULL,
  `product_id` INT UNSIGNED NOT NULL,
  `sku` VARCHAR(64) NOT NULL,
  `product_name` VARCHAR(255) NOT NULL,
  `unit_price` DECIMAL(12,2) NOT NULL,
  `quantity` INT UNSIGNED NOT NULL DEFAULT 1,
  `line_total` DECIMAL(12,2) NOT NULL,
  CONSTRAINT `fk_order_items_order` FOREIGN KEY (`order_id`)
    REFERENCES `orders` (`order_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_order_items_product` FOREIGN KEY (`product_id`)
    REFERENCES `products` (`product_id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  INDEX (`order_id`)
) ENGINE=InnoDB;

-- Payments (one order may have multiple payment attempts/transactions)
CREATE TABLE IF NOT EXISTS `payments` (
  `payment_id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `order_id` BIGINT UNSIGNED NOT NULL,
  `amount` DECIMAL(12,2) NOT NULL,
  `currency` CHAR(3) NOT NULL DEFAULT 'USD',
  `payment_method` VARCHAR(60) NOT NULL, -- e.g., card, paypal
  `provider_transaction_id` VARCHAR(255),
  `status` VARCHAR(40) NOT NULL, -- e.g., authorized, captured, failed
  `attempted_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `fk_payments_order` FOREIGN KEY (`order_id`)
    REFERENCES `orders` (`order_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  INDEX `idx_payments_order` (`order_id`)
) ENGINE=InnoDB;

-- Coupons / discounts
CREATE TABLE IF NOT EXISTS `coupons` (
  `coupon_id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `code` VARCHAR(64) NOT NULL,
  `description` VARCHAR(255),
  `discount_type` ENUM('percentage','fixed') NOT NULL DEFAULT 'fixed',
  `discount_value` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `max_uses` INT UNSIGNED DEFAULT NULL,
  `used_count` INT UNSIGNED NOT NULL DEFAULT 0,
  `starts_at` DATETIME DEFAULT NULL,
  `expires_at` DATETIME DEFAULT NULL,
  `is_active` BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE KEY `uq_coupons_code` (`code`)
) ENGINE=InnoDB;

-- Applied coupons to orders (many-to-many-ish)
CREATE TABLE IF NOT EXISTS `order_coupons` (
  `order_id` BIGINT UNSIGNED NOT NULL,
  `coupon_id` INT UNSIGNED NOT NULL,
  `applied_amount` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  PRIMARY KEY (`order_id`,`coupon_id`),
  CONSTRAINT `fk_order_coupons_order` FOREIGN KEY (`order_id`)
    REFERENCES `orders` (`order_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_order_coupons_coupon` FOREIGN KEY (`coupon_id`)
    REFERENCES `coupons` (`coupon_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Product reviews (one user may review many products; one product many reviews)
CREATE TABLE IF NOT EXISTS `product_reviews` (
  `review_id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `product_id` INT UNSIGNED NOT NULL,
  `user_id` INT UNSIGNED NOT NULL,
  `rating` TINYINT UNSIGNED NOT NULL CHECK (`rating` BETWEEN 1 AND 5),
  `title` VARCHAR(255),
  `body` TEXT,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `is_approved` BOOLEAN NOT NULL DEFAULT FALSE,
  CONSTRAINT `fk_reviews_product` FOREIGN KEY (`product_id`)
    REFERENCES `products` (`product_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_reviews_user` FOREIGN KEY (`user_id`)
    REFERENCES `users` (`user_id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Audit: order status history (tracking status changes)
CREATE TABLE IF NOT EXISTS `order_status_history` (
  `history_id` BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `order_id` BIGINT UNSIGNED NOT NULL,
  `order_status_id` TINYINT UNSIGNED NOT NULL,
  `changed_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `changed_by` INT UNSIGNED NULL, -- user/admin id
  `note` VARCHAR(512),
  CONSTRAINT `fk_osh_order` FOREIGN KEY (`order_id`)
    REFERENCES `orders` (`order_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_osh_status` FOREIGN KEY (`order_status_id`)
    REFERENCES `order_statuses` (`order_status_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------------
-- Helpful indexes and final sanity checks
-- ----------------------------------------------------------------

-- Example index additions:
CREATE INDEX IF NOT EXISTS `idx_products_name` ON `products` (`name`(100));
CREATE INDEX IF NOT EXISTS `idx_categories_name` ON `categories` (`name`(60));
CREATE INDEX IF NOT EXISTS `idx_users_created` ON `users` (`created_at`);

-- ----------------------------------------------------------------
-- End of schema
-- ----------------------------------------------------------------
