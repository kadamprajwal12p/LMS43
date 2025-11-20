-- ============================================
-- LICENSE MANAGEMENT SYSTEM - PostgreSQL DATABASE SCHEMA
-- PostgreSQL Compatible
-- Auto-converted from MySQL schema
-- Updated: November 19, 2025
-- ============================================

-- Drop tables if they exist (for clean setup)
DROP TABLE IF EXISTS sales CASCADE;
DROP TABLE IF EXISTS license_usage_logs CASCADE;
DROP TABLE IF EXISTS email_notification_log CASCADE;
DROP TABLE IF EXISTS notification_settings CASCADE;
DROP TABLE IF EXISTS email_notifications CASCADE;
DROP TABLE IF EXISTS license_allocations CASCADE;
DROP TABLE IF EXISTS license_purchases CASCADE;
DROP TABLE IF EXISTS tools CASCADE;
DROP TABLE IF EXISTS vendors CASCADE;
DROP TABLE IF EXISTS clients CASCADE;
DROP TABLE IF EXISTS currencies CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS company_settings CASCADE;

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- CREATE TABLES
-- ============================================

-- Table 1: users
CREATE TABLE users (
    id VARCHAR(36) PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (role IN ('admin', 'accounts', 'user')),
    permissions JSONB DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_role ON users(role);

-- Table 2: currencies
CREATE TABLE currencies (
    id VARCHAR(36) PRIMARY KEY,
    code VARCHAR(10) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    symbol VARCHAR(10) NOT NULL,
    exchange_rate_to_inr DECIMAL(10,4) NOT NULL DEFAULT 1.0000,
    is_default BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_currencies_code ON currencies(code);

-- Table 3: clients
CREATE TABLE clients (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36) NOT NULL,
    name VARCHAR(255) NOT NULL,
    contact_person VARCHAR(255),
    email VARCHAR(255),
    phone VARCHAR(50),
    company_name VARCHAR(255),
    gst_treatment VARCHAR(100),
    source_of_supply VARCHAR(100),
    gst VARCHAR(50),
    currency_id VARCHAR(36),
    address TEXT,
    document_path VARCHAR(500),
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_clients_user_id ON clients(user_id);
CREATE INDEX idx_clients_name ON clients(name);
CREATE INDEX idx_clients_currency_id ON clients(currency_id);

-- Table 4: vendors
CREATE TABLE vendors (
    id VARCHAR(36) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    contact_person VARCHAR(255),
    email VARCHAR(255),
    phone VARCHAR(50),
    address TEXT,
    company_name VARCHAR(255),
    gst_treatment VARCHAR(100),
    source_of_supply VARCHAR(100),
    gst VARCHAR(50),
    currency_id VARCHAR(36),
    mode_of_payment VARCHAR(100),
    amount DECIMAL(15,2),
    quantity INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_vendors_name ON vendors(name);
CREATE INDEX idx_vendors_currency_id ON vendors(currency_id);

-- Table 5: tools
CREATE TABLE tools (
    id VARCHAR(36) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    vendor VARCHAR(255),
    cost_per_user DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_tools_name ON tools(name);
CREATE INDEX idx_tools_vendor ON tools(vendor);

-- Table 6: license_purchases
CREATE TABLE license_purchases (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36),
    client_id VARCHAR(36),
    tool_name VARCHAR(255) NOT NULL,
    make VARCHAR(255),
    model VARCHAR(255),
    version VARCHAR(100),
    vendor VARCHAR(255),
    cost_per_user DECIMAL(10,2) NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    total_cost DECIMAL(10,2) NOT NULL,
    total_cost_inr DECIMAL(10,2),
    purchase_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expiration_date TIMESTAMP NOT NULL,
    invoice_no VARCHAR(100),
    serial_no VARCHAR(255) UNIQUE,
    bill_path VARCHAR(500),
    currency_code VARCHAR(10) DEFAULT 'INR',
    original_amount DECIMAL(10,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_license_purchases_user_id ON license_purchases(user_id);
CREATE INDEX idx_license_purchases_client_id ON license_purchases(client_id);
CREATE INDEX idx_license_purchases_tool_name ON license_purchases(tool_name);
CREATE INDEX idx_license_purchases_vendor ON license_purchases(vendor);
CREATE INDEX idx_license_purchases_expiration ON license_purchases(expiration_date);
CREATE INDEX idx_license_purchases_serial_no ON license_purchases(serial_no);
CREATE INDEX idx_license_purchases_bill_path ON license_purchases(bill_path);

-- Table 7: sales
CREATE TABLE sales (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36) NOT NULL,
    client_id VARCHAR(36) NOT NULL,
    purchase_id VARCHAR(36) NOT NULL,
    tool_name VARCHAR(255) NOT NULL,
    vendor VARCHAR(255),
    invoice_no VARCHAR(100),
    quantity INT NOT NULL DEFAULT 1,
    purchase_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    purchase_gst DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    total_purchase_cost DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    selling_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    selling_gst DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    total_selling_price DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    net_gst_paid DECIMAL(15,2) DEFAULT 0.00,
    margin DECIMAL(15,2) DEFAULT 0.00,
    sale_date DATE NOT NULL,
    expiry_date DATE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_sales_user_id ON sales(user_id);
CREATE INDEX idx_sales_client_id ON sales(client_id);
CREATE INDEX idx_sales_purchase_id ON sales(purchase_id);
CREATE INDEX idx_sales_tool_name ON sales(tool_name);
CREATE INDEX idx_sales_sale_date ON sales(sale_date);

-- Table 8: license_allocations
CREATE TABLE license_allocations (
    id VARCHAR(36) PRIMARY KEY,
    purchase_id VARCHAR(36),
    assigned_to VARCHAR(255) NOT NULL,
    allocated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) NOT NULL CHECK (status IN ('active', 'revoked', 'expired')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_license_allocations_purchase_id ON license_allocations(purchase_id);
CREATE INDEX idx_license_allocations_status ON license_allocations(status);

-- Table 9: email_notifications
CREATE TABLE email_notifications (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36),
    license_id VARCHAR(36),
    notification_type VARCHAR(20) NOT NULL CHECK (notification_type IN ('30_days', '15_days', '5_days', '1_day', '0_days', 'expired')),
    email_sent_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    email_status VARCHAR(20) NOT NULL DEFAULT 'sent' CHECK (email_status IN ('sent', 'failed', 'pending')),
    email_subject VARCHAR(500) NOT NULL,
    email_body TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_email_notifications_user_id ON email_notifications(user_id);
CREATE INDEX idx_email_notifications_license_id ON email_notifications(license_id);
CREATE INDEX idx_email_notifications_type ON email_notifications(notification_type);

-- Table 10: email_notification_log
CREATE TABLE email_notification_log (
    id SERIAL PRIMARY KEY,
    license_id VARCHAR(36) NOT NULL,
    recipient_email VARCHAR(255) NOT NULL,
    days_until_expiry INT NOT NULL,
    sent_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_notification_log_license_id ON email_notification_log(license_id);
CREATE INDEX idx_notification_log_recipient_email ON email_notification_log(recipient_email);
CREATE INDEX idx_notification_log_sent_at ON email_notification_log(sent_at);

-- Table 11: notification_settings
CREATE TABLE notification_settings (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36) UNIQUE,
    notify_45_days SMALLINT DEFAULT 1,
    notify_30_days SMALLINT DEFAULT 1,
    notify_15_days SMALLINT DEFAULT 1,
    notify_7_days SMALLINT DEFAULT 1,
    notify_5_days SMALLINT DEFAULT 1,
    notify_1_day SMALLINT DEFAULT 1,
    notify_0_days SMALLINT DEFAULT 1,
    email_notifications_enabled SMALLINT DEFAULT 1,
    notification_time TIME DEFAULT '09:00:00',
    timezone VARCHAR(50) DEFAULT 'UTC',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_notification_settings_user_id ON notification_settings(user_id);

-- Table 12: license_usage_logs
CREATE TABLE license_usage_logs (
    id VARCHAR(36) PRIMARY KEY,
    license_id VARCHAR(36),
    user_id VARCHAR(36),
    ip_address VARCHAR(45),
    user_agent TEXT,
    accessed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_license_usage_logs_license_id ON license_usage_logs(license_id);
CREATE INDEX idx_license_usage_logs_user_id ON license_usage_logs(user_id);
CREATE INDEX idx_license_usage_logs_accessed_at ON license_usage_logs(accessed_at);

-- Table 13: company_settings
CREATE TABLE company_settings (
    id VARCHAR(36) PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    company_name VARCHAR(255) NOT NULL DEFAULT 'LicenseHub Enterprise',
    company_email VARCHAR(255),
    company_phone VARCHAR(50),
    company_address TEXT,
    company_logo_path VARCHAR(500),
    company_website VARCHAR(255),
    company_gst VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- INSERT DEFAULT DATA
-- ============================================

-- Insert users (password is "password")
INSERT INTO users (id, email, password, role) VALUES 
(uuid_generate_v4()::text, 'rohan.bhosale@cybaemtech.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'admin'),
(uuid_generate_v4()::text, 'accounts@cybaemtech.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'accounts');

-- Insert currencies
INSERT INTO currencies (id, code, name, symbol, exchange_rate_to_inr, is_default) VALUES 
(uuid_generate_v4()::text, 'INR', 'Indian Rupee', '₹', 1.0000, TRUE),
(uuid_generate_v4()::text, 'USD', 'US Dollar', '$', 83.0000, FALSE),
(uuid_generate_v4()::text, 'EUR', 'Euro', '€', 90.0000, FALSE),
(uuid_generate_v4()::text, 'AED', 'UAE Dirham', 'د.إ', 22.6500, FALSE),
(uuid_generate_v4()::text, 'GBP', 'British Pound', '£', 105.0000, FALSE),
(uuid_generate_v4()::text, 'JPY', 'Japanese Yen', '¥', 0.5600, FALSE),
(uuid_generate_v4()::text, 'CNY', 'Chinese Yuan', '¥', 11.5000, FALSE),
(uuid_generate_v4()::text, 'SGD', 'Singapore Dollar', 'S$', 62.0000, FALSE),
(uuid_generate_v4()::text, 'AUD', 'Australian Dollar', 'A$', 54.0000, FALSE),
(uuid_generate_v4()::text, 'CAD', 'Canadian Dollar', 'C$', 61.0000, FALSE);

-- Create function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_currencies_updated_at BEFORE UPDATE ON currencies FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_clients_updated_at BEFORE UPDATE ON clients FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_vendors_updated_at BEFORE UPDATE ON vendors FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_tools_updated_at BEFORE UPDATE ON tools FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_license_purchases_updated_at BEFORE UPDATE ON license_purchases FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_sales_updated_at BEFORE UPDATE ON sales FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_license_allocations_updated_at BEFORE UPDATE ON license_allocations FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_notification_settings_updated_at BEFORE UPDATE ON notification_settings FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_company_settings_updated_at BEFORE UPDATE ON company_settings FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
