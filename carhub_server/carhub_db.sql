-- ============================================================
-- CarHub Database Schema
-- Import via phpMyAdmin or: mysql -u root < carhub_db.sql
-- ============================================================

CREATE DATABASE IF NOT EXISTS carhub_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE carhub_db;

-- --------------------------------------------------------
-- Users (all roles: superadmin, admin, user)
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('superadmin','admin','user') NOT NULL DEFAULT 'user',
    status ENUM('active','blocked','pending') NOT NULL DEFAULT 'active',
    profile_pic VARCHAR(255) DEFAULT NULL,
    id_proof VARCHAR(255) DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Admin profiles (car owner / vendor extra info)
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS admin_profiles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    business_name VARCHAR(150) DEFAULT NULL,
    address TEXT DEFAULT NULL,
    approval_status ENUM('pending','approved','rejected') DEFAULT 'pending',
    rejection_reason TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Cars
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS cars (
    id INT AUTO_INCREMENT PRIMARY KEY,
    admin_id INT NOT NULL,
    name VARCHAR(150) NOT NULL,
    brand VARCHAR(100) NOT NULL,
    model_year INT NOT NULL,
    fuel_type ENUM('petrol','diesel','electric','hybrid') NOT NULL,
    transmission ENUM('manual','automatic') NOT NULL,
    seats INT NOT NULL DEFAULT 5,
    price_per_day DECIMAL(10,2) NOT NULL,
    km_limit INT NOT NULL DEFAULT 200,
    extra_km_charge DECIMAL(10,2) NOT NULL DEFAULT 10.00,
    location VARCHAR(200) NOT NULL,
    description TEXT DEFAULT NULL,
    status ENUM('available','booked','unavailable') DEFAULT 'available',
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (admin_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Car images
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS car_images (
    id INT AUTO_INCREMENT PRIMARY KEY,
    car_id INT NOT NULL,
    image_path VARCHAR(255) NOT NULL,
    is_primary TINYINT(1) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (car_id) REFERENCES cars(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Commission settings (set by superadmin)
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS commissions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    rate DECIMAL(5,2) NOT NULL DEFAULT 10.00,
    set_by INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (set_by) REFERENCES users(id)
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Bookings
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS bookings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    car_id INT NOT NULL,
    user_id INT NOT NULL,
    admin_id INT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    total_days INT NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,
    commission_rate DECIMAL(5,2) NOT NULL DEFAULT 10.00,
    commission_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    admin_earning DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    payment_status ENUM('pending','paid','refunded') DEFAULT 'pending',
    payment_method ENUM('cash','card','upi','wallet') DEFAULT 'cash',
    status ENUM('pending','confirmed','rejected','delivered','returned','cancelled') DEFAULT 'pending',
    notes TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (car_id) REFERENCES cars(id),
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (admin_id) REFERENCES users(id)
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Payments (dummy / simulated)
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS payments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    user_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    method ENUM('cash','card','upi','wallet') DEFAULT 'cash',
    transaction_id VARCHAR(100) DEFAULT NULL,
    status ENUM('pending','completed','failed','refunded') DEFAULT 'pending',
    paid_at TIMESTAMP NULL DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(id),
    FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Reviews
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS reviews (
    id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL UNIQUE,
    user_id INT NOT NULL,
    car_id INT NOT NULL,
    admin_id INT NOT NULL,
    rating INT NOT NULL,
    comment TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(id),
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (car_id) REFERENCES cars(id),
    FOREIGN KEY (admin_id) REFERENCES users(id),
    CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Disputes
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS disputes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    raised_by INT NOT NULL,
    description TEXT NOT NULL,
    status ENUM('open','in_review','resolved') DEFAULT 'open',
    resolution TEXT DEFAULT NULL,
    resolved_by INT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(id),
    FOREIGN KEY (raised_by) REFERENCES users(id)
) ENGINE=InnoDB;

-- --------------------------------------------------------
-- Notifications
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS notifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    type VARCHAR(50) DEFAULT 'general',
    is_read TINYINT(1) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- SEED DATA
-- ============================================================

-- Super Admin account  (password: Admin@1234)
INSERT INTO users (name, email, phone, password_hash, role, status) VALUES
('Super Admin', 'superadmin@carhub.com', '9999999999',
 '$2y$10$I6ELz/QAfHplwCMrizD1rOGV.pxyrREJQxyBYLZp0VK8/RtOHypva', 'superadmin', 'active');

-- Default commission = 10%
INSERT INTO commissions (rate, set_by) VALUES (10.00, 1);

-- Sample approved vendor admin (password: Admin@1234)
INSERT INTO users (name, email, phone, password_hash, role, status) VALUES
('Ravi Cars', 'ravi@carhub.com', '9876543210',
 '$2y$10$I6ELz/QAfHplwCMrizD1rOGV.pxyrREJQxyBYLZp0VK8/RtOHypva', 'admin', 'active');

INSERT INTO admin_profiles (user_id, business_name, address, approval_status) VALUES
(2, 'Ravi Premium Cars', 'Chennai, Tamil Nadu', 'approved');

-- Sample user (password: Admin@1234)
INSERT INTO users (name, email, phone, password_hash, role, status) VALUES
('Arjun Kumar', 'arjun@carhub.com', '9123456789',
 '$2y$10$I6ELz/QAfHplwCMrizD1rOGV.pxyrREJQxyBYLZp0VK8/RtOHypva', 'user', 'active');

-- Sample cars
INSERT INTO cars (admin_id, name, brand, model_year, fuel_type, transmission, seats, price_per_day, km_limit, extra_km_charge, location, description, status) VALUES
(2, 'City Elegance', 'Honda', 2022, 'petrol', 'automatic', 5, 1500.00, 250, 12.00, 'Chennai', 'Smooth city ride with excellent mileage', 'available'),
(2, 'Creta Power', 'Hyundai', 2023, 'diesel', 'automatic', 5, 2200.00, 200, 15.00, 'Chennai', 'Powerful SUV for long trips', 'available'),
(2, 'Swift Zest', 'Maruti Suzuki', 2021, 'petrol', 'manual', 5, 900.00, 300, 8.00, 'Chennai', 'Budget-friendly hatchback', 'available');
