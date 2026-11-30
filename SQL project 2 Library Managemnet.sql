-- ==========================
-- LIBRARY MANAGEMENT SYSTEM 
-- ==========================

-- Create the library_db database if it does not already exist.
-- Switch the active session context to library_db so all objects are created inside it.
CREATE DATABASE IF NOT EXISTS library_db;
USE library_db;

-- Create the Authors table to store author data .
-- Separating authors into their own table avoids repeating author details across books.
CREATE TABLE Authors (
    author_id INT AUTO_INCREMENT PRIMARY KEY,
    author_name VARCHAR(120) NOT NULL,
    country VARCHAR(60),
    birth_year SMALLINT
);

-- Create the Categories table to store book classifications 
-- CHECK constraints ensure positive loan days and non-negative daily fine rates.
CREATE TABLE Categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(80) NOT NULL UNIQUE,
    loan_days INT NOT NULL DEFAULT 14 CHECK (loan_days > 0),
    fine_per_day DECIMAL(6,2) NOT NULL DEFAULT 5.00 CHECK (fine_per_day >= 0)
);

-- Create the Books table to store catalog titles, ISBNs, copy counts, and foreign keys.
-- Foreign keys link each book to Authors and Categories while protecting referential integrity.
CREATE TABLE Books (
    book_id INT AUTO_INCREMENT PRIMARY KEY,
    isbn VARCHAR(20) NOT NULL UNIQUE,
    title VARCHAR(200) NOT NULL,
    author_id INT NOT NULL,
    category_id INT NOT NULL,
    publication_year SMALLINT,
    total_copies INT NOT NULL DEFAULT 1 CHECK (total_copies >= 0),
    available_copies INT NOT NULL DEFAULT 1 CHECK (available_copies >= 0),
    CONSTRAINT fk_books_author FOREIGN KEY (author_id)
        REFERENCES Authors(author_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_books_category FOREIGN KEY (category_id)
        REFERENCES Categories(category_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_books_copies CHECK (available_copies <= total_copies)
);

-- Create the Members table to store library user profiles and membership status.
-- UNIQUE constraints on email and phone prevent duplicate member accounts.
CREATE TABLE Members (
    member_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    phone VARCHAR(20) UNIQUE,
    address VARCHAR(255),
    join_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    status ENUM('ACTIVE', 'SUSPENDED') NOT NULL DEFAULT 'ACTIVE'
);

-- Create the Register table to log book issues, due dates, returns, and loan statuses.
-- The chk_register_dates constraint enforces valid chronology between issue, due, and return dates.
CREATE TABLE Register (
    issue_id INT AUTO_INCREMENT PRIMARY KEY,
    member_id INT NOT NULL,
    book_id INT NOT NULL,
    issue_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    due_date DATE NOT NULL,
    return_date DATE NULL,
    status ENUM('ISSUED', 'RETURNED', 'OVERDUE') NOT NULL DEFAULT 'ISSUED',
    CONSTRAINT fk_register_member FOREIGN KEY (member_id)
        REFERENCES Members(member_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_register_book FOREIGN KEY (book_id)
        REFERENCES Books(book_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_register_dates CHECK (
        due_date >= issue_date
        AND (return_date IS NULL OR return_date >= issue_date)
    )
);

-- Create the Fines table to track overdue days, fine charges, and payment status.
-- A UNIQUE constraint on issue_id enforces a one-to-one relationship between a loan and its fine.
CREATE TABLE Fines (
    fine_id INT AUTO_INCREMENT PRIMARY KEY,
    issue_id INT NOT NULL UNIQUE,
    member_id INT NOT NULL,
    overdue_days INT NOT NULL DEFAULT 0 CHECK (overdue_days >= 0),
    fine_amount DECIMAL(8,2) NOT NULL DEFAULT 0.00 CHECK (fine_amount >= 0),
    amount_paid DECIMAL(8,2) NOT NULL DEFAULT 0.00 CHECK (amount_paid >= 0),
    payment_status ENUM('UNPAID', 'PARTIAL', 'PAID') NOT NULL DEFAULT 'UNPAID',
    paid_date DATE NULL,
    CONSTRAINT fk_fines_issue FOREIGN KEY (issue_id)
        REFERENCES Register(issue_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_fines_member FOREIGN KEY (member_id)
        REFERENCES Members(member_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

-- Insert sample authors into the Authors table.
-- These rows provide valid author_id values for subsequent book inserts.
INSERT INTO Authors (author_name, country, birth_year) VALUES
('Robert C. Martin', 'USA', 1952),
('George Orwell', 'UK', 1903),
('Martin Kleppmann', 'UK', 1978);

-- Insert sample book categories with custom loan periods and daily fine rates.
-- These rows define how many days a book can stay out and the daily overdue charge.
INSERT INTO Categories (category_name, loan_days, fine_per_day) VALUES
('Software Engineering', 14, 10.00),
('Fiction', 14, 5.00),
('Distributed Systems', 21, 10.00);

-- Add sample books to the Books catalog with initial copy counts.
-- Each book references an existing author_id and category_id.
INSERT INTO Books (isbn, title, author_id, category_id, publication_year, total_copies, available_copies)
VALUES
('978-0132350884', 'Clean Code', 1, 1, 2008, 4, 4),
('978-0451524935', '1984', 2, 2, 1949, 3, 3),
('978-1449373320', 'Designing Data-Intensive Applications', 3, 3, 2017, 2, 2);

-- Update book copy counts when adding one new physical copy of book_id = 1.
-- Both total_copies and available_copies increase together to keep stock accurate.
UPDATE Books
SET total_copies = total_copies + 1,
    available_copies = available_copies + 1
WHERE book_id = 1;

-- Search books by matching 'Data' in the book title or 'Martin' in the author name.
-- Joins Authors and Categories so search results include human-readable labels.
SELECT b.book_id, b.isbn, b.title, a.author_name, c.category_name, b.available_copies
FROM Books b
JOIN Authors a ON b.author_id = a.author_id
JOIN Categories c ON b.category_id = c.category_id
WHERE b.title LIKE '%Data%' OR a.author_name LIKE '%Martin%';

-- Delete book_id = 3 only if no borrowing history in Register references it.
-- The NOT EXISTS check prevents a foreign key restriction error on active/past loans.
DELETE FROM Books
WHERE book_id = 3
  AND NOT EXISTS (SELECT 1 FROM Register WHERE book_id = 3);

-- Register new library members in the Members table.
-- Both accounts start with ACTIVE status so they can borrow books immediately.
INSERT INTO Members (full_name, email, phone, address, joined_date, status)
VALUES
('Kavya Natarajan', 'kavya@example.com', '9840011122', 'Adyar, Chennai', '2026-10-05', 'ACTIVE'),
('Rohan Deshmukh', 'rohan@example.com', '9840011133', 'T. Nagar, Chennai', '2026-10-12', 'ACTIVE');

-- Update member_id = 2 to SUSPENDED status.
-- Library staff can use this status to block borrowing privileges when needed.
UPDATE Members
SET status = 'SUSPENDED'
WHERE member_id = 2;

-- Issue book_id = 1 to member_id = 1 using the category's loan_days to set due_date.
-- Only inserts a loan row if the book exists and has at least one available copy.
INSERT INTO Register (member_id, book_id, issue_date, due_date, status)
SELECT 1, 1, '2026-11-01', DATE_ADD('2026-11-01', INTERVAL c.loan_days DAY), 'ISSUED'
FROM Books b
JOIN Categories c ON b.category_id = c.category_id
WHERE b.book_id = 1 AND b.available_copies > 0;

-- Decrement available_copies for book_id = 1 after issuing a copy.
-- Guarding with available_copies > 0 prevents stock from dropping below zero.
UPDATE Books
SET available_copies = available_copies - 1
WHERE book_id = 1 AND available_copies > 0;

-- Record the return of issue_id = 1 and update its status to RETURNED.
-- Filtering by return_date IS NULL avoids overwriting an already-completed return.
UPDATE Register
SET return_date = '2026-11-22',
    status = 'RETURNED'
WHERE issue_id = 1 AND return_date IS NULL;

-- Increment available_copies for book_id = 1 when a copy is returned.
-- Restores the copy to circulation for other members.
UPDATE Books
SET available_copies = available_copies + 1
WHERE book_id = 1;

-- Track full borrowing history joined with member names and book titles.
-- Ordering newest issue_date first makes recent activity easiest to inspect.
SELECT r.issue_id, m.full_name AS member_name, b.title AS book_title,
       r.issue_date, r.due_date, r.return_date, r.status
FROM Register r
JOIN Members m ON r.member_id = m.member_id
JOIN Books b ON r.book_id = b.book_id
ORDER BY r.issue_date DESC, r.issue_id DESC;

-- Calculate and insert overdue fines for late loans that do not yet have a Fines row.
-- Uses return_date if returned or CURRENT_DATE if still out, multiplied by fine_per_day.
INSERT INTO Fines (issue_id, member_id, overdue_days, fine_amount, payment_status)
SELECT
    r.issue_id,
    r.member_id,
    GREATEST(DATEDIFF(COALESCE(r.return_date, CURRENT_DATE), r.due_date), 0) AS overdue_days,
    GREATEST(DATEDIFF(COALESCE(r.return_date, CURRENT_DATE), r.due_date), 0) * c.fine_per_day AS fine_amount,
    'UNPAID'
FROM Register r
JOIN Books b ON r.book_id = b.book_id
JOIN Categories c ON b.category_id = c.category_id
LEFT JOIN Fines f ON r.issue_id = f.issue_id
WHERE f.fine_id IS NULL
  AND DATEDIFF(COALESCE(r.return_date, CURRENT_DATE), r.due_date) > 0;

-- Record a 50.00 payment toward fine_id = 1 and set payment_status to PAID or PARTIAL.
-- Compares cumulative amount_paid against fine_amount to determine settlement state.
UPDATE Fines
SET amount_paid = amount_paid + 50.00,
    paid_date = CURRENT_DATE,
    payment_status = CASE
        WHEN amount_paid + 50.00 >= fine_amount THEN 'PAID'
        ELSE 'PARTIAL'
    END
WHERE fine_id = 1;

-- Retrieve all members along with their IDs, names, and current account status.
-- Demonstrates a basic SELECT query on a single table.
SELECT member_id, full_name, status FROM Members;

-- Insert a temporary author record into Authors.
-- Demonstrates a basic INSERT statement with explicit column values.
INSERT INTO Authors (author_name, country, birth_year)
VALUES ('Donald E. Knuth', 'USA', 1938);

-- Update the daily fine rate for the Fiction category to 7.50.
-- Demonstrates a targeted UPDATE using a WHERE filter on category_name.
UPDATE Categories
SET fine_per_day = 7.50
WHERE category_name = 'Fiction';

-- Delete the temporary author record added for Donald E. Knuth.
-- Demonstrates a targeted DELETE statement using a WHERE condition.
DELETE FROM Authors
WHERE author_name = 'Donald E. Knuth';

-- Retrieve borrowing records with matching member, book, and author details.
-- INNER JOIN returns only rows where matching foreign/primary keys exist in all tables.
SELECT r.issue_id, m.full_name, b.title, a.author_name, r.issue_date, r.due_date, r.status
FROM Register r
INNER JOIN Members m ON r.member_id = m.member_id
INNER JOIN Books b ON r.book_id = b.book_id
INNER JOIN Authors a ON b.author_id = a.author_id;

-- List every member and their total fines, including members who have zero fines.
-- LEFT JOIN preserves all Members rows and COALESCE converts NULL sums to 0.00.
SELECT m.member_id, m.full_name, COUNT(f.fine_id) AS fine_count,
       COALESCE(SUM(f.fine_amount), 0.00) AS total_fines
FROM Members m
LEFT JOIN Fines f ON m.member_id = f.member_id
GROUP BY m.member_id, m.full_name;

-- Summarize total book copies per category, keeping categories with at least 1 copy.
-- Uses GROUP BY for aggregation, HAVING to filter grouped totals, and ORDER BY to sort.
SELECT c.category_name, COUNT(b.book_id) AS title_count,
       COALESCE(SUM(b.total_copies), 0) AS total_copies
FROM Categories c
LEFT JOIN Books b ON c.category_id = b.category_id
GROUP BY c.category_id, c.category_name
HAVING total_copies >= 1
ORDER BY total_copies DESC, c.category_name ASC;

-- Find members whose total fine exceeds the average fine total across members.
-- Uses a nested subquery with AVG and SUM aggregate functions inside HAVING.
SELECT m.member_id, m.full_name, SUM(f.fine_amount) AS total_fine
FROM Members m
JOIN Fines f ON m.member_id = f.member_id
GROUP BY m.member_id, m.full_name
HAVING SUM(f.fine_amount) > (
    SELECT AVG(member_sum)
    FROM (
        SELECT SUM(fine_amount) AS member_sum
        FROM Fines
        GROUP BY member_id
    ) AS avg_fines
);

-- Create indexes on frequently filtered and joined columns to improve query speed.
-- Indexes help locate titles, member loan statuses, and fine payment states faster.
CREATE INDEX idx_books_title ON Books(title);
CREATE INDEX idx_register_member_status ON Register(member_id, status);
CREATE INDEX idx_fines_member_status ON Fines(member_id, payment_status);

-- Create a view showing currently unreturned loans that are past their due date.
-- Computes overdue days and estimated fines on the fly from due_date and fine_per_day.
CREATE OR REPLACE VIEW vw_overdue_loans AS
SELECT r.issue_id, m.member_id, m.full_name, m.email, b.book_id, b.title,
       r.issue_date, r.due_date,
       DATEDIFF(CURRENT_DATE, r.due_date) AS overdue_days,
       DATEDIFF(CURRENT_DATE, r.due_date) * c.fine_per_day AS calculated_fine
FROM Register r
JOIN Members m ON r.member_id = m.member_id
JOIN Books b ON r.book_id = b.book_id
JOIN Categories c ON b.category_id = c.category_id
WHERE r.return_date IS NULL
  AND CURRENT_DATE > r.due_date;

-- Create a stored procedure to issue a book after checking member and stock rules.
-- Raises a custom error if the member is missing/inactive or no copies are available.
DELIMITER //

CREATE PROCEDURE sp_issue_book(
    IN p_member_id INT,
    IN p_book_id INT,
    IN p_issue_date DATE
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_avail INT DEFAULT 0;
    DECLARE v_loan_days INT DEFAULT 14;

    SELECT status INTO v_status
    FROM Members
    WHERE member_id = p_member_id;

    SELECT b.available_copies, c.loan_days
    INTO v_avail, v_loan_days
    FROM Books b
    JOIN Categories c ON b.category_id = c.category_id
    WHERE b.book_id = p_book_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid member_id.';
    ELSEIF v_status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member account is not ACTIVE.';
    ELSEIF v_avail <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No available copies left.';
    ELSE
        INSERT INTO Register (member_id, book_id, issue_date, due_date, status)
        VALUES (p_member_id, p_book_id, p_issue_date, DATE_ADD(p_issue_date, INTERVAL v_loan_days DAY), 'ISSUED');

        UPDATE Books
        SET available_copies = available_copies - 1
        WHERE book_id = p_book_id;
    END IF;
END //

DELIMITER ;

-- Run a transaction that marks a loan returned and increments available copies.
-- COMMIT saves both changes together so the loan and stock stay synchronized.
START TRANSACTION;

UPDATE Register
SET return_date = CURRENT_DATE,
    status = 'RETURNED'
WHERE issue_id = 1 AND return_date IS NULL;

UPDATE Books
SET available_copies = available_copies + 1
WHERE book_id = 1;

COMMIT;

-- Run a test transaction that subtracts 100 copies and then rolls it back.
-- ROLLBACK discards the tentative update so invalid stock changes never persist.
START TRANSACTION;

UPDATE Books
SET available_copies = available_copies - 100
WHERE book_id = 1;

ROLLBACK;