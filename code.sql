-- Guanyu Luo / MMU ID: 21909426

DROP TABLE IF EXISTS `mm_original_20261105`.`PartUsage`;
DROP TABLE IF EXISTS `mm_original_20261105`.`DeliveryLine`;
DROP TABLE IF EXISTS `mm_original_20261105`.`Delivery`;
DROP TABLE IF EXISTS `mm_original_20261105`.`OrderLine`;
DROP TABLE IF EXISTS `mm_original_20261105`.`PurchaseOrder`;
DROP TABLE IF EXISTS `mm_original_20261105`.`Part`;
DROP TABLE IF EXISTS `mm_original_20261105`.`Maintenance`;
DROP TABLE IF EXISTS `mm_original_20261105`.`Reservation`;
DROP TABLE IF EXISTS `mm_original_20261105`.`Boat`;
DROP TABLE IF EXISTS `mm_original_20261105`.`RentalPriceHistory`;
DROP TABLE IF EXISTS `mm_original_20261105`.`RentalPrice`;
DROP TABLE IF EXISTS `mm_original_20261105`.`Customer`;
DROP TABLE IF EXISTS `mm_original_20261105`.`Dealer`;
DROP TABLE IF EXISTS `mm_original_20261105`.`Manufacture`;

-- Guanyu Luo / MMU ID: 21909426
CREATE DATABASE IF NOT EXISTS mm_original_20261105 CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
USE mm_original_20261105;
SET NAMES utf8mb4;
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

CREATE TABLE Manufacture (
    manufacture_id INTEGER PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    phone VARCHAR(255),
    address TEXT,
    postcode VARCHAR(255),
    email VARCHAR(254) COLLATE utf8mb4_0900_as_ci UNIQUE,
    source VARCHAR(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE Dealer (
    dealer_id INTEGER PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    phone VARCHAR(255),
    address TEXT,
    postcode VARCHAR(255),
    email VARCHAR(254) COLLATE utf8mb4_0900_as_ci UNIQUE,
    source VARCHAR(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE Customer (
    customer_id INTEGER PRIMARY KEY,
    first_name VARCHAR(255) NOT NULL,
    last_name VARCHAR(255) NOT NULL,
    phone VARCHAR(255),
    address TEXT,
    postcode VARCHAR(255),
    email VARCHAR(254) COLLATE utf8mb4_0900_as_ci UNIQUE,
    source VARCHAR(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE RentalPrice (
    size_class VARCHAR(16) PRIMARY KEY,
    full_day_price DECIMAL(12,2) NOT NULL CHECK(full_day_price>=0),
    half_day_price DECIMAL(12,2) NOT NULL CHECK(half_day_price>=0),
    CHECK(size_class IN ('VLrg_SBoat','VLrg_MBoat','VLrg_RBoat','Lrg_SBoat','Lrg_MBoat','Lrg_RBoat','Std_SBoat','Std_MBoat','Std_RBoat','Sml_SBoat','Sml_MBoat','Sml_RBoat'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

-- Current prices remain in RentalPrice; dated historical versions go here.
-- Original historical dates were not supplied; synthetic examples are labelled below.
CREATE TABLE RentalPriceHistory (
    size_class VARCHAR(16) NOT NULL,
    effective_from DATE NOT NULL,
    full_day_price DECIMAL(12,2) NOT NULL CHECK(full_day_price>=0),
    half_day_price DECIMAL(12,2) NOT NULL CHECK(half_day_price>=0),
    PRIMARY KEY(size_class,effective_from),
    FOREIGN KEY(size_class) REFERENCES RentalPrice(size_class)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE Boat (
    boat_id INTEGER PRIMARY KEY,
    size_class VARCHAR(16) NOT NULL,
    model_name VARCHAR(255) NOT NULL,
    manufacture_id INTEGER NOT NULL,
    purchase_date DATE NOT NULL,
    purchase_price DECIMAL(12,2) NOT NULL CHECK(purchase_price>=0),
    last_service_date DATE,
    dealer_id INTEGER,
    sold_date DATE,
    sold_price DECIMAL(12,2) CHECK(sold_price>=0),
    source VARCHAR(255) NOT NULL,
    CHECK((sold_date IS NULL AND dealer_id IS NULL AND sold_price IS NULL) OR (sold_date IS NOT NULL AND dealer_id IS NOT NULL AND sold_price IS NOT NULL)),
    FOREIGN KEY(size_class) REFERENCES RentalPrice(size_class),
    FOREIGN KEY (manufacture_id) REFERENCES Manufacture(manufacture_id),
    FOREIGN KEY (dealer_id) REFERENCES Dealer(dealer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE Reservation (
    reservation_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    size_class VARCHAR(16) NOT NULL,
    rental_date DATE NOT NULL,
    hire_days DECIMAL(12,2) NOT NULL CHECK(hire_days>=0.5 AND hire_days*2=FLOOR(hire_days*2)),
    hire_price DECIMAL(12,2) CHECK(hire_price>=0),
    paid VARCHAR(16) CHECK(paid='Y'),
    amount_paid DECIMAL(12,2) CHECK(amount_paid>=0),
    boat_id INTEGER,
    due_date DATE,
    returned_date DATE,
    return_status VARCHAR(16) NOT NULL DEFAULT 'unknown' CHECK(return_status IN ('unknown','returned','outstanding')),
    source VARCHAR(255) NOT NULL,
    -- Planned occupancy is [rental_start_at, rental_end_at); NULL means unknown.
    rental_start_at DATETIME,
    rental_end_at DATETIME,
    CHECK((rental_start_at IS NULL AND rental_end_at IS NULL)
       OR (rental_start_at IS NOT NULL AND rental_end_at IS NOT NULL
           AND rental_end_at>rental_start_at AND DATE(rental_start_at)=rental_date)),
    CHECK(due_date IS NULL OR due_date>=rental_date),
    -- A positive amount may be partial; paid='Y' means marked fully paid.
    CHECK(paid IS NULL OR amount_paid IS NULL OR amount_paid>0),
    CHECK((return_status='returned' AND returned_date IS NOT NULL AND boat_id IS NOT NULL) OR (return_status IN ('unknown','outstanding') AND returned_date IS NULL)),
    CHECK(return_status!='outstanding' OR boat_id IS NOT NULL),
    CHECK(returned_date IS NULL OR returned_date>=rental_date),
    FOREIGN KEY(size_class) REFERENCES RentalPrice(size_class),
    FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
    FOREIGN KEY (boat_id) REFERENCES Boat(boat_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE Maintenance (
    maintenance_id INTEGER PRIMARY KEY,
    boat_id INTEGER NOT NULL,
    fault_description TEXT,
    fault_date DATE,
    action TEXT,
    maintenance_date DATE,
    priority INTEGER NOT NULL DEFAULT 2 CHECK(priority IN (1,2,3)),
    source VARCHAR(255) NOT NULL,
    -- Actual start date, independent of the date the fault was reported.
    maintenance_start_date DATE,
    CHECK(maintenance_start_date IS NULL OR maintenance_date IS NULL
          OR maintenance_start_date<=maintenance_date),
    CHECK(fault_date IS NULL OR maintenance_date IS NULL OR maintenance_date>=fault_date),
    FOREIGN KEY (boat_id) REFERENCES Boat(boat_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE Part (
    part_id INTEGER PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    manufacture_id INTEGER NOT NULL,
    alt_manufacture_id INTEGER,
    opening_stock INTEGER NOT NULL DEFAULT 0 CHECK(opening_stock>=0),
    source VARCHAR(255) NOT NULL,
    CHECK(alt_manufacture_id IS NULL OR alt_manufacture_id!=manufacture_id),
    FOREIGN KEY (manufacture_id) REFERENCES Manufacture(manufacture_id),
    FOREIGN KEY (alt_manufacture_id) REFERENCES Manufacture(manufacture_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE PurchaseOrder (
    order_id INTEGER PRIMARY KEY,
    manufacture_id INTEGER NOT NULL,
    order_date DATE NOT NULL,
    source VARCHAR(255) NOT NULL,
    FOREIGN KEY (manufacture_id) REFERENCES Manufacture(manufacture_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE OrderLine (
    order_id INTEGER NOT NULL,
    line_no INTEGER NOT NULL CHECK(line_no>0),
    part_id INTEGER NOT NULL,
    quantity DECIMAL(12,2) NOT NULL CHECK(quantity>0 AND quantity=FLOOR(quantity)),
    unit_price DECIMAL(12,2) NOT NULL CHECK(unit_price>=0),
    source VARCHAR(255) NOT NULL,
    PRIMARY KEY(order_id,line_no),
    FOREIGN KEY (order_id) REFERENCES PurchaseOrder(order_id),
    FOREIGN KEY (part_id) REFERENCES Part(part_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE Delivery (
    delivery_id INTEGER PRIMARY KEY,
    order_id INTEGER NOT NULL,
    delivery_date DATE NOT NULL,
    source VARCHAR(255) NOT NULL,
    UNIQUE(delivery_id,order_id),
    FOREIGN KEY (order_id) REFERENCES PurchaseOrder(order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE DeliveryLine (
    delivery_id INTEGER NOT NULL,
    order_id INTEGER NOT NULL,
    line_no INTEGER NOT NULL,
    quantity DECIMAL(12,2) NOT NULL CHECK(quantity>0 AND quantity=FLOOR(quantity)),
    source VARCHAR(255) NOT NULL,
    PRIMARY KEY(delivery_id,line_no),
    FOREIGN KEY(delivery_id,order_id) REFERENCES Delivery(delivery_id,order_id),
    FOREIGN KEY(order_id,line_no) REFERENCES OrderLine(order_id,line_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE PartUsage (
    usage_id INTEGER PRIMARY KEY,
    maintenance_id INTEGER NOT NULL,
    part_id INTEGER NOT NULL,
    quantity DECIMAL(12,2) NOT NULL CHECK(quantity>0 AND quantity=FLOOR(quantity)),
    source VARCHAR(255) NOT NULL,
    FOREIGN KEY (maintenance_id) REFERENCES Maintenance(maintenance_id),
    FOREIGN KEY (part_id) REFERENCES Part(part_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

START TRANSACTION;

INSERT INTO Manufacture VALUES (1, 'SuperBoat', '01772459666', 'Unit 7 Centurion Court, Leyland', 'PR25 3UO', 'admin@superboat.co.uk', 'Appendix C, p16; postcode from A');

INSERT INTO Manufacture VALUES (2, 'Explorer Boats UK', '01704807654', 'Meadow Lane, Burscough', NULL, 'admin@explorerboats.co.uk', 'Appendix C, p16');

INSERT INTO Manufacture VALUES (3, 'The Northwich Boat Company', '01270160160', 'Unit 1 Kings Lock Boatyard Booth Lane, Middlewich', NULL, 'admin@northwichboats.co.uk', 'Appendix C, p16');

INSERT INTO Manufacture VALUES (4, 'Collingwood Boat Builders', '01513742985', '29 Townsend Street', NULL, 'admin@collingwoodboats.co.uk', 'Appendix C, p16');

INSERT INTO Manufacture VALUES (5, 'Elton Moss Boat Builders', '01270760160', 'Unit 4 Kings Lock Boatyard Booth Lane, Middlewich', NULL, 'admin@eltonmossboats.co.uk', 'Appendix C, p16');

INSERT INTO Manufacture VALUES (6, 'Aintree Boat Company Ltd', '01515239000', 'Brookfield Drive, Liverpool', NULL, 'admin@aintreeboats.co.uk', 'Appendix C, p16');

INSERT INTO Manufacture VALUES (7, 'Braidbar Boats Ltd', '01625873471', 'Lord Vernons Wharf Lyme Road Higher, Poynton', NULL, 'admin@braidbarboats.co.uk', 'Appendix C, p16');

INSERT INTO Manufacture VALUES (8, 'Bourne Boat Builders Ltd', '01785714692', 'Teddesley Road, Penkridge', NULL, 'admin@bourneboats.co.uk', 'Appendix C, p16');

INSERT INTO Manufacture VALUES (9, 'Stoke on Trent Boat Building Co Ltd', '01782813831', 'Longport Wharf Station Street, Stoke-on-Trent', NULL, 'admin@stokeboats.co.uk', 'Appendix C, p16');

INSERT INTO Manufacture VALUES (10, 'MGM Boats Narrowboat Builders', '01162640009', '27 Mill Lane, Leicester', NULL, 'admin@mgmboats.co.uk', 'Appendix C, p16');

INSERT INTO Dealer VALUES (1, 'Dalis Vannoort', '07574137463', '77 A828, Appin', NULL, 'dvannoort0@salon.com', 'Appendix C, p16');

INSERT INTO Dealer VALUES (2, 'Joe''s Junk', '07365534221', '15 Back Lane, Buxton', 'BU27 3LP', 'JoesJunk@zdnet.com', 'Appendix C, p16; postcode from A');

INSERT INTO Dealer VALUES (3, 'Hoebart Kubera', '07874051869', '4 Finedon House, Marine Parade, Littlestone', NULL, 'hkubera2@who.int', 'Appendix C, p16');

INSERT INTO Dealer VALUES (4, 'Eva Iacomettii', '07880072148', '9 Hartlands, Onslow Road, Newent', NULL, 'eiacomettii3@admin.ch', 'Appendix C, p16');

INSERT INTO Dealer VALUES (5, 'Alley Pate', '07822040557', '07610 Arizona Alley', NULL, 'apate4@gnu.org', 'Appendix C, p16');

INSERT INTO Dealer VALUES (6, 'Korrie Legge', '07380018233', '1076 Evesham Road, Astwood Bank', NULL, 'klegge5@reference.com', 'Appendix C, p16');

INSERT INTO Dealer VALUES (7, 'Minne Hinkens', '07978390430', '53 Balby Road, Balby', NULL, 'mhinkens6@smh.com.au', 'Appendix C, p16');

INSERT INTO Dealer VALUES (8, 'Inigo MacAllaster', '07893419552', '1910 Farwell Plaza', NULL, 'imacallaster7@blogspot.com', 'Appendix C, p16');

INSERT INTO Dealer VALUES (9, 'Linell Skeeles', '07532931207', '57 Great Russell Street, London', NULL, 'lskeeles8@goo.gl', 'Appendix C, p16');

INSERT INTO Dealer VALUES (10, 'Sioux Drogan', '07417098738', '75 Thomas Parsons Square, Ely', NULL, 'sdrogan9@dropbox.com', 'Appendix C, p16');


INSERT INTO Customer VALUES (1, 'Dion', 'Brodnecke', '07174826351', '9 Oak Street, Liverpool', NULL, 'dbroes1d@who.int', 'Appendix C, p17');

INSERT INTO Customer VALUES (2, 'Scarlett', 'Galley', '03260476982', '886 Northport Parkway, Liverpool', NULL, 'scargr1c@imgur.com', 'Appendix C, p17');

INSERT INTO Customer VALUES (3, 'Sissy', 'Gadson', '04924556740', '95 Putney Road, Liverpool', NULL, 'sgadson1b@ucoz.com', 'Appendix C, p17');

INSERT INTO Customer VALUES (4, 'Tabby', 'Minichi', '07795213673', '6 Amoth Court, Warrington', NULL, 'minitabc@imgur.com', 'Appendix C, p17');

INSERT INTO Customer VALUES (5, 'Nellie', 'Greenmon', '03816078215', '40 Graceland Crossing, Liverpool', NULL, 'nelliegreen12@patch.com', 'Appendix C, p17');

INSERT INTO Customer VALUES (6, 'Hanny', 'Marsters', '07075576685', '2 Almo Trail, Liverpool', NULL, 'hmarsters@netlog.com', 'Appendix C, p17');

INSERT INTO Customer VALUES (7, 'Oswell', 'Aspinell', '09931348133', '64 Jackson Road, Liverpool', NULL, 'OsAspinell@digg.com', 'Appendix C, p17');

INSERT INTO Customer VALUES (8, 'Florance', 'Baston', '07315082134', '40 Magdeline Lane, Warrington', NULL, 'FloBar@dirtg.com', 'Appendix C, p17');

INSERT INTO Customer VALUES (9, 'Candice', 'Tumilson', '016398246574', '1 Farragut Parkway, Liverpool', NULL, 'canditum15@bloomberg.com', 'Appendix C, p17');

INSERT INTO Customer VALUES (10, 'Clair', 'Bavin', '06245985897', '87 Toban Drive, Liverpool', NULL, 'clairBav@sprog.it', 'Appendix C, p17');

INSERT INTO Customer VALUES (201, 'John', 'Terry', '020177222', '54 Posh Row, Chelsea', 'SE10 1NH', NULL, 'Appendix B');

INSERT INTO Customer VALUES (202, 'Justin', 'Bieber', '016775641', '21 Grimshaw Lane, LA', 'LABC564', NULL, 'Appendix B');

INSERT INTO Customer VALUES (203, 'David', 'Hockney', '015432641', '21 Boss Street, Newcastle', 'N1 1XY', NULL, 'Appendix B');

INSERT INTO Customer VALUES (204, 'David', 'Blaine', '015432641', '21 Boss Street, Newcastle', 'N1 1XY', NULL, 'Appendix B');

INSERT INTO RentalPrice VALUES ('VLrg_SBoat', 240, 170);

INSERT INTO RentalPrice VALUES ('VLrg_MBoat', 280, 175);

INSERT INTO RentalPrice VALUES ('VLrg_RBoat', 160, 100);

INSERT INTO RentalPrice VALUES ('Lrg_SBoat', 180, 120);

INSERT INTO RentalPrice VALUES ('Lrg_MBoat', 240, 150);

INSERT INTO RentalPrice VALUES ('Lrg_RBoat', 140, 90);

INSERT INTO RentalPrice VALUES ('Std_SBoat', 160, 100);

INSERT INTO RentalPrice VALUES ('Std_MBoat', 200, 125);

INSERT INTO RentalPrice VALUES ('Std_RBoat', 120, 80);

INSERT INTO RentalPrice VALUES ('Sml_SBoat', 140, 90);

INSERT INTO RentalPrice VALUES ('Sml_MBoat', 170, 110);

INSERT INTO RentalPrice VALUES ('Sml_RBoat', 110, 70);

INSERT INTO Boat VALUES (1, 'Std_MBoat', 'Explorer', 1, '2010-11-22', 3910, '2020-10-22', 2, '2020-01-02', 1500, 'Appendix C, p18');

INSERT INTO Boat VALUES (2, 'VLrg_SBoat', 'TurboSail', 2, '2009-10-12', 3840, '2019-10-08', 2, '2019-10-10', 1600, 'Appendix C, p18');

INSERT INTO Boat VALUES (3, 'Lrg_SBoat', 'MasterSail', 2, '2015-10-12', 3240, '2020-10-12', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (4, 'Sml_SBoat', 'SmallSailor', 3, '2015-11-12', 2040, '2020-10-14', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (5, 'Sml_SBoat', 'SmallSailor', 3, '2015-11-12', 2040, '2020-10-13', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (6, 'Lrg_MBoat', 'Grande', 5, '2015-01-14', 5440, '2020-10-15', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (7, 'Lrg_MBoat', 'Grande', 5, '2015-01-14', 5440, '2020-09-13', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (8, 'Std_MBoat', 'Turbo Mid', 2, '2015-01-14', 5440, '2020-09-13', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (9, 'Lrg_RBoat', 'RowStream', 3, '2015-01-12', 440, '2020-08-10', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (10, 'Std_RBoat', 'RowerX', 4, '2015-01-12', 320, '2020-09-22', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (11, 'Lrg_SBoat', 'Explorer', 1, '2016-01-10', 3320, '2020-03-03', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (12, 'Std_SBoat', 'Navigator', 1, '2016-01-10', 3320, '2020-04-03', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (13, 'Std_MBoat', 'Turbo Mid', 2, '2018-02-14', 4440, '2020-09-14', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (14, 'Std_MBoat', 'Turbo Mid', 2, '2018-02-14', 4440, '2020-09-13', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (15, 'Lrg_MBoat', 'MasterBlaster', 7, '2018-01-14', 5440, '2019-10-14', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (16, 'Sml_RBoat', 'HappyRower', 8, '2018-01-10', 340, '2020-10-02', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (17, 'Sml_RBoat', 'HappyRower', 8, '2018-01-10', 340, '2020-10-02', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (18, 'VLrg_RBoat', 'Streamer', 3, '2017-01-09', 640, '2020-10-07', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (19, 'VLrg_RBoat', 'Great Row', 4, '2019-01-19', 650, '2020-09-12', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (20, 'VLrg_MBoat', 'SuperBlaster', 7, '2018-01-14', 7440, '2020-08-07', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (21, 'Std_RBoat', 'Lizard', 6, '2017-01-09', 340, '2020-10-04', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (22, 'Lrg_MBoat', 'Grande', 5, '2018-02-14', 5440, '2020-09-13', NULL, NULL, NULL, 'Appendix C, p18');

INSERT INTO Boat VALUES (23, 'Lrg_SBoat', 'MasterSail', 2, '2015-10-12', 3240, '2020-01-27', NULL, NULL, NULL, 'Appendix C, p18');


INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5344, 1, 'Lrg_RBoat', '2020-10-20', 1, 280, 'Y', NULL, 9, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5345, 2, 'Sml_RBoat', '2020-10-20', 1, 220, 'Y', NULL, 16, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5347, 9, 'Lrg_MBoat', '2020-10-20', 1, 240, 'Y', NULL, 7, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5346, 4, 'Lrg_MBoat', '2020-10-20', 1, 240, 'Y', NULL, 6, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5349, 7, 'Lrg_RBoat', '2020-10-20', 1, 140, 'Y', NULL, 9, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5348, 6, 'Lrg_MBoat', '2020-10-20', 1, 240, 'Y', NULL, 15, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5350, 2, 'Lrg_SBoat', '2020-10-20', 1, 180, 'Y', NULL, 9, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5352, 5, 'Sml_RBoat', '2020-10-20', 1, 110, 'Y', NULL, 16, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5353, 5, 'Sml_RBoat', '2020-10-20', 1, 110, 'Y', NULL, 17, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5354, 9, 'Std_MBoat', '2020-10-20', 2, 400, 'Y', NULL, 14, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5351, 2, 'Lrg_SBoat', '2020-10-20', 1, 180, NULL, NULL, 11, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5364, 8, 'Sml_SBoat', '2020-10-20', 1, 110, 'Y', NULL, 4, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5355, 9, 'Std_MBoat', '2020-10-20', 2, 400, 'Y', NULL, 13, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5356, 1, 'Std_MBoat', '2020-10-20', 1, 200, 'Y', NULL, 8, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5357, 6, 'Std_MBoat', '2020-10-20', 1, 200, 'Y', NULL, 1, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5358, 7, 'Std_RBoat', '2020-10-20', 1, 120, 'Y', NULL, 10, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5366, 10, 'Std_RBoat', '2020-10-20', 0.5, 80, 'Y', NULL, 21, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5360, 4, 'VLrg_MBoat', '2020-10-20', 1, 280, 'Y', NULL, 20, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5361, 8, 'VLrg_SBoat', '2020-10-20', 1, 240, 'Y', NULL, 2, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5359, 10, 'Std_SBoat', '2020-10-20', 1, 160, NULL, NULL, NULL, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5362, 3, 'VLrg_RBoat', '2020-10-20', 1, 100, NULL, NULL, NULL, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5365, 3, 'Std_RBoat', '2020-10-20', 1, 120, NULL, NULL, NULL, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5363, 3, 'VLrg_RBoat', '2020-10-20', 1, 100, NULL, NULL, NULL, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5342, 1, 'Lrg_SBoat', '2020-04-27', 1, 180, 'Y', NULL, 16, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5341, 4, 'Lrg_MBoat', '2019-10-20', 1, 240, NULL, NULL, 6, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (5343, 2, 'Lrg_MBoat', '2019-12-09', 1, 240, 'Y', NULL, 6, NULL, NULL, 'unknown', 'Appendix C, pp19-25');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (4734, 201, 'Std_MBoat', '2019-05-02', 0.5, NULL, NULL, 180, 1, '2019-05-02', '2019-05-02', 'returned', 'Appendix B');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (4745, 202, 'Std_MBoat', '2019-05-03', 0.5, NULL, NULL, 170, 1, '2019-05-03', '2019-05-03', 'returned', 'Appendix B');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (4812, 203, 'Std_MBoat', '2019-05-04', 2, NULL, NULL, 240, 1, '2019-05-05', '2019-05-06', 'returned', 'Appendix B');

INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source) VALUES (4875, 204, 'Std_MBoat', '2019-05-06', 1, NULL, NULL, 240, 1, '2019-05-06', '2019-05-06', 'returned', 'Appendix B');


INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,priority,source) VALUES (1, 1, 'Chipped propeller', '2015-02-15', 'Replace Propeller', '2015-02-27', 2, 'Appendix A');

INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,priority,source) VALUES (2, 1, 'Bilge pumps gone', '2015-07-10', 'New bilge pumps', '2015-08-27', 2, 'Appendix A');

INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,priority,source) VALUES (3, 1, NULL, NULL, 'New head pumps', '2015-08-15', 2, 'Appendix A');

INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,priority,source) VALUES (4, 1, NULL, NULL, 'Normal Service', '2016-03-20', 2, 'Appendix A');

INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,priority,source) VALUES (5, 1, 'Cutless bearing worn through', '2016-12-02', 'Fit new bearing', '2017-01-27', 2, 'Appendix A');


COMMIT;

DELIMITER $$
CREATE TRIGGER customer_email_insert BEFORE INSERT ON Customer FOR EACH ROW
BEGIN
 IF NEW.email IS NULL OR TRIM(NEW.email)='' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='C2: new customers require email'; END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER customer_email_update BEFORE UPDATE ON Customer FOR EACH ROW
BEGIN
 IF (NEW.email IS NULL AND OLD.email IS NOT NULL) OR (NEW.email IS NOT NULL AND TRIM(NEW.email)='') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='C2: new customers require email'; END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER delivery_limit_insert BEFORE INSERT ON DeliveryLine
FOR EACH ROW
BEGIN
    IF NEW.quantity+COALESCE((SELECT SUM(quantity) FROM DeliveryLine WHERE order_id=NEW.order_id AND line_no=NEW.line_no),0) > (SELECT quantity FROM OrderLine WHERE order_id=NEW.order_id AND line_no=NEW.line_no) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'delivery exceeds ordered quantity';
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER delivery_limit_update BEFORE UPDATE ON DeliveryLine
FOR EACH ROW
BEGIN
    IF NEW.quantity+COALESCE((SELECT SUM(quantity) FROM DeliveryLine WHERE order_id=NEW.order_id AND line_no=NEW.line_no AND NOT (delivery_id=OLD.delivery_id AND line_no=OLD.line_no)),0) > (SELECT quantity FROM OrderLine WHERE order_id=NEW.order_id AND line_no=NEW.line_no) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'delivery exceeds ordered quantity';
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER order_quantity_update BEFORE UPDATE ON OrderLine
FOR EACH ROW
BEGIN
    IF NEW.quantity < COALESCE((SELECT SUM(quantity) FROM DeliveryLine WHERE order_id=OLD.order_id AND line_no=OLD.line_no),0) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'order quantity below delivered';
    END IF;
END$$
DELIMITER ;

START TRANSACTION;
INSERT INTO Manufacture VALUES (901, 'Demo Manufacturer 1', NULL, 'Fictional workshop 1', NULL, 'manufacturer1@example.com', 'Synthetic coursework');
INSERT INTO Dealer VALUES (901, 'Demo Dealer 1', NULL, 'Fictional dealer address 1', NULL, 'dealer1@example.com', 'Synthetic coursework');
INSERT INTO Customer VALUES (901, 'Demo1', 'Customer', NULL, 'Fictional customer address 1', NULL, 'customer1@example.com', 'Synthetic coursework');
INSERT INTO RentalPriceHistory VALUES ('Std_MBoat', '2015-01-01', 155, 95); -- Synthetic historical price
INSERT INTO Boat VALUES (901, 'Std_MBoat', 'Demo Model 1', 901, '2020-01-01', 4000, '2020-09-01', NULL, NULL, NULL, 'Synthetic coursework');
INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source,rental_start_at,rental_end_at) VALUES (901,901,'Std_MBoat','2020-11-01',1,200,'Y',200,901,'2020-11-01','2020-11-01','returned','Synthetic coursework','2020-11-01 09:00:00','2020-11-01 17:00:00');
INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,source,maintenance_start_date) VALUES (901,901,'Worn filter','2020-09-01','Replace filter','2020-09-02','Synthetic coursework','2020-09-02');
INSERT INTO Part VALUES (901,'Demo Filter 1',901,NULL,0,'Synthetic coursework');
INSERT INTO PurchaseOrder VALUES (901,901,'2020-08-20','Synthetic coursework');
INSERT INTO OrderLine VALUES (901,1,901,10,15,'Synthetic coursework');
INSERT INTO Delivery VALUES (901,901,'2020-08-25','Synthetic coursework');
INSERT INTO DeliveryLine VALUES (901,901,1,10,'Synthetic coursework');
INSERT INTO PartUsage VALUES (901,901,901,1,'Synthetic coursework');
INSERT INTO Manufacture VALUES (902, 'Demo Manufacturer 2', NULL, 'Fictional workshop 2', NULL, 'manufacturer2@example.com', 'Synthetic coursework');
INSERT INTO Dealer VALUES (902, 'Demo Dealer 2', NULL, 'Fictional dealer address 2', NULL, 'dealer2@example.com', 'Synthetic coursework');
INSERT INTO Customer VALUES (902, 'Demo2', 'Customer', NULL, 'Fictional customer address 2', NULL, 'customer2@example.com', 'Synthetic coursework');
INSERT INTO RentalPriceHistory VALUES ('Std_MBoat', '2016-01-01', 160, 100); -- Synthetic historical price
INSERT INTO Boat VALUES (902, 'Std_MBoat', 'Demo Model 2', 902, '2020-01-01', 4000, '2020-09-01', NULL, NULL, NULL, 'Synthetic coursework');
INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source,rental_start_at,rental_end_at) VALUES (902,902,'Std_MBoat','2020-11-01',1,200,'Y',200,902,'2020-11-01','2020-11-01','returned','Synthetic coursework','2020-11-01 09:00:00','2020-11-01 17:00:00');
INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,source,maintenance_start_date) VALUES (902,902,'Worn filter','2020-09-01','Replace filter','2020-09-02','Synthetic coursework','2020-09-02');
INSERT INTO Part VALUES (902,'Demo Filter 2',902,NULL,0,'Synthetic coursework');
INSERT INTO PurchaseOrder VALUES (902,902,'2020-08-20','Synthetic coursework');
INSERT INTO OrderLine VALUES (902,1,902,10,15,'Synthetic coursework');
INSERT INTO Delivery VALUES (902,902,'2020-08-25','Synthetic coursework');
INSERT INTO DeliveryLine VALUES (902,902,1,10,'Synthetic coursework');
INSERT INTO PartUsage VALUES (902,902,902,1,'Synthetic coursework');
INSERT INTO Manufacture VALUES (903, 'Demo Manufacturer 3', NULL, 'Fictional workshop 3', NULL, 'manufacturer3@example.com', 'Synthetic coursework');
INSERT INTO Dealer VALUES (903, 'Demo Dealer 3', NULL, 'Fictional dealer address 3', NULL, 'dealer3@example.com', 'Synthetic coursework');
INSERT INTO Customer VALUES (903, 'Demo3', 'Customer', NULL, 'Fictional customer address 3', NULL, 'customer3@example.com', 'Synthetic coursework');
INSERT INTO RentalPriceHistory VALUES ('Std_MBoat', '2017-01-01', 165, 105); -- Synthetic historical price
INSERT INTO Boat VALUES (903, 'Std_MBoat', 'Demo Model 3', 903, '2020-01-01', 4000, '2020-09-01', NULL, NULL, NULL, 'Synthetic coursework');
INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source,rental_start_at,rental_end_at) VALUES (903,903,'Std_MBoat','2020-11-01',1,200,'Y',200,903,'2020-11-01','2020-11-01','returned','Synthetic coursework','2020-11-01 09:00:00','2020-11-01 17:00:00');
INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,source,maintenance_start_date) VALUES (903,903,'Worn filter','2020-09-01','Replace filter','2020-09-02','Synthetic coursework','2020-09-02');
INSERT INTO Part VALUES (903,'Demo Filter 3',903,NULL,0,'Synthetic coursework');
INSERT INTO PurchaseOrder VALUES (903,903,'2020-08-20','Synthetic coursework');
INSERT INTO OrderLine VALUES (903,1,903,10,15,'Synthetic coursework');
INSERT INTO Delivery VALUES (903,903,'2020-08-25','Synthetic coursework');
INSERT INTO DeliveryLine VALUES (903,903,1,10,'Synthetic coursework');
INSERT INTO PartUsage VALUES (903,903,903,1,'Synthetic coursework');
INSERT INTO Manufacture VALUES (904, 'Demo Manufacturer 4', NULL, 'Fictional workshop 4', NULL, 'manufacturer4@example.com', 'Synthetic coursework');
INSERT INTO Dealer VALUES (904, 'Demo Dealer 4', NULL, 'Fictional dealer address 4', NULL, 'dealer4@example.com', 'Synthetic coursework');
INSERT INTO Customer VALUES (904, 'Demo4', 'Customer', NULL, 'Fictional customer address 4', NULL, 'customer4@example.com', 'Synthetic coursework');
INSERT INTO RentalPriceHistory VALUES ('Std_MBoat', '2018-01-01', 170, 110); -- Synthetic historical price
INSERT INTO Boat VALUES (904, 'Std_MBoat', 'Demo Model 4', 904, '2020-01-01', 4000, '2020-09-01', NULL, NULL, NULL, 'Synthetic coursework');
INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source,rental_start_at,rental_end_at) VALUES (904,904,'Std_MBoat','2020-11-01',1,200,'Y',200,904,'2020-11-01','2020-11-01','returned','Synthetic coursework','2020-11-01 09:00:00','2020-11-01 17:00:00');
INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,source,maintenance_start_date) VALUES (904,904,'Worn filter','2020-09-01','Replace filter','2020-09-02','Synthetic coursework','2020-09-02');
INSERT INTO Part VALUES (904,'Demo Filter 4',904,NULL,0,'Synthetic coursework');
INSERT INTO PurchaseOrder VALUES (904,904,'2020-08-20','Synthetic coursework');
INSERT INTO OrderLine VALUES (904,1,904,10,15,'Synthetic coursework');
INSERT INTO Delivery VALUES (904,904,'2020-08-25','Synthetic coursework');
INSERT INTO DeliveryLine VALUES (904,904,1,10,'Synthetic coursework');
INSERT INTO PartUsage VALUES (904,904,904,1,'Synthetic coursework');
INSERT INTO Manufacture VALUES (905, 'Demo Manufacturer 5', NULL, 'Fictional workshop 5', NULL, 'manufacturer5@example.com', 'Synthetic coursework');
INSERT INTO Dealer VALUES (905, 'Demo Dealer 5', NULL, 'Fictional dealer address 5', NULL, 'dealer5@example.com', 'Synthetic coursework');
INSERT INTO Customer VALUES (905, 'Demo5', 'Customer', NULL, 'Fictional customer address 5', NULL, 'customer5@example.com', 'Synthetic coursework');
INSERT INTO RentalPriceHistory VALUES ('Std_MBoat', '2019-01-01', 175, 115); -- Synthetic historical price
INSERT INTO Boat VALUES (905, 'Std_MBoat', 'Demo Model 5', 905, '2020-01-01', 4000, '2020-09-01', NULL, NULL, NULL, 'Synthetic coursework');
INSERT INTO Reservation (reservation_id,customer_id,size_class,rental_date,hire_days,hire_price,paid,amount_paid,boat_id,due_date,returned_date,return_status,source,rental_start_at,rental_end_at) VALUES (905,905,'Std_MBoat','2020-11-01',1,200,'Y',200,905,'2020-11-01','2020-11-01','returned','Synthetic coursework','2020-11-01 09:00:00','2020-11-01 17:00:00');
INSERT INTO Maintenance (maintenance_id,boat_id,fault_description,fault_date,action,maintenance_date,source,maintenance_start_date) VALUES (905,905,'Worn filter','2020-09-01','Replace filter','2020-09-02','Synthetic coursework','2020-09-02');
INSERT INTO Part VALUES (905,'Demo Filter 5',905,NULL,0,'Synthetic coursework');
INSERT INTO PurchaseOrder VALUES (905,905,'2020-08-20','Synthetic coursework');
INSERT INTO OrderLine VALUES (905,1,905,10,15,'Synthetic coursework');
INSERT INTO Delivery VALUES (905,905,'2020-08-25','Synthetic coursework');
INSERT INTO DeliveryLine VALUES (905,905,1,10,'Synthetic coursework');
INSERT INTO PartUsage VALUES (905,905,905,1,'Synthetic coursework');
COMMIT;

SELECT * FROM Manufacture;
SELECT * FROM Dealer;
SELECT * FROM Customer;
SELECT * FROM RentalPrice;
SELECT * FROM RentalPriceHistory;
SELECT * FROM Boat;
SELECT * FROM Reservation;
SELECT * FROM Maintenance;
SELECT * FROM Part;
SELECT * FROM PurchaseOrder;
SELECT * FROM OrderLine;
SELECT * FROM Delivery;
SELECT * FROM DeliveryLine;
SELECT * FROM PartUsage;

/* ==========================================================================
   Q1b) Yanxuan Huang | 21909422
   ========================================================================== */
SELECT boat_id                        AS `Boat ID`,
       fault_date                     AS `Fault Date`,
       maintenance_date               AS `Maintenance Date`,
       fault_description              AS `Fault Description`,
       action                         AS `Maintenance Action`
FROM   Maintenance
WHERE  maintenance_date BETWEEN '2016-04-28' AND '2020-10-20'
ORDER BY maintenance_date DESC, boat_id ASC;

/* ======================================================================
   Q1c) Ruihan Xu | 21909405
   Section 1 - Simple queries with WHERE clauses, ordering and aliases
   ====================================================================== */
SELECT r.reservation_id AS `Reservation No`,
       r.customer_id    AS `Customer No`,
       r.rental_date    AS `Rental Date`,
       r.size_class     AS `Class and Size`
FROM   Reservation r
WHERE  r.rental_date BETWEEN '2020-10-19' AND '2020-10-25'
  AND  r.paid IS NULL
ORDER BY r.customer_id ASC, r.rental_date ASC, r.reservation_id ASC;

-- Q1d) Yuze Zou | 21909442
-- Bookings 19-25 Oct 2020 that were never actually collected
SELECT r.reservation_id,
       r.customer_id,
       r.rental_date AS `Rental Date`,
       r.size_class
FROM   Reservation AS r
WHERE  r.rental_date BETWEEN '2020-10-19' AND '2020-10-25'
  AND  r.boat_id IS NULL
ORDER BY r.customer_id ASC, r.rental_date ASC;

-- Q1f | Tingyao Yan | MMU ID: 21909452
SELECT maintenance_id,
       fault_description,
       fault_date AS `Fault Date`,
       action,
       maintenance_date,
       priority,
       source
FROM   Maintenance
WHERE  boat_id = 1
ORDER BY maintenance_date DESC;

-- Q1g | Guanyu Luo / MMU ID: 21909426
SELECT boat_id,
       last_service_date AS `Last Service Date`,
       size_class,
       manufacture_id
FROM   Boat
WHERE  purchase_date <= '2020-12-01'
  AND (sold_date IS NULL OR sold_date > '2020-12-01')
  AND (last_service_date IS NULL OR last_service_date < '2020-10-01')
ORDER BY last_service_date, boat_id;

-- Q1h | Guanyu Luo / MMU ID: 21909426
SELECT boat_id,
       size_class,
       manufacture_id,
       purchase_price,
       purchase_date AS `Boat Purchase Date`
FROM   Boat
WHERE  purchase_date < '2015-11-12'
  AND (sold_date IS NULL OR sold_date > '2025-11-12')
ORDER BY purchase_date, boat_id;

-- Q2a   Haoming Liao   21909466
SELECT CONCAT(maintenance_id, ' ', action) AS `Maintenance ID and Action`,
       maintenance_date                    AS `Maintenance Date`
FROM   Maintenance
WHERE  maintenance_date >= '2020-01-01'
  AND  maintenance_date <= '2020-12-31'
  AND  action LIKE '%Replace filter%'
ORDER BY maintenance_date;

/* ==========================================================================
   Q2b) Yanxuan Huang | 21909422
   ========================================================================== */
SELECT CONCAT(b.boat_id, ' ', b.model_name) AS `Boat ID and Model`,
       b.boat_id,
       b.model_name,
       b.purchase_price AS `Boat Price When Bought`
FROM   Boat b
WHERE  LOWER(b.model_name) LIKE '%blaster%'
   OR  LOWER(b.model_name) LIKE '%turbo%'
ORDER BY b.boat_id;

/* ======================================================================
   Q2c) Ruihan Xu | 21909405
   Section 2 - Simple queries with WHERE clauses, pattern matching and logical operators
   ====================================================================== */
SELECT CONCAT(r.reservation_id, ' ', r.size_class) AS `Reservation ID and Class/Size`,
       r.rental_date AS `Rental Date`
FROM   Reservation r
WHERE  r.size_class LIKE '%SBoat'
  AND  r.rental_date BETWEEN '2020-10-01' AND '2020-10-31'
ORDER BY r.rental_date, r.reservation_id;

-- ------------------------------------------------------------
-- Q2d) Yuze Zou | 21909442
--      Maintenance jobs in Jan-Mar 2015 that involved a propeller
-- ------------------------------------------------------------
SELECT m.boat_id,
       m.maintenance_id,
       m.action,
       m.maintenance_date,
       CONCAT(m.maintenance_id, ' ', m.action) AS `Maintenance`
FROM   Maintenance AS m
WHERE  m.maintenance_date >= '2015-01-01'
  AND  m.maintenance_date <  '2015-04-01'
  AND (LOWER(m.action) LIKE '%propeller%'
       OR LOWER(m.fault_description) LIKE '%propeller%')
ORDER BY m.maintenance_date ASC;

-- Q2e | Guanyu Luo / MMU ID: 21909426
SELECT customer_id,
       CONCAT(first_name, ' ', last_name) AS `Customer Name`
FROM   Customer
WHERE  LOWER(last_name) LIKE 't%'
   OR  LOWER(last_name) LIKE 'a%'
ORDER BY customer_id;

-- Q2f - Name: Tingyao Yan, MMU ID: 21909452
SELECT COUNT(DISTINCT boat_id) AS `Number of Boats Fixed`
FROM   Maintenance
WHERE  maintenance_date = '2019-07-08'
  AND  action NOT LIKE '%Service%';

-- Q3a   Haoming Liao   21909466
SELECT COUNT(*) AS `Number of Rentals Not Paid For`
FROM   Reservation
WHERE  paid IS NULL
  AND  rental_date < '2020-10-22'
  AND  boat_id IS NOT NULL;

-- Q3a - Name: Tingyao Yan, MMU ID: 21909452
SELECT COUNT(*) AS `Number of Unpaid Rentals`
FROM   Reservation
WHERE  paid IS NULL
  AND  rental_date < '2020-10-22';

/* ==========================================================================
   Q3b) Yanxuan Huang | 21909422
   ========================================================================== */
SELECT ROUND(AVG(hire_price), 2) AS `Average Price Paid for a Rental in 2020`
FROM   Reservation
WHERE  rental_date >= '2020-01-01'
  AND  rental_date <  '2021-01-01';

/* ======================================================================
   Q3c) Ruihan Xu | 21909405
   Section 3 - Queries with arithmetic or a COUNT and sometimes a WHERE clause
   ====================================================================== */
SELECT FLOOR((DAY(r.rental_date) - 1) / 7) + 1 AS `Week of October 2020`,
       COUNT(*) AS `Number of Reservations`
FROM   Reservation r
WHERE  r.rental_date BETWEEN '2020-10-01' AND '2020-10-31'
GROUP BY FLOOR((DAY(r.rental_date) - 1) / 7) + 1
ORDER BY `Week of October 2020`;

-- Q3d) Yuze Zou | 21909442
--      Number of motor-boat reservations made in 2019
SELECT COUNT(*) AS `2019 Motor Boat Reservations`
FROM   Reservation
WHERE  size_class LIKE '%_MBoat'
  AND  rental_date >= '2019-01-01'
  AND  rental_date <  '2020-01-01';

-- Q3e | Guanyu Luo / MMU ID: 21909426
SELECT COUNT(*) AS `Pump Jobs`
FROM   Maintenance
WHERE  LOWER(action) LIKE '%pump%'
  AND  maintenance_date >= '2015-01-01'
  AND  maintenance_date <  '2015-11-01';

-- Q4a   Haoming Liao   21909466
SELECT size_class AS `Class and Size`,
       COUNT(*)   AS `Number of completed Boat Hires`
FROM   Reservation
WHERE  rental_date >= '2020-10-01'
  AND  rental_date <= '2020-10-31'
  AND  boat_id IS NOT NULL
GROUP BY size_class
ORDER BY COUNT(*) DESC;

/* ==========================================================================
   Q4b) Yanxuan Huang | 21909422
   ========================================================================== */
SELECT size_class AS `Class and Size`,
       COUNT(*)   AS `Number of Reservations`
FROM   Reservation
WHERE  rental_date >= '2020-01-01'
  AND  rental_date <  '2021-01-01'
GROUP BY size_class
ORDER BY COUNT(*) DESC, size_class ASC;

/* ======================================================================
   Q4c) Ruihan Xu | 21909405
   Section 4 - Aggregation and grouping
   ====================================================================== */
SELECT r.hire_days AS `Hire Period Length`,
       COUNT(*)    AS `Number of Reservations`
FROM   Reservation r
WHERE  r.rental_date >= '2018-01-01'
GROUP BY r.hire_days
ORDER BY COUNT(*) DESC, r.hire_days ASC;

-- Q4c - Name: Tingyao Yan, MMU ID: 21909452
SELECT hire_days AS `Hire Period Length`,
       COUNT(*)  AS `Frequency`
FROM   Reservation
WHERE  rental_date >= '2018-01-01'
GROUP BY hire_days
ORDER BY COUNT(*) DESC;

-- ------------------------------------------------------------
-- Q4d) Yuze Zou | 21909442
--      Most common hire price among completed rentals
-- ------------------------------------------------------------
SELECT rp.full_day_price AS `Price`,
       COUNT(*)          AS `Times Hired`
FROM   Reservation AS r
JOIN   RentalPrice AS rp ON rp.size_class = r.size_class
WHERE  r.return_status = 'returned'
GROUP BY rp.full_day_price
ORDER BY `Times Hired` DESC, `Price` ASC;

-- Q4e | Guanyu Luo / MMU ID: 21909426
WITH counts AS (
    SELECT size_class, COUNT(*) AS Stock
    FROM   Boat
    WHERE  sold_date IS NULL
    GROUP BY size_class
)
SELECT *
FROM   counts
WHERE  Stock = (SELECT MAX(Stock) FROM counts)
ORDER BY size_class;

-- Q5a   Haoming Liao   21909466
SELECT r.reservation_id AS `Reservation ID`,
       r.rental_date    AS `Rental Date`,
       r.size_class     AS `Boat Class and Size`,
       r.hire_price     AS `Rental Price`,
       c.customer_id    AS `Customer Number`,
       c.first_name     AS `Customer First Name`,
       c.last_name      AS `Customer Last Name`
FROM   Reservation r
JOIN   Customer c ON r.customer_id = c.customer_id
WHERE  r.boat_id IS NOT NULL
  AND  r.paid IS NULL;

/* ==========================================================================
   Q5b) Yanxuan Huang | 21909422
   ========================================================================== */
SELECT DISTINCT
       b.boat_id,
       CASE SUBSTRING_INDEX(b.size_class, '_', -1)
            WHEN 'MBoat' THEN 'Motorboat'
            WHEN 'SBoat' THEN 'Sailing Boat'
            WHEN 'RBoat' THEN 'Rowing Boat'
       END AS `Boat Class`,
       CASE SUBSTRING_INDEX(b.size_class, '_', 1)
            WHEN 'VLrg' THEN 'Very Large'
            WHEN 'Lrg'  THEN 'Large'
            WHEN 'Std'  THEN 'Standard'
            WHEN 'Sml'  THEN 'Small'
       END AS `Boat Size`,
       b.model_name AS `Boat Model`,
       b.size_class AS `Class and Size`
FROM   Boat b
LEFT JOIN Reservation r ON r.boat_id = b.boat_id
WHERE  r.boat_id IS NULL
ORDER BY b.boat_id;

/* ======================================================================
   Q5c) Ruihan Xu | 21909405
   Section 5 - Joining tables
   ====================================================================== */
SELECT b.boat_id    AS `Boat ID`,
       b.size_class AS `Class and Size`,
       b.model_name AS `Model`,
       mf.name      AS `Manufacturer`
FROM   Boat b
JOIN   Manufacture mf ON mf.manufacture_id = b.manufacture_id
ORDER BY b.boat_id;

-- ------------------------------------------------------------
-- Q5d) Yuze Zou | 21909442
--      Boats that have never had a maintenance record
-- ------------------------------------------------------------
SELECT b.boat_id,
       b.size_class,
       b.model_name
FROM   Boat AS b
WHERE  NOT EXISTS (
           SELECT 1
           FROM   Maintenance AS m
           WHERE  m.boat_id = b.boat_id
       )
ORDER BY b.boat_id ASC;

-- Q5e | Guanyu Luo / MMU ID: 21909426
SELECT r.size_class,
       r.hire_days,
       c.customer_id,
       CONCAT(c.first_name, ' ', c.last_name) AS `Customer Name`
FROM   Reservation r
JOIN   Customer c ON c.customer_id = r.customer_id
WHERE  r.rental_date = '2020-10-20'
ORDER BY r.size_class, r.reservation_id;

-- Q5f - Name: Tingyao Yan, MMU ID: 21909452
SELECT r.boat_id,
       c.customer_id,
       CONCAT(c.first_name, ' ', c.last_name) AS `Customer Name`,
       c.email,
       r.rental_date,
       r.size_class
FROM   Reservation r
JOIN   Customer c ON r.customer_id = c.customer_id
WHERE  r.return_status = 'outstanding';

-- Q6a   Haoming Liao   21909466
SELECT r.boat_id    AS `Boat ID`,
       c.customer_id AS `Customer ID`,
       CONCAT(c.first_name, ' ', c.last_name) AS `Customer Name`,
       c.email       AS `Customer Email`,
       r.rental_date AS `Rental Date`,
       b.size_class  AS `Boat Class and Size`,
       b.model_name  AS `Boat Model`
FROM   Reservation r
JOIN   Boat     b ON r.boat_id = b.boat_id
JOIN   Customer c ON r.customer_id = c.customer_id
WHERE  r.boat_id IS NOT NULL
  AND  r.returned_date IS NULL;

-- Q6a - Name: Tingyao Yan, MMU ID: 21909452
SELECT b.boat_id,
       c.customer_id,
       CONCAT(c.first_name, ' ', c.last_name) AS `Customer Name`,
       c.email,
       r.rental_date,
       r.size_class,
       b.model_name
FROM   Reservation r
JOIN   Customer c ON r.customer_id = c.customer_id
JOIN   Boat b ON r.boat_id = b.boat_id
WHERE  r.return_status = 'outstanding';

/* ==========================================================================
   Q6b) Yanxuan Huang | 21909422
   ========================================================================== */
SELECT r.reservation_id,
       c.first_name,
       c.last_name,
       c.email,
       r.rental_date,
       b.model_name,
       CASE SUBSTRING_INDEX(b.size_class, '_', -1)
            WHEN 'MBoat' THEN 'Motorboat'
            WHEN 'SBoat' THEN 'Sailing Boat'
            WHEN 'RBoat' THEN 'Rowing Boat'
       END AS `Boat Class`,
       CASE SUBSTRING_INDEX(b.size_class, '_', 1)
            WHEN 'VLrg' THEN 'Very Large'
            WHEN 'Lrg'  THEN 'Large'
            WHEN 'Std'  THEN 'Standard'
            WHEN 'Sml'  THEN 'Small'
       END AS `Boat Size`,
       r.hire_days AS `Rental Period (days)`
FROM   Reservation r
JOIN   Customer c ON c.customer_id = r.customer_id
JOIN   Boat     b ON b.boat_id     = r.boat_id
WHERE  r.boat_id IS NOT NULL
  AND  r.hire_days > 1
ORDER BY r.reservation_id;

-- ------------------------------------------------------------
-- Q6d) Yuze Zou | 21909442
--      Maintenance jobs since 2015 for sail boats, broken down by size
-- ------------------------------------------------------------
SELECT SUBSTRING_INDEX(b.size_class, '_', 1) AS `Boat Size`,
       COUNT(*) AS `Maintenance Jobs`
FROM   Maintenance AS m
JOIN   Boat AS b ON b.boat_id = m.boat_id
WHERE  m.maintenance_date >= '2015-01-01'
GROUP BY SUBSTRING_INDEX(b.size_class, '_', 1)
ORDER BY `Maintenance Jobs` DESC;

-- Q6e | Guanyu Luo / MMU ID: 21909426
SELECT r.reservation_id,
       c.first_name,
       c.last_name,
       c.phone,
       b.model_name
FROM   Reservation r
JOIN   Customer c ON c.customer_id = r.customer_id
JOIN   Boat b ON b.boat_id = r.boat_id
WHERE  LOWER(b.model_name) LIKE '%blaster%'
  AND  LOWER(c.first_name) LIKE 't%'
ORDER BY r.reservation_id;

/* ======================================================================
   Q6c) Ruihan Xu | 21909405
   Section 6 - Complex queries across several tables
   ====================================================================== */
SELECT b.size_class AS `Class and Size`,
       COUNT(*)     AS `Maintenance Jobs`
FROM   Maintenance m
JOIN   Boat b ON b.boat_id = m.boat_id
WHERE  m.maintenance_date BETWEEN '2015-01-01' AND '2020-12-31'
  AND  LOWER(m.action) NOT LIKE '%service%'
GROUP BY b.size_class
ORDER BY COUNT(*) DESC, b.size_class ASC;

-- Q7a   Haoming Liao   21909466
SELECT ROUND(100.0 * SUM(CASE WHEN paid IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
       AS `Percentage of Reservations Not Paid For`
FROM   Reservation
WHERE  boat_id IS NOT NULL;

/* ==========================================================================
   Q7b) Yanxuan Huang | 21909422
   ========================================================================== */
SELECT ROUND(
           100.0 * (SELECT COUNT(*) FROM Reservation WHERE boat_id IS NULL)
           / NULLIF((SELECT COUNT(*) FROM Reservation), 0),
           2
       ) AS `Percentage of Reservations Never Picked Up (%)`;

/* ======================================================================
   Q7c) Ruihan Xu | 21909405
   Section 7 - Advanced queries that (probably) require a subquery
   ====================================================================== */
SELECT r.reservation_id AS `Reservation No`,
       r.customer_id    AS `Customer No`,
       r.rental_date    AS `Rental Date`
FROM   Reservation r
WHERE  r.rental_date BETWEEN '2020-10-20' AND '2020-10-25'
  AND  r.boat_id IS NOT NULL
  AND  EXISTS (
           SELECT 1
           FROM   Reservation x
           WHERE  x.customer_id = r.customer_id
             AND  x.rental_date < '2020-01-01'
             AND  x.paid IS NULL
             AND  x.boat_id IS NOT NULL
       )
ORDER BY r.customer_id, r.rental_date, r.reservation_id;

-- ------------------------------------------------------------
-- Q7d) Yuze Zou | 21909442
--      Boats with no routine service
-- ------------------------------------------------------------
SELECT b.boat_id AS `Boat ID`,
       SUBSTRING_INDEX(b.size_class, '_', -1) AS `Class`,
       SUBSTRING_INDEX(b.size_class, '_', 1)  AS `Size`,
       b.model_name AS `Model`
FROM   Boat AS b
WHERE  NOT EXISTS (
           SELECT 1
           FROM   Maintenance AS m
           WHERE  m.boat_id = b.boat_id
             AND  LOWER(m.action) LIKE '%service%'
             AND  m.maintenance_date >= '2018-01-01'
       )
ORDER BY b.boat_id;

-- Q7e | Guanyu Luo / MMU ID: 21909426
SELECT r.reservation_id,
       c.customer_id,
       c.first_name,
       c.last_name,
       c.phone,
       r.rental_date
FROM   Reservation r
JOIN   Customer c ON c.customer_id = r.customer_id
WHERE  r.boat_id IS NOT NULL
  AND  r.rental_date BETWEEN '2020-10-20' AND '2020-10-25'
  AND  EXISTS (
           SELECT 1
           FROM   Reservation old
           WHERE  old.customer_id = r.customer_id
             AND  old.boat_id IS NOT NULL
             AND  old.rental_date < '2020-10-20'
             AND (old.return_status = 'outstanding'
                  OR old.returned_date >= '2020-10-20')
       )
ORDER BY r.reservation_id;

-- Q7f - Name: Tingyao Yan, MMU ID: 21909452
SELECT 'Std_MBoat' AS `Size Class`,
       (SELECT COUNT(*) FROM Boat WHERE size_class = 'Std_MBoat' AND sold_date IS NULL) AS `Stock Count`,
       (SELECT COUNT(*) FROM Reservation WHERE size_class = 'Std_MBoat') AS `Reservation Count`,
       (SELECT COUNT(*) FROM Maintenance m JOIN Boat b ON m.boat_id = b.boat_id WHERE b.size_class = 'Std_MBoat') AS `Maintenance Count`;

-- Q7g | Guanyu Luo / MMU ID: 21909426
WITH stock AS (
    SELECT boat_id
    FROM   Boat
    WHERE  size_class = 'Lrg_SBoat'
      AND  purchase_date <= '2020-10-20'
      AND (sold_date IS NULL OR sold_date > '2020-10-20')
),
blocked AS (
    SELECT DISTINCT s.boat_id
    FROM   stock s
    JOIN   Maintenance m ON m.boat_id = s.boat_id
    WHERE  COALESCE(m.maintenance_start_date, m.fault_date, m.maintenance_date) <= '2020-10-20'
      AND (m.maintenance_date IS NULL OR m.maintenance_date >= '2020-10-20')
),
demand AS (
    SELECT reservation_id
    FROM   Reservation
    WHERE  size_class = 'Lrg_SBoat'
      AND (
             (rental_start_at IS NOT NULL
              AND rental_start_at < '2020-10-21 00:00:00'
              AND rental_end_at > '2020-10-20 00:00:00')
          OR (rental_start_at IS NULL
              AND rental_date <= '2020-10-20'
              AND TO_DAYS(rental_date) + GREATEST(hire_days, 1) > TO_DAYS('2020-10-20'))
          )
)
SELECT GREATEST(
           0,
           CAST((SELECT COUNT(*) FROM stock)   AS SIGNED)
         - CAST((SELECT COUNT(*) FROM demand)  AS SIGNED)
         - CAST((SELECT COUNT(*) FROM blocked) AS SIGNED)
       ) AS `Available Large Sailboats`;