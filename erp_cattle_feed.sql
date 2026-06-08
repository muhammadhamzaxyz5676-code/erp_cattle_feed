-- ============================================================
--  MySQL ERP System: Cattle Feed Factory — AgriNourish Ltd.
--  Database Management Systems Assignment
--  MySQL 8.x Compatible
-- ============================================================

DROP DATABASE IF EXISTS agrinourish_erp;
CREATE DATABASE agrinourish_erp CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE agrinourish_erp;

-- ============================================================
-- PART B — DDL: CREATE TABLE STATEMENTS
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 1: raw_materials
-- ─────────────────────────────────────────────────────────────
CREATE TABLE raw_materials (
    material_id     INT             NOT NULL AUTO_INCREMENT,
    name            VARCHAR(120)    NOT NULL,
    category        ENUM('Grain','Mineral','Vitamin','Additive','Fiber','Protein') NOT NULL,
    unit_of_measure ENUM('kg','g','liter','ton') NOT NULL DEFAULT 'kg',
    reorder_level   DECIMAL(10,2)   NOT NULL DEFAULT 0 CHECK (reorder_level >= 0),
    current_stock   DECIMAL(10,2)   NOT NULL DEFAULT 0 CHECK (current_stock >= 0),
    cost_per_unit   DECIMAL(10,4)   NOT NULL CHECK (cost_per_unit > 0),
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (material_id),
    UNIQUE KEY uq_material_name (name)
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 2a: suppliers  (referenced by purchase_orders)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE suppliers (
    supplier_id     INT             NOT NULL AUTO_INCREMENT,
    name            VARCHAR(150)    NOT NULL,
    contact_person  VARCHAR(100),
    phone           VARCHAR(20),
    email           VARCHAR(150),
    address         TEXT,
    country         VARCHAR(80)     NOT NULL DEFAULT 'Pakistan',
    status          ENUM('Active','Inactive','Blacklisted') NOT NULL DEFAULT 'Active',
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (supplier_id),
    UNIQUE KEY uq_supplier_email (email)
);

-- ─────────────────────────────────────────────────────────────
-- Employees (referenced by purchase_orders, production_batches)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE employees (
    employee_id     INT             NOT NULL AUTO_INCREMENT,
    name            VARCHAR(100)    NOT NULL,
    designation     VARCHAR(80)     NOT NULL,
    department      VARCHAR(80)     NOT NULL,
    phone           VARCHAR(20),
    hire_date       DATE            NOT NULL,
    salary          DECIMAL(10,2)   NOT NULL CHECK (salary > 0),
    supervisor_id   INT,            -- self-referencing FK
    PRIMARY KEY (employee_id),
    CONSTRAINT fk_emp_supervisor FOREIGN KEY (supervisor_id)
        REFERENCES employees(employee_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 2b: purchase_orders
-- ─────────────────────────────────────────────────────────────
CREATE TABLE purchase_orders (
    po_id               INT             NOT NULL AUTO_INCREMENT,
    supplier_id         INT             NOT NULL,
    order_date          DATE            NOT NULL,
    expected_delivery   DATE,
    status              ENUM('Draft','Sent','Partially Received','Received','Cancelled')
                                        NOT NULL DEFAULT 'Draft',
    total_amount        DECIMAL(12,2)   NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    approved_by         INT,            -- nullable: FK to employees
    created_at          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (po_id),
    CONSTRAINT fk_po_supplier  FOREIGN KEY (supplier_id)
        REFERENCES suppliers(supplier_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_po_approver  FOREIGN KEY (approved_by)
        REFERENCES employees(employee_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 2c: purchase_order_items
-- ─────────────────────────────────────────────────────────────
CREATE TABLE purchase_order_items (
    item_id             INT             NOT NULL AUTO_INCREMENT,
    po_id               INT             NOT NULL,
    raw_material_id     INT             NOT NULL,
    quantity_ordered    DECIMAL(10,2)   NOT NULL CHECK (quantity_ordered > 0),
    unit_price          DECIMAL(10,4)   NOT NULL CHECK (unit_price > 0),
    quantity_received   DECIMAL(10,2)   NOT NULL DEFAULT 0 CHECK (quantity_received >= 0),
    PRIMARY KEY (item_id),
    UNIQUE KEY uq_po_material (po_id, raw_material_id),   -- same material can't repeat in one PO
    CONSTRAINT fk_poi_po       FOREIGN KEY (po_id)
        REFERENCES purchase_orders(po_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_poi_material FOREIGN KEY (raw_material_id)
        REFERENCES raw_materials(material_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_received_lte_ordered
        CHECK (quantity_received <= quantity_ordered)
);

-- ─────────────────────────────────────────────────────────────
-- Material Stock Movements (audit trail)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE material_stock_movements (
    movement_id     INT             NOT NULL AUTO_INCREMENT,
    material_id     INT             NOT NULL,
    movement_type   ENUM('Receipt','Production Use','Adjustment','Wastage','Return') NOT NULL,
    quantity        DECIMAL(10,2)   NOT NULL,   -- positive = in, negative = out
    reference_id    INT,                         -- po_id or batch_id depending on type
    moved_at        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    notes           VARCHAR(255),
    PRIMARY KEY (movement_id),
    CONSTRAINT fk_msm_material FOREIGN KEY (material_id)
        REFERENCES raw_materials(material_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 3a: product_categories
-- ─────────────────────────────────────────────────────────────
CREATE TABLE product_categories (
    category_id     INT             NOT NULL AUTO_INCREMENT,
    name            VARCHAR(100)    NOT NULL,
    description     TEXT,
    target_animal   VARCHAR(80)     NOT NULL,
    PRIMARY KEY (category_id),
    UNIQUE KEY uq_category_name (name)
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 3b: products
-- ─────────────────────────────────────────────────────────────
CREATE TABLE products (
    product_id      INT             NOT NULL AUTO_INCREMENT,
    category_id     INT             NOT NULL,
    name            VARCHAR(150)    NOT NULL,
    sku             VARCHAR(50)     NOT NULL,
    description     TEXT,
    price_per_unit  DECIMAL(10,2)   NOT NULL CHECK (price_per_unit > 0),
    unit_weight_kg  DECIMAL(8,2)    NOT NULL CHECK (unit_weight_kg > 0),
    is_active       BOOLEAN         NOT NULL DEFAULT TRUE,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (product_id),
    UNIQUE KEY uq_product_sku (sku),
    CONSTRAINT fk_prod_category FOREIGN KEY (category_id)
        REFERENCES product_categories(category_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 3c: formulas
-- ─────────────────────────────────────────────────────────────
CREATE TABLE formulas (
    formula_id      INT             NOT NULL AUTO_INCREMENT,
    product_id      INT             NOT NULL,
    version         VARCHAR(20)     NOT NULL,
    effective_date  DATE            NOT NULL,
    created_by      INT,
    is_current      BOOLEAN         NOT NULL DEFAULT FALSE,
    notes           TEXT,
    PRIMARY KEY (formula_id),
    UNIQUE KEY uq_formula_version (product_id, version),
    CONSTRAINT fk_formula_product    FOREIGN KEY (product_id)
        REFERENCES products(product_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_formula_created_by FOREIGN KEY (created_by)
        REFERENCES employees(employee_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 3d: formula_ingredients
-- ─────────────────────────────────────────────────────────────
CREATE TABLE formula_ingredients (
    ingredient_id           INT             NOT NULL AUTO_INCREMENT,
    formula_id              INT             NOT NULL,
    material_id             INT             NOT NULL,
    quantity_per_batch_kg   DECIMAL(10,4)   NOT NULL CHECK (quantity_per_batch_kg > 0),
    percentage              DECIMAL(5,2)    NOT NULL CHECK (percentage > 0 AND percentage <= 100),
    PRIMARY KEY (ingredient_id),
    UNIQUE KEY uq_formula_material (formula_id, material_id),
    CONSTRAINT fk_fi_formula   FOREIGN KEY (formula_id)
        REFERENCES formulas(formula_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_fi_material  FOREIGN KEY (material_id)
        REFERENCES raw_materials(material_id) ON DELETE RESTRICT ON UPDATE CASCADE
    -- NOTE: sum of percentages = 100 enforced in sp_create_production_batch / application layer
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 4a: production_batches
-- ─────────────────────────────────────────────────────────────
CREATE TABLE production_batches (
    batch_id                INT             NOT NULL AUTO_INCREMENT,
    product_id              INT             NOT NULL,
    formula_id              INT             NOT NULL,
    planned_quantity_kg     DECIMAL(10,2)   NOT NULL CHECK (planned_quantity_kg > 0),
    actual_quantity_kg      DECIMAL(10,2)   CHECK (actual_quantity_kg >= 0),  -- NULL until done
    start_time              DATETIME        NOT NULL,
    end_time                DATETIME,
    status                  ENUM('Planned','In Progress','Completed','QA Failed','Cancelled')
                                            NOT NULL DEFAULT 'Planned',
    supervisor_id           INT,
    created_at              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (batch_id),
    CONSTRAINT chk_batch_times CHECK (end_time IS NULL OR end_time > start_time),
    CONSTRAINT fk_batch_product    FOREIGN KEY (product_id)
        REFERENCES products(product_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_batch_formula    FOREIGN KEY (formula_id)
        REFERENCES formulas(formula_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_batch_supervisor FOREIGN KEY (supervisor_id)
        REFERENCES employees(employee_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 4b: batch_material_usage
-- ─────────────────────────────────────────────────────────────
CREATE TABLE batch_material_usage (
    usage_id        INT             NOT NULL AUTO_INCREMENT,
    batch_id        INT             NOT NULL,
    material_id     INT             NOT NULL,
    planned_qty     DECIMAL(10,4)   NOT NULL CHECK (planned_qty > 0),
    actual_qty      DECIMAL(10,4)   NOT NULL DEFAULT 0 CHECK (actual_qty >= 0),
    variance        DECIMAL(10,4)   GENERATED ALWAYS AS (actual_qty - planned_qty) STORED,
    PRIMARY KEY (usage_id),
    UNIQUE KEY uq_batch_material (batch_id, material_id),
    CONSTRAINT fk_bmu_batch    FOREIGN KEY (batch_id)
        REFERENCES production_batches(batch_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_bmu_material FOREIGN KEY (material_id)
        REFERENCES raw_materials(material_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- customers
-- ─────────────────────────────────────────────────────────────
CREATE TABLE customers (
    customer_id     INT             NOT NULL AUTO_INCREMENT,
    name            VARCHAR(150)    NOT NULL,
    contact_person  VARCHAR(100),
    phone           VARCHAR(20),
    email           VARCHAR(150),
    address         TEXT,
    customer_type   ENUM('Farm','Dealer','Wholesale','Retail') NOT NULL DEFAULT 'Farm',
    credit_limit    DECIMAL(12,2)   NOT NULL DEFAULT 0 CHECK (credit_limit >= 0),
    balance_due     DECIMAL(12,2)   NOT NULL DEFAULT 0,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (customer_id),
    UNIQUE KEY uq_customer_email (email)
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 5a: sales_orders
-- ─────────────────────────────────────────────────────────────
CREATE TABLE sales_orders (
    order_id        INT             NOT NULL AUTO_INCREMENT,
    customer_id     INT             NOT NULL,
    order_date      DATE            NOT NULL,
    delivery_date   DATE            NOT NULL,
    status          ENUM('Pending','Confirmed','In Production','Dispatched','Delivered','Cancelled')
                                    NOT NULL DEFAULT 'Pending',
    total_amount    DECIMAL(12,2)   NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    payment_status  ENUM('Unpaid','Partially Paid','Paid','Overdue') NOT NULL DEFAULT 'Unpaid',
    created_by      INT,
    created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (order_id),
    CONSTRAINT chk_so_dates CHECK (delivery_date >= order_date),
    CONSTRAINT fk_so_customer   FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_so_created_by FOREIGN KEY (created_by)
        REFERENCES employees(employee_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- Q3 Table 5b: sales_order_items
-- ─────────────────────────────────────────────────────────────
CREATE TABLE sales_order_items (
    item_id         INT             NOT NULL AUTO_INCREMENT,
    order_id        INT             NOT NULL,
    product_id      INT             NOT NULL,
    quantity        DECIMAL(10,2)   NOT NULL CHECK (quantity > 0),
    unit_price      DECIMAL(10,2)   NOT NULL CHECK (unit_price > 0),
    discount_pct    DECIMAL(4,2)    NOT NULL DEFAULT 0 CHECK (discount_pct >= 0 AND discount_pct <= 100),
    line_total      DECIMAL(12,2)   GENERATED ALWAYS AS
                        (ROUND(quantity * unit_price * (1 - discount_pct / 100), 2)) STORED,
    PRIMARY KEY (item_id),
    CONSTRAINT fk_soi_order   FOREIGN KEY (order_id)
        REFERENCES sales_orders(order_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_soi_product FOREIGN KEY (product_id)
        REFERENCES products(product_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- vehicles
-- ─────────────────────────────────────────────────────────────
CREATE TABLE vehicles (
    vehicle_id          INT             NOT NULL AUTO_INCREMENT,
    registration_no     VARCHAR(20)     NOT NULL,
    vehicle_type        ENUM('Truck','Pickup','Van','Tanker') NOT NULL,
    capacity_kg         DECIMAL(10,2)   NOT NULL CHECK (capacity_kg > 0),
    status              ENUM('Available','In Use','Maintenance','Retired') NOT NULL DEFAULT 'Available',
    PRIMARY KEY (vehicle_id),
    UNIQUE KEY uq_vehicle_reg (registration_no)
);

-- ─────────────────────────────────────────────────────────────
-- deliveries
-- ─────────────────────────────────────────────────────────────
CREATE TABLE deliveries (
    delivery_id     INT             NOT NULL AUTO_INCREMENT,
    order_id        INT             NOT NULL,
    vehicle_id      INT,
    driver_id       INT,
    dispatch_date   DATETIME,
    delivered_date  DATETIME,
    status          ENUM('Scheduled','Dispatched','Delivered','Failed') NOT NULL DEFAULT 'Scheduled',
    PRIMARY KEY (delivery_id),
    CONSTRAINT fk_del_order   FOREIGN KEY (order_id)
        REFERENCES sales_orders(order_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_del_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(vehicle_id) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_del_driver  FOREIGN KEY (driver_id)
        REFERENCES employees(employee_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- invoices
-- ─────────────────────────────────────────────────────────────
CREATE TABLE invoices (
    invoice_id      INT             NOT NULL AUTO_INCREMENT,
    order_id        INT             NOT NULL,
    invoice_date    DATE            NOT NULL,
    due_date        DATE            NOT NULL,
    amount          DECIMAL(12,2)   NOT NULL CHECK (amount > 0),
    tax_amount      DECIMAL(10,2)   NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    total_amount    DECIMAL(12,2)   GENERATED ALWAYS AS (amount + tax_amount) STORED,
    is_paid         BOOLEAN         NOT NULL DEFAULT FALSE,
    PRIMARY KEY (invoice_id),
    CONSTRAINT fk_inv_order FOREIGN KEY (order_id)
        REFERENCES sales_orders(order_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ─────────────────────────────────────────────────────────────
-- payments
-- ─────────────────────────────────────────────────────────────
CREATE TABLE payments (
    payment_id      INT             NOT NULL AUTO_INCREMENT,
    invoice_id      INT             NOT NULL,
    payment_date    DATE            NOT NULL,
    amount          DECIMAL(12,2)   NOT NULL CHECK (amount > 0),
    payment_method  ENUM('Cash','Bank Transfer','Cheque','Online') NOT NULL,
    reference_no    VARCHAR(100),
    PRIMARY KEY (payment_id),
    CONSTRAINT fk_pay_invoice FOREIGN KEY (invoice_id)
        REFERENCES invoices(invoice_id) ON DELETE RESTRICT ON UPDATE CASCADE
);


-- ============================================================
-- PART C — DML: SAMPLE DATA
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- Employees
-- ─────────────────────────────────────────────────────────────
INSERT INTO employees (name, designation, department, phone, hire_date, salary, supervisor_id) VALUES
('Tariq Mehmood',  'General Manager',       'Management',   '0300-1111111', '2018-03-01', 250000.00, NULL),
('Ayesha Siddiqui','Production Manager',    'Production',   '0301-2222222', '2019-06-15', 180000.00, 1),
('Bilal Raza',     'Procurement Officer',   'Supply Chain', '0302-3333333', '2020-01-10', 120000.00, 1),
('Sana Nawaz',     'QA Supervisor',         'Quality',      '0303-4444444', '2020-07-20', 130000.00, 2),
('Usman Ali',      'Production Supervisor', 'Production',   '0304-5555555', '2021-03-05', 110000.00, 2),
('Rabia Khan',     'Sales Executive',       'Sales',        '0305-6666666', '2021-09-01', 100000.00, 1),
('Hamid Shah',     'Driver',                'Logistics',    '0306-7777777', '2022-01-15',  55000.00, 1);

-- ─────────────────────────────────────────────────────────────
-- Suppliers
-- ─────────────────────────────────────────────────────────────
INSERT INTO suppliers (name, contact_person, phone, email, address, country, status) VALUES
('Punjab Grain Traders',    'Khalid Farooq',   '042-3456789', 'khalid@pgt.pk',     'Lahore, Punjab',        'Pakistan', 'Active'),
('National Minerals Co.',   'Asif Iqbal',      '051-7654321', 'asif@natmin.pk',    'Rawalpindi, Punjab',    'Pakistan', 'Active'),
('Vitarich Supplements',    'Sara Malik',      '021-9876543', 'sara@vitarich.pk',  'Karachi, Sindh',        'Pakistan', 'Active'),
('Al-Barakah Agri Inputs',  'Noman Butt',      '055-1122334', 'noman@albarakah.pk','Faisalabad, Punjab',   'Pakistan', 'Active'),
('Green Valley Proteins',   'Zubair Ahmed',    '061-5544332', 'zubair@gvp.pk',     'Multan, Punjab',        'Pakistan', 'Inactive');

-- ─────────────────────────────────────────────────────────────
-- Raw Materials
-- ─────────────────────────────────────────────────────────────
INSERT INTO raw_materials (name, category, unit_of_measure, reorder_level, current_stock, cost_per_unit) VALUES
('Maize (Corn)',            'Grain',    'kg',  5000, 18000, 42.5000),
('Wheat Bran',              'Fiber',    'kg',  3000, 12000, 28.0000),
('Soybean Meal',            'Protein',  'kg',  4000, 15000, 95.0000),
('Cottonseed Cake',         'Protein',  'kg',  2000,  8500, 72.0000),
('Dicalcium Phosphate',     'Mineral',  'kg',   500,  2200, 185.0000),
('Limestone Powder',        'Mineral',  'kg',   800,  3500,  22.0000),
('Common Salt (NaCl)',      'Mineral',  'kg',   300,  1500,  18.0000),
('Vitamin A Premix',        'Vitamin',  'g',    200,   950, 320.0000),
('Vitamin D3 Premix',       'Vitamin',  'g',    200,   870, 410.0000),
('Toxin Binder',            'Additive', 'kg',   100,   450, 550.0000),
('Rice Husk',               'Fiber',    'kg',  2000,  9000,  12.0000),
('Canola Meal',             'Protein',  'kg',  1500,  6000,  88.0000);

-- ─────────────────────────────────────────────────────────────
-- Product Categories
-- ─────────────────────────────────────────────────────────────
INSERT INTO product_categories (name, description, target_animal) VALUES
('Dairy Cattle Feed',  'High-energy feeds for milk-producing cows',        'Dairy Cattle'),
('Beef Cattle Feed',   'Growth-optimised feeds for beef cattle',            'Beef Cattle'),
('Poultry Feed',       'Layer and broiler feed formulations',               'Poultry'),
('Goat & Sheep Feed',  'Balanced nutrition for small ruminants',            'Goat/Sheep'),
('Calf Starter Feed',  'Early-life nutrition for calves up to 3 months',    'Calf');

-- ─────────────────────────────────────────────────────────────
-- Products
-- ─────────────────────────────────────────────────────────────
INSERT INTO products (category_id, name, sku, description, price_per_unit, unit_weight_kg, is_active) VALUES
(1, 'DairyCare Premium Pellet',  'DC-PREM-50',  'Premium 18% CP pellet for high-yield dairy cows',  4800.00, 50, TRUE),
(1, 'DairyCare Standard Mash',   'DC-STD-50',   'Standard dairy mash for moderate producers',        3900.00, 50, TRUE),
(2, 'BeefMax Growth Pellet',     'BF-MAX-50',   'High-energy pellet for rapid beef cattle growth',   4200.00, 50, TRUE),
(3, 'LayerPro Concentrate',      'PL-LAY-25',   'Layer hen concentrate with 16% CP',                 2600.00, 25, TRUE),
(4, 'GoatBalance Crumble',       'GS-BAL-25',   'Balanced crumble for goats and sheep',             2200.00, 25, TRUE),
(5, 'CalfStart Texturised',      'CF-STR-20',   'Highly palatable starter for pre-weaned calves',   3100.00, 20, TRUE);

-- ─────────────────────────────────────────────────────────────
-- Formulas
-- ─────────────────────────────────────────────────────────────
INSERT INTO formulas (product_id, version, effective_date, created_by, is_current, notes) VALUES
(1, 'v1.0', '2024-01-01', 2, FALSE, 'Original formula'),
(1, 'v2.0', '2025-03-01', 2, TRUE,  'Revised: increased soybean, added canola'),
(2, 'v1.0', '2024-01-01', 2, TRUE,  'Standard dairy mash formula'),
(3, 'v1.0', '2024-06-01', 2, TRUE,  'BeefMax initial formulation');

-- Formula 2 (DC-PREM-50 v2.0, formula_id=2) — total ~100%
INSERT INTO formula_ingredients (formula_id, material_id, quantity_per_batch_kg, percentage) VALUES
(2, 1,  320.00, 32.00),   -- Maize
(2, 3,  180.00, 18.00),   -- Soybean Meal
(2, 12, 120.00, 12.00),   -- Canola Meal
(2, 2,  200.00, 20.00),   -- Wheat Bran
(2, 5,   50.00,  5.00),   -- Dicalcium Phosphate
(2, 6,   80.00,  8.00),   -- Limestone Powder
(2, 7,   30.00,  3.00),   -- Salt
(2, 8,    5.00,  0.50),   -- Vitamin A Premix
(2, 9,    5.00,  0.50),   -- Vitamin D3 Premix
(2, 10,  10.00,  1.00);   -- Toxin Binder

-- Formula 3 (DC-STD-50 v1.0, formula_id=3)
INSERT INTO formula_ingredients (formula_id, material_id, quantity_per_batch_kg, percentage) VALUES
(3, 1,  380.00, 38.00),
(3, 2,  250.00, 25.00),
(3, 4,  150.00, 15.00),   -- Cottonseed Cake
(3, 6,   80.00,  8.00),
(3, 5,   60.00,  6.00),
(3, 7,   40.00,  4.00),
(3, 11,  30.00,  3.00),   -- Rice Husk
(3, 8,    5.00,  0.50),
(3, 9,    5.00,  0.50);

-- Formula 4 (BeefMax v1.0, formula_id=4)
INSERT INTO formula_ingredients (formula_id, material_id, quantity_per_batch_kg, percentage) VALUES
(4, 1,  350.00, 35.00),
(4, 3,  200.00, 20.00),
(4, 4,  150.00, 15.00),
(4, 2,  150.00, 15.00),
(4, 5,   50.00,  5.00),
(4, 6,   60.00,  6.00),
(4, 7,   25.00,  2.50),
(4, 10,  15.00,  1.50);

-- ─────────────────────────────────────────────────────────────
-- Production Batches (4 completed, 1 in progress)
-- ─────────────────────────────────────────────────────────────
INSERT INTO production_batches
    (product_id, formula_id, planned_quantity_kg, actual_quantity_kg, start_time, end_time, status, supervisor_id)
VALUES
(1, 2,  1000.00,  996.50, '2025-10-05 07:00:00', '2025-10-05 14:30:00', 'Completed', 5),
(1, 2,  1000.00, 1002.00, '2025-10-12 07:00:00', '2025-10-12 15:00:00', 'Completed', 5),
(2, 3,   500.00,  498.00, '2025-10-18 08:00:00', '2025-10-18 13:00:00', 'Completed', 5),
(3, 4,   800.00,  795.00, '2025-11-02 07:00:00', '2025-11-02 16:00:00', 'Completed', 5),
(1, 2,  1000.00,    NULL, '2025-12-01 08:00:00', NULL,                  'In Progress', 5);

-- Batch material usage for batch 1
INSERT INTO batch_material_usage (batch_id, material_id, planned_qty, actual_qty) VALUES
(1, 1,  320.00, 322.00),
(1, 3,  180.00, 179.50),
(1, 12, 120.00, 119.00),
(1, 2,  200.00, 201.00),
(1, 5,   50.00,  50.00),
(1, 6,   80.00,  79.50),
(1, 7,   30.00,  30.00),
(1, 8,    5.00,   5.00),
(1, 9,    5.00,   5.00),
(1, 10,  10.00,   5.50);  -- intentional large variance for query demo

-- ─────────────────────────────────────────────────────────────
-- Customers
-- ─────────────────────────────────────────────────────────────
INSERT INTO customers (name, contact_person, phone, email, address, customer_type, credit_limit, balance_due) VALUES
('Chaudhry Dairy Farm',     'Imran Chaudhry',  '0311-1010101', 'imran@chaudhry.pk',   'Sheikhupura, Punjab',   'Farm',      500000.00,  85000.00),
('Al-Madina Livestock',     'Tariq Javed',     '0312-2020202', 'tariq@almadina.pk',   'Gujranwala, Punjab',    'Dealer',    300000.00,  45000.00),
('Pak Poultry House',       'Nadia Akhtar',    '0313-3030303', 'nadia@pakpoultry.pk', 'Lahore, Punjab',        'Wholesale', 750000.00,       0.00),
('Green Pastures Farm',     'Shahid Hussain',  '0314-4040404', 'shahid@greenpf.pk',   'Okara, Punjab',         'Farm',      200000.00, 120000.00),
('Rizvi Agri Traders',      'Ali Rizvi',       '0315-5050505', 'ali@rizviagri.pk',    'Hyderabad, Sindh',      'Retail',    150000.00,  30000.00);

-- ─────────────────────────────────────────────────────────────
-- Vehicles
-- ─────────────────────────────────────────────────────────────
INSERT INTO vehicles (registration_no, vehicle_type, capacity_kg, status) VALUES
('LHR-2345-A', 'Truck',  10000.00, 'Available'),
('LHR-6789-B', 'Truck',   8000.00, 'Available'),
('LHR-1122-C', 'Pickup',  2000.00, 'In Use');

-- ─────────────────────────────────────────────────────────────
-- Purchase Orders
-- ─────────────────────────────────────────────────────────────
INSERT INTO purchase_orders (supplier_id, order_date, expected_delivery, status, total_amount, approved_by) VALUES
(1, '2025-09-01', '2025-09-08',  'Received',           756000.00, 1),
(2, '2025-09-10', '2025-09-18',  'Received',           407000.00, 1),
(3, '2025-10-01', '2025-10-10',  'Partially Received', 321500.00, 1),
(4, '2025-11-05', '2025-11-15',  'Sent',               185000.00, NULL),
(1, '2025-12-01', '2025-12-10',  'Draft',              630000.00, NULL);

INSERT INTO purchase_order_items (po_id, raw_material_id, quantity_ordered, unit_price, quantity_received) VALUES
-- PO 1: Grains from Punjab Grain Traders
(1, 1, 10000.00, 42.50, 10000.00),
(1, 2,  8000.00, 28.00,  8000.00),
(1, 11, 5000.00, 12.00,  5000.00),
-- PO 2: Minerals from National Minerals Co.
(2, 5,  1000.00, 185.00,  1000.00),
(2, 6,  2000.00,  22.00,  2000.00),
(2, 7,  1500.00,  18.00,  1500.00),
-- PO 3: Vitamins from Vitarich
(3, 8,   500.00, 320.00,   300.00),
(3, 9,   500.00, 410.00,   200.00),
-- PO 4: Additives
(4, 10,  300.00, 550.00,     0.00);

-- ─────────────────────────────────────────────────────────────
-- Sales Orders
-- ─────────────────────────────────────────────────────────────
INSERT INTO sales_orders (customer_id, order_date, delivery_date, status, total_amount, payment_status, created_by) VALUES
(1, '2025-10-10', '2025-10-20', 'Delivered',   192000.00, 'Partially Paid', 6),
(2, '2025-10-15', '2025-10-25', 'Delivered',   117000.00, 'Paid',           6),
(3, '2025-11-01', '2025-11-12', 'Dispatched',  312000.00, 'Unpaid',         6),
(4, '2025-11-20', '2025-11-30', 'Confirmed',   124000.00, 'Unpaid',         6),
(1, '2025-12-01', '2025-12-15', 'Pending',      96000.00, 'Unpaid',         6),
(5, '2025-09-05', '2025-09-15', 'Delivered',    88000.00, 'Overdue',        6);

INSERT INTO sales_order_items (order_id, product_id, quantity, unit_price, discount_pct) VALUES
-- Order 1
(1, 1, 20.00, 4800.00, 0.00),
(1, 2, 10.00, 3900.00, 5.00),
-- Order 2
(2, 2, 15.00, 3900.00, 0.00),
(2, 5,  5.00, 2200.00, 0.00),
-- Order 3
(3, 1, 40.00, 4800.00, 0.00),
(3, 4, 20.00, 2600.00, 5.00),
-- Order 4
(4, 1, 15.00, 4800.00, 0.00),
(4, 2, 10.00, 3900.00, 0.00),
-- Order 5
(5, 1, 20.00, 4800.00, 0.00),
-- Order 6
(6, 3, 10.00, 4200.00, 5.00),
(6, 5, 10.00, 2200.00, 0.00);

-- ─────────────────────────────────────────────────────────────
-- Invoices & Payments
-- ─────────────────────────────────────────────────────────────
INSERT INTO invoices (order_id, invoice_date, due_date, amount, tax_amount, is_paid) VALUES
(1, '2025-10-20', '2025-11-20', 192000.00, 0.00, FALSE),
(2, '2025-10-25', '2025-11-25', 117000.00, 0.00, TRUE),
(3, '2025-11-12', '2025-12-12', 312000.00, 0.00, FALSE),
(6, '2025-09-15', '2025-10-15', 88000.00,  0.00, FALSE);

INSERT INTO payments (invoice_id, payment_date, amount, payment_method, reference_no) VALUES
(1, '2025-11-01', 107000.00, 'Bank Transfer', 'TXN-2025-10011'),
(2, '2025-11-20', 117000.00, 'Cheque',        'CHQ-445566'),
(4, '2025-10-01',  30000.00, 'Cash',           NULL);

-- ─────────────────────────────────────────────────────────────
-- Deliveries
-- ─────────────────────────────────────────────────────────────
INSERT INTO deliveries (order_id, vehicle_id, driver_id, dispatch_date, delivered_date, status) VALUES
(1, 1, 7, '2025-10-20 09:00:00', '2025-10-20 16:00:00', 'Delivered'),
(2, 2, 7, '2025-10-25 08:00:00', '2025-10-25 14:00:00', 'Delivered'),
(3, 1, 7, '2025-11-12 09:00:00', NULL,                  'Dispatched'),
(6, 2, 7, '2025-09-15 09:00:00', '2025-09-15 17:00:00', 'Delivered');


-- ============================================================
-- PART D — SELECT QUERIES
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- Q5.1: Raw materials below reorder level (most urgent first)
-- ─────────────────────────────────────────────────────────────
SELECT
    name                                            AS material_name,
    category,
    current_stock,
    reorder_level,
    ROUND(reorder_level - current_stock, 2)         AS shortage
FROM raw_materials
WHERE current_stock < reorder_level
ORDER BY shortage DESC;

-- ─────────────────────────────────────────────────────────────
-- Q5.2: Unpaid / Overdue orders in the last 30 days
-- ─────────────────────────────────────────────────────────────
SELECT
    so.order_id,
    c.name                                          AS customer_name,
    so.order_date,
    so.total_amount,
    so.payment_status,
    DATEDIFF(CURDATE(), so.order_date)              AS days_since_order
FROM sales_orders so
JOIN customers c ON so.customer_id = c.customer_id
WHERE so.payment_status IN ('Unpaid', 'Overdue')
  AND so.order_date >= CURDATE() - INTERVAL 30 DAY
ORDER BY days_since_order DESC;

-- ─────────────────────────────────────────────────────────────
-- Q5.3: Top 5 best-selling products by quantity & revenue
-- ─────────────────────────────────────────────────────────────
SELECT
    p.product_id,
    p.name                                          AS product_name,
    p.sku,
    SUM(soi.quantity)                               AS total_qty_sold,
    SUM(soi.line_total)                             AS total_revenue
FROM sales_order_items soi
JOIN products p         ON soi.product_id = p.product_id
JOIN sales_orders so    ON soi.order_id   = so.order_id
WHERE so.status IN ('Delivered', 'Dispatched')
GROUP BY p.product_id, p.name, p.sku
ORDER BY total_qty_sold DESC
LIMIT 5;

-- ─────────────────────────────────────────────────────────────
-- Q5.4: Supplier PO summary — current year, min 2 POs
-- ─────────────────────────────────────────────────────────────
SELECT
    s.supplier_id,
    s.name                                          AS supplier_name,
    COUNT(po.po_id)                                 AS total_pos,
    SUM(po.total_amount)                            AS total_value,
    ROUND(AVG(po.total_amount), 2)                  AS avg_po_value
FROM purchase_orders po
JOIN suppliers s ON po.supplier_id = s.supplier_id
WHERE YEAR(po.order_date) = YEAR(CURDATE())
GROUP BY s.supplier_id, s.name
HAVING COUNT(po.po_id) >= 2
ORDER BY total_value DESC;

-- ─────────────────────────────────────────────────────────────
-- Q5.5: Batches with >5% material usage variance
-- ─────────────────────────────────────────────────────────────
SELECT
    pb.batch_id,
    p.name                                                          AS product_name,
    rm.name                                                         AS material_name,
    bmu.planned_qty,
    bmu.actual_qty,
    bmu.variance,
    ROUND(ABS(bmu.variance) / bmu.planned_qty * 100, 2)            AS variance_pct
FROM batch_material_usage bmu
JOIN production_batches pb ON bmu.batch_id   = pb.batch_id
JOIN products p            ON pb.product_id  = p.product_id
JOIN raw_materials rm      ON bmu.material_id = rm.material_id
WHERE ABS(bmu.variance) / bmu.planned_qty * 100 > 5
ORDER BY variance_pct DESC;

-- ─────────────────────────────────────────────────────────────
-- Q6.1: Production Cost Report (Completed batches)
-- ─────────────────────────────────────────────────────────────
SELECT
    pb.batch_id,
    p.name                                                          AS product_name,
    pb.start_time,
    pb.end_time,
    pb.actual_quantity_kg,
    -- Actual material cost
    SUM(bmu.actual_qty * rm.cost_per_unit)                         AS actual_material_cost,
    -- Cost per kg produced
    ROUND(SUM(bmu.actual_qty * rm.cost_per_unit)
          / NULLIF(pb.actual_quantity_kg, 0), 4)                   AS cost_per_kg,
    -- Planned (baseline) cost from formula ingredients
    SUM(fi.quantity_per_batch_kg * rm.cost_per_unit)               AS planned_material_cost,
    -- Cost variance (actual - planned)
    ROUND(SUM(bmu.actual_qty * rm.cost_per_unit)
        - SUM(fi.quantity_per_batch_kg * rm.cost_per_unit), 2)     AS cost_variance
FROM production_batches pb
JOIN products p              ON pb.product_id   = p.product_id
JOIN formulas f              ON pb.formula_id   = f.formula_id
JOIN formula_ingredients fi  ON fi.formula_id   = f.formula_id
JOIN batch_material_usage bmu ON bmu.batch_id   = pb.batch_id
                              AND bmu.material_id = fi.material_id
JOIN raw_materials rm        ON rm.material_id  = bmu.material_id
WHERE pb.status = 'Completed'
GROUP BY pb.batch_id, p.name, pb.start_time, pb.end_time, pb.actual_quantity_kg
ORDER BY pb.batch_id;

-- ─────────────────────────────────────────────────────────────
-- Q6.2: Customer Account Statement (customer_id = 1)
-- ─────────────────────────────────────────────────────────────
SELECT
    so.order_id,
    so.order_date,
    so.status                                       AS order_status,
    so.total_amount                                 AS order_total,
    inv.invoice_id,
    inv.invoice_date,
    inv.due_date,
    inv.total_amount                                AS invoice_total,
    COALESCE(SUM(pay.amount), 0)                    AS total_paid,
    ROUND(inv.total_amount - COALESCE(SUM(pay.amount), 0), 2) AS outstanding_balance
FROM sales_orders so
JOIN invoices inv    ON inv.order_id    = so.order_id
LEFT JOIN payments pay ON pay.invoice_id = inv.invoice_id
WHERE so.customer_id = 1
GROUP BY so.order_id, so.order_date, so.status, so.total_amount,
         inv.invoice_id, inv.invoice_date, inv.due_date, inv.total_amount

UNION ALL

-- Summary row
SELECT
    NULL, NULL, 'TOTAL OUTSTANDING', NULL, NULL, NULL, NULL, NULL, NULL,
    ROUND(SUM(inv.total_amount) - COALESCE(SUM(pay.amount), 0), 2)
FROM sales_orders so
JOIN invoices inv    ON inv.order_id    = so.order_id
LEFT JOIN payments pay ON pay.invoice_id = inv.invoice_id
WHERE so.customer_id = 1;


-- ============================================================
-- PART E — VIEWS, STORED PROCEDURE & TRIGGERS
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- Q7: View 1 — vw_inventory_status
-- ─────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW vw_inventory_status AS
SELECT
    material_id,
    name                                            AS material_name,
    category,
    unit_of_measure,
    current_stock,
    reorder_level,
    CASE
        WHEN current_stock < reorder_level * 0.5  THEN 'Critical'
        WHEN current_stock < reorder_level         THEN 'Low'
        ELSE                                            'Adequate'
    END                                             AS stock_status,
    cost_per_unit,
    ROUND(current_stock * cost_per_unit, 2)         AS total_stock_value
FROM raw_materials
ORDER BY stock_status, material_name;

-- Q7: View 2 — vw_sales_summary
CREATE OR REPLACE VIEW vw_sales_summary AS
SELECT
    so.order_id,
    c.name                                          AS customer_name,
    so.order_date,
    p.name                                          AS product_name,
    soi.quantity,
    soi.unit_price,
    soi.line_total,
    so.payment_status,
    CASE
        WHEN so.payment_status = 'Paid' THEN 0
        ELSE GREATEST(DATEDIFF(CURDATE(), so.delivery_date), 0)
    END                                             AS days_overdue
FROM sales_orders so
JOIN customers c          ON so.customer_id  = c.customer_id
JOIN sales_order_items soi ON soi.order_id   = so.order_id
JOIN products p           ON soi.product_id  = p.product_id;

-- ─────────────────────────────────────────────────────────────
-- Q8: Stored Procedure — sp_create_production_batch
-- ─────────────────────────────────────────────────────────────
DELIMITER $$

CREATE PROCEDURE sp_create_production_batch(
    IN  p_product_id        INT,
    IN  p_planned_qty_kg    DECIMAL(10,2),
    IN  p_supervisor_id     INT,
    IN  p_start_time        DATETIME,
    OUT p_batch_id          INT
)
BEGIN
    DECLARE v_formula_id    INT;
    DECLARE v_mat_id        INT;
    DECLARE v_needed        DECIMAL(10,4);
    DECLARE v_stock         DECIMAL(10,2);
    DECLARE v_mat_name      VARCHAR(120);
    DECLARE done            INT DEFAULT FALSE;
    DECLARE v_scale         DECIMAL(10,6);

    -- Cursor over all ingredients of the current formula
    DECLARE cur_ingredients CURSOR FOR
        SELECT fi.material_id, fi.quantity_per_batch_kg, rm.current_stock, rm.name
        FROM formula_ingredients fi
        JOIN raw_materials rm ON fi.material_id = rm.material_id
        WHERE fi.formula_id = v_formula_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    -- Error handler: rollback and re-raise
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Step 1: Find current active formula
    SELECT formula_id INTO v_formula_id
    FROM formulas
    WHERE product_id = p_product_id AND is_current = TRUE
    LIMIT 1;

    IF v_formula_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No active formula found for this product.';
    END IF;

    -- Scale factor: how many base batches does planned_qty represent?
    SELECT ROUND(p_planned_qty_kg / SUM(quantity_per_batch_kg), 6)
    INTO   v_scale
    FROM   formula_ingredients
    WHERE  formula_id = v_formula_id;

    -- Step 2: Check stock sufficiency for every ingredient
    OPEN cur_ingredients;
    check_loop: LOOP
        FETCH cur_ingredients INTO v_mat_id, v_needed, v_stock, v_mat_name;
        IF done THEN LEAVE check_loop; END IF;

        SET v_needed = v_needed * v_scale;

        IF v_stock < v_needed THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = CONCAT('Insufficient stock for: ', v_mat_name,
                    '. Required: ', v_needed, ', Available: ', v_stock);
        END IF;
    END LOOP;
    CLOSE cur_ingredients;

    -- Step 3: Insert production batch
    INSERT INTO production_batches
        (product_id, formula_id, planned_quantity_kg, start_time, status, supervisor_id)
    VALUES
        (p_product_id, v_formula_id, p_planned_qty_kg, p_start_time, 'In Progress', p_supervisor_id);

    SET p_batch_id = LAST_INSERT_ID();

    -- Step 4: Insert batch_material_usage rows & deduct stock
    INSERT INTO batch_material_usage (batch_id, material_id, planned_qty, actual_qty)
    SELECT p_batch_id,
           fi.material_id,
           ROUND(fi.quantity_per_batch_kg * v_scale, 4),
           ROUND(fi.quantity_per_batch_kg * v_scale, 4)
    FROM formula_ingredients fi
    WHERE fi.formula_id = v_formula_id;

    UPDATE raw_materials rm
    JOIN (
        SELECT material_id, planned_qty
        FROM batch_material_usage
        WHERE batch_id = p_batch_id
    ) bmu ON rm.material_id = bmu.material_id
    SET rm.current_stock = rm.current_stock - bmu.planned_qty;

    COMMIT;
END$$

DELIMITER ;

-- ─────────────────────────────────────────────────────────────
-- Q9: Trigger 1 — trg_update_sales_order_total
-- ─────────────────────────────────────────────────────────────
DELIMITER $$

CREATE TRIGGER trg_soi_after_insert
AFTER INSERT ON sales_order_items
FOR EACH ROW
BEGIN
    UPDATE sales_orders
    SET total_amount = (
        SELECT COALESCE(SUM(line_total), 0)
        FROM sales_order_items
        WHERE order_id = NEW.order_id
    ),
    payment_status = CASE
        WHEN payment_status = 'Unpaid' AND delivery_date < CURDATE()
        THEN 'Overdue'
        ELSE payment_status
    END
    WHERE order_id = NEW.order_id;
END$$

CREATE TRIGGER trg_soi_after_update
AFTER UPDATE ON sales_order_items
FOR EACH ROW
BEGIN
    UPDATE sales_orders
    SET total_amount = (
        SELECT COALESCE(SUM(line_total), 0)
        FROM sales_order_items
        WHERE order_id = NEW.order_id
    ),
    payment_status = CASE
        WHEN payment_status = 'Unpaid' AND delivery_date < CURDATE()
        THEN 'Overdue'
        ELSE payment_status
    END
    WHERE order_id = NEW.order_id;
END$$

DELIMITER ;

-- ─────────────────────────────────────────────────────────────
-- Q9: Trigger 2 — trg_log_stock_movement
-- ─────────────────────────────────────────────────────────────
DELIMITER $$

CREATE TRIGGER trg_log_stock_movement
AFTER UPDATE ON raw_materials
FOR EACH ROW
BEGIN
    IF OLD.current_stock <> NEW.current_stock THEN
        INSERT INTO material_stock_movements
            (material_id, movement_type, quantity, notes)
        VALUES
            (NEW.material_id,
             'Adjustment',
             NEW.current_stock - OLD.current_stock,
             'Direct stock update');
    END IF;
END$$

DELIMITER ;


-- ============================================================
-- PART F — INDEXES & OPTIMIZATION
-- ============================================================

-- Composite index: speeds up customer order history + date-range queries
CREATE INDEX idx_so_customer_date
    ON sales_orders(customer_id, order_date);
-- Justification: queries filtering by customer + date range (Q5.2, Q6.2) benefit
-- from a composite index because it satisfies both predicates in one scan.

-- FK index on purchase_order_items: speeds up JOINs to raw_materials
CREATE INDEX idx_poi_material
    ON purchase_order_items(raw_material_id);
-- Justification: without this, every JOIN from purchase_order_items to
-- raw_materials does a full-table scan on the child table.

-- Index for production monitoring dashboard
CREATE INDEX idx_batch_status_time
    ON production_batches(status, start_time);
-- Justification: dashboards filter status = 'In Progress' or 'Completed' and
-- sort by start_time; this composite index avoids a filesort.

-- Full-text index for product catalog search
CREATE FULLTEXT INDEX idx_ft_product_name_desc
    ON products(name, description);
-- Justification: enables fast MATCH(...) AGAINST(...) full-text searches for
-- product lookup by keyword across name and description fields.

-- Index on batch_material_usage for variance analysis (Q5.5)
CREATE INDEX idx_bmu_batch_material
    ON batch_material_usage(batch_id, material_id);
-- Justification: Q5.5 joins and filters on both batch_id and material_id;
-- the composite index covers both predicates without a separate lookup.


-- ============================================================
-- PART F — EXPLAIN DEMO
-- Paste this in MySQL Workbench to see index usage
-- ============================================================

EXPLAIN SELECT
    so.order_id,
    c.name          AS customer_name,
    so.order_date,
    so.total_amount,
    so.payment_status
FROM sales_orders so
JOIN customers c ON so.customer_id = c.customer_id
WHERE so.customer_id = 1
  AND so.order_date >= '2025-01-01'
ORDER BY so.order_date DESC;
-- Expected: "Using index" on idx_so_customer_date — no full-table scan.


-- ============================================================
-- QUICK VERIFICATION QUERIES
-- ============================================================

SELECT 'inventory_status view' AS test; SELECT * FROM vw_inventory_status LIMIT 5;
SELECT 'sales_summary view'    AS test; SELECT * FROM vw_sales_summary    LIMIT 5;
