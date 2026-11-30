# Library Management System (SQL)

A normalized relational database built in **MySQL 8+** to manage books, authors, categories, library members, borrowing transactions, and overdue fines.

## Database Schema
The database (`library_db`) is normalized to **3NF** and consists of six core tables:
* **`Authors`** – Author details (`author_id`, `author_name`, `country`, `birth_year`)
* **`Categories`** – Book classifications, loan periods, and daily fine rates (`category_id`, `category_name`, `loan_days`, `fine_per_day`)
* **`Books`** – Book catalog, ISBNs, copy inventory, and foreign keys to authors and categories
* **`Members`** – Registered library users and account status (`ACTIVE` / `SUSPENDED`)
* **`Register`** – Borrowing log tracking issue dates, due dates, return dates, and loan status
* **`Fines`** – Overdue day calculations, fine amounts, and payment tracking (`UNPAID` / `PARTIAL` / `PAID`)

## Key Features
* **Catalog & Member Management:** Add, update, delete, and search books; register and manage member accounts.
* **Circulation Tracking:** Issue books with category-based due dates, process returns, and maintain real-time `available_copies` counts.
* **Fine Calculation & Payments:** Automatically compute overdue fines and record partial or full payments.
* **Reporting & Analytics:** Queries using `INNER JOIN`, `LEFT JOIN`, `GROUP BY`, `HAVING`, `ORDER BY`, aggregate functions, and subqueries.
* **Database Integrity & Optimization:**
  * Primary keys, foreign keys (`ON UPDATE CASCADE`, `ON DELETE RESTRICT`), and `CHECK` constraints
  * Indexes on high-traffic search/filter columns (`title`, `member_id`, `status`)
  * `vw_overdue_loans` view for live overdue reporting
  * `sp_issue_book` stored procedure for validated book issuing
  * Atomic transactions using `START TRANSACTION`, `COMMIT`, and `ROLLBACK`

## Quick Start
1. Open **MySQL Workbench** or the MySQL CLI.
2. Run the SQL script to create `library_db`, build tables, seed sample data, and execute queries.
3. Call the stored procedure to issue a book:
   ```sql
   CALL sp_issue_book(1, 1, CURRENT_DATE);
