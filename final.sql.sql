
-- PHẦN 1: THIẾT KẾ CSDL & CHÈN DỮ LIỆU
CREATE DATABASE Logistics;
USE Logistics;

CREATE TABLE Shippers (
    ShipperID INT PRIMARY KEY,
    FullName VARCHAR(100) NOT NULL,
    Phone VARCHAR(15) UNIQUE NOT NULL,
    LicenseType VARCHAR(10) NOT NULL,
    Rating DECIMAL(2,1) CHECK (Rating BETWEEN 0 AND 5) DEFAULT 5.0
);

CREATE TABLE Vehicle_Details (
    VehicleID INT PRIMARY KEY,
    ShipperID INT,
    PlateNumber VARCHAR(20) UNIQUE NOT NULL,
    VehicleType VARCHAR(20) CHECK (VehicleType IN ('Tải','Xe máy','Container')),
    MaxPayload DECIMAL(10,2) CHECK (MaxPayload > 0),
    FOREIGN KEY (ShipperID) REFERENCES Shippers(ShipperID)
);

CREATE TABLE Shipments (
    ShipmentID INT PRIMARY KEY,
    ProductName VARCHAR(200) NOT NULL,
    ActualWeight DECIMAL(10,2) CHECK (ActualWeight > 0),
    Value DECIMAL(15,2),
    Status VARCHAR(20) CHECK (Status IN ('In Transit','Delivered','Returned'))
);

CREATE TABLE Delivery_Orders (
    OrderID INT PRIMARY KEY,
    ShipmentID INT,
    ShipperID INT,
    DispatchTime DATETIME DEFAULT CURRENT_TIMESTAMP,
    Fee DECIMAL(15,2),
    OrderStatus VARCHAR(20) CHECK (OrderStatus IN ('Pending','Processing','Finished')),
    FOREIGN KEY (ShipmentID) REFERENCES Shipments(ShipmentID),
    FOREIGN KEY (ShipperID) REFERENCES Shippers(ShipperID)
);

CREATE TABLE Delivery_Log (
    LogID INT PRIMARY KEY,
    OrderID INT,
    CurrentLocation NVARCHAR(200),
    LogTime DATETIME,
    Note VARCHAR(200),
    FOREIGN KEY (OrderID) REFERENCES Delivery_Orders(OrderID)
);
INSERT INTO Shippers VALUES
(1,'Nguyen Van An','0901234567','C',4.8),
(2,'Tran Thi Binh','0912345678','A2',5.0),
(3,'Le Hoang Nam','0983456789','FC',4.2),
(4,'Pham Minh Duc','0354567890','B2',4.9),
(5,'Hoang Quoc Viet','0775678901','C',4.7);

INSERT INTO Vehicle_Details VALUES
(101,1,'29C-123.45','Tải',3500),
(102,2,'59A-888.88','Xe máy',500),
(103,3,'15R-999.99','Container',32000),
(104,4,'30F-111.22','Tải',1500),
(105,5,'43C-444.55','Tải',5000);

INSERT INTO Shipments VALUES
(5001,'Smart TV Samsung 55 inch',25.5,15000000,'In Transit'),
(5002,'Laptop Dell XPS',2.0,35000000,'Delivered'),
(5003,'Máy nén khí công nghiệp',450.0,120000000,'In Transit'),
(5004,'Thùng trái cây nhập khẩu',15.0,2500000,'Returned'),
(5005,'Máy giặt LG Inverter',70.0,9500000,'In Transit');

INSERT INTO Delivery_Orders VALUES
(9001,5001,1,'2024-05-20 08:00:00',2000000,'Processing'),
(9002,5002,2,'2024-05-20 09:30:00',3500000,'Finished'),
(9003,5003,3,'2024-05-20 10:15:00',2500000,'Processing'),
(9004,5004,5,'2024-05-21 07:00:00',1500000,'Finished'),
(9005,5005,4,'2024-05-21 08:45:00',2500000,'Pending');

INSERT INTO Delivery_Log VALUES
(1,9001,'Kho tổng (Hà Nội)','2021-05-15 08:15:00','Rời kho'),
(2,9001,'Trạm thu phí Phủ Lý','2021-05-17 10:00:00','Đang giao'),
(3,9002,'Quận 1, TP.HCM','2024-05-19 10:30:00','Đã đến điểm đích'),
(4,9003,'Cảng Hải Phòng','2024-05-20 11:00:00','Rời kho'),
(5,9004,'Kho hoàn hàng (Đà Nẵng)','2024-05-21 14:00:00','Đã nhập kho trả hàng');

-- a.
UPDATE Delivery_Orders
SET Fee = Fee * 1.1
WHERE OrderStatus = 'Finished' AND ShipmentID IN (SELECT ShipmentID FROM Shipments WHERE ActualWeight > 100);
  
-- b.
DELETE FROM Delivery_Log WHERE LogTime < '2024-05-17';

-- PHẦN 2: TRUY VẤN CƠ BẢN

-- Câu 1:
SELECT PlateNumber, VehicleType, MaxPayload FROM Vehicle_Details
WHERE MaxPayload > 5000 OR (VehicleType='Container' AND MaxPayload < 2000);

-- Câu 2:
SELECT FullName, Phone FROM Shippers
WHERE Rating BETWEEN 4.5 AND 5.0 AND Phone LIKE '090%';

-- Câu 3:
SELECT * FROM Shipments ORDER BY Value DESC LIMIT 2 OFFSET 2;

-- PHẦN 3: TRUY VẤN NÂNG CAO
-- Câu 1:
SELECT s.FullName, sh.ShipmentID, sh.ProductName, o.Fee, o.DispatchTime FROM Delivery_Orders o
JOIN Shippers s ON o.ShipperID=s.ShipperID
JOIN Shipments sh ON o.ShipmentID=sh.ShipmentID;

-- Câu 2:
SELECT s.FullName, SUM(o.Fee) AS TotalFee FROM Delivery_Orders o
JOIN Shippers s ON o.ShipperID=s.ShipperID
GROUP BY s.FullName
HAVING SUM(o.Fee) > 3000000;

-- Câu 3:
SELECT FullName, Rating FROM Shippers
WHERE Rating = (SELECT MAX(Rating) FROM Shippers);

-- PHẦN 4: INDEX & VIEW
CREATE INDEX idx_shipment_status_value ON Shipments(Status, Value);
CREATE VIEW vw_driver_performance AS
SELECT s.FullName,
       COUNT(o.OrderID) AS TotalOrders,
       SUM(o.Fee) AS TotalRevenue
FROM Shippers s
JOIN Delivery_Orders o ON s.ShipperID=o.ShipperID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY s.FullName;

-- PHẦN 5: TRIGGER
DELIMITER //
CREATE TRIGGER trg_after_delivery_finish
AFTER UPDATE ON Delivery_Orders
FOR EACH ROW
BEGIN
    IF NEW.OrderStatus='Finished' THEN
        INSERT INTO Delivery_Log(OrderID,CurrentLocation,LogTime,Note)
        VALUES(NEW.OrderID,'Tại điểm đích',NOW(),'Delivery Completed Successfully');
    END IF;
END;
//
DELIMITER ;

DELIMITER //
CREATE TRIGGER trg_update_driver_rating
AFTER INSERT ON Delivery_Orders
FOR EACH ROW
BEGIN
    IF NEW.OrderStatus='Finished' THEN
        UPDATE Shippers
        SET Rating = LEAST(Rating+0.1,5.0)
        WHERE ShipperID=NEW.ShipperID;
    END IF;
END;
//
DELIMITER ;
