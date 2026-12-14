# E-Commerce Database and Order Management System

A complete E-Commerce Database and Order Management System designed to manage online shopping operations, including customers, products, orders, payments, and inventory.

The project is being developed in three phases, covering database design, database implementation, and full-stack application development.

## Project Overview

The purpose of this project is to develop a structured and functional e-commerce management system. It aims to organize essential shopping operations and maintain accurate customer, product, order, payment, and inventory records.

## Project Objectives

- Design a well-structured relational database.
- Manage customer and product information.
- Handle orders and order details.
- Maintain payment and inventory records.
- Implement database operations using SQL.
- Develop a user-friendly frontend and backend.
- Integrate the application with the database.

## Project Development Phases

### Phase 1 – Database Design

This phase focuses on planning and designing the database structure.

**Scope:**
- Entity Relationship Diagram (ERD)
- Database tables and relationships
- Primary Keys and Foreign Keys
- Constraints and data validation
- Database normalization (1NF, 2NF, 3NF)

**Status:** Completed

### Phase 2 – Database Implementation

This phase focuses on implementing the database using PostgreSQL.

**Scope:**
- Database and table creation
- Sample data insertion
- CRUD operations
- SQL joins and queries
- Views and Materialized Views
- Functions and Stored Procedures
- Triggers
- Indexes
- Database backup and testing

**Status:** Completed

### Phase 3 – Frontend and Backend Development

This phase will focus on developing the application interface and connecting it with the PostgreSQL database.

**Planned Scope:**
- User registration and login
- Customer management
- Product browsing and categories
- Shopping cart
- Order placement and management
- Payment record management
- Inventory management
- Backend and API integration
- Database connectivity

**Status:** Upcoming

## Database Structure

The current database contains seven main tables:

| Table | Purpose |
|---|---|
| Customers | Stores customer information |
| Categories | Manages product categories |
| Products | Stores product details |
| Orders | Maintains customer orders |
| Order Items | Stores products included in orders |
| Payments | Maintains payment records |
| Inventory | Tracks available product stock |

## Technologies

**Currently Used:**
- PostgreSQL
- pgAdmin 4
- SQL

**Application Development:**
Frontend, backend, and API technologies will be finalized during Phase 3.

## Repository Structure

```text
Ecommerce_Database_Project/
│
├── 01_Database/
│   ├── SQL implementation files
│
├── 02_Frontend/
│
├── 03_Backend/
│
├── 04_Documentation/
│   ├── Phase 1 Report
│   └── Phase 2 Report
│
├── 05_Screenshots/
│
├── 06_Backups/
│
└── README.md
```

## Installation and Setup

1. Install PostgreSQL and pgAdmin 4.
2. Clone or download this repository.
3. Open pgAdmin 4 and connect to your PostgreSQL server.
4. Execute the SQL files inside `01_Database` in numerical order.
5. Verify the database tables and implemented objects.

Alternatively, restore the provided database backup from `06_Backups`.

## Future Enhancements

- Complete frontend and backend integration.
- Implement secure user authentication.
- Develop shopping cart and checkout workflows.
- Improve order and payment management.
- Add complete inventory management workflows.
- Perform application testing.

## Contributors

- Javeria Shakeel
- Alishba Jahanzeb
- Ayesha Shaad

## Project Status

This project is under development.

- Phase 1: Completed
- Phase 2: Completed
- Phase 3: Upcoming

---

**Project Name:** E-Commerce Database and Order Management System  
**Repository:** ecommerce-database-system
