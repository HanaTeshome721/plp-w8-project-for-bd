# 🛒 E-commerce Database Management System (MySQL)

This project is a **complete relational database schema** for an **E-commerce Store** built using **MySQL**.  
It models customers, products, suppliers, orders, payments, inventory, reviews, and more — with proper constraints and relationships.

---

## 📌 Features

- **Well-structured tables** covering core e-commerce functionality:
  - Users & Profiles
  - Addresses & Countries
  - Products, Categories & Suppliers
  - Inventory & Warehouses
  - Orders, Order Items & Coupons
  - Payments & Shipping Methods
  - Product Reviews & Status History

- **Constraints**
  - `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE`
  - Enforced data integrity across all relationships

- **Relationships**
  - **One-to-One** → `users` ↔ `user_profiles`
  - **One-to-Many** → `users` → `addresses`, `orders` → `order_items`
  - **Many-to-Many** → `products` ↔ `categories`, `products` ↔ `suppliers`

- **Indexes & Audit**
  - Indexed frequently queried columns
  - Order status history for tracking changes

---

## 📂 Project Structure



.
├── ecommerce_schema.sql # Main SQL script (deliverable)
├── README.md # Project documentation


---

## 🚀 Getting Started

### 1. Prerequisites
- MySQL 8.0+ (InnoDB engine enabled)
- MySQL client (CLI or GUI such as MySQL Workbench / phpMyAdmin)

### 2. Setup
1. Clone this repository or copy the `.sql` file.
2. Open your MySQL client and run:

```bash
mysql -u root -p < ecommerce_schema.sql


This will:

Create the database ecommerce_db

Create all tables, constraints, and indexes

🔍 Example Queries
List all products with categories
SELECT p.name AS product, c.name AS category
FROM products p
JOIN product_categories pc ON p.product_id = pc.product_id
JOIN categories c ON pc.category_id = c.category_id;

Get orders with user details
SELECT o.order_id, u.email, o.total, o.placed_at
FROM orders o
JOIN users u ON o.user_id = u.user_id
ORDER BY o.placed_at DESC;

Find products low in stock
SELECT p.name, w.name AS warehouse, i.quantity
FROM inventory i
JOIN products p ON i.product_id = p.product_id
JOIN warehouses w ON i.warehouse_id = w.warehouse_id
WHERE i.quantity < i.reorder_threshold;

📊 Entity Relationships

Users can have multiple addresses and orders.

Products can belong to multiple categories and be supplied by multiple suppliers.

Orders contain multiple order items, have payments, and may use coupons.

Inventory tracks product stock across warehouses.

Product reviews link users and products.
