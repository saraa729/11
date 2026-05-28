-- 2-р КЕЙС — SQL, VIEW, Stored Procedure, Индекс

DROP VIEW IF EXISTS vw_BookAvailability;
DROP VIEW IF EXISTS vw_CategoryStats;
DROP VIEW IF EXISTS vw_OverdueLoans;
DROP PROCEDURE IF EXISTS BorrowBook;
DROP PROCEDURE IF EXISTS GetMemberFine;

-- ============================================
-- SQL АСУУЛГА (20 оноо) — 4 асуулга
-- ============================================

-- 1) Хугацаа хэтэрсэн зээлдэлт
-- Гомдол 1
SELECT
    z.id,
    g.нэр,
    n.гарчиг,
    z.авсан_огноо,
    z.буцаах_огноо
FROM Зээлдэлт z
JOIN Гишүүн g ON z.гишүүн_id = g.id
JOIN Ном n ON z.ном_id = n.id
WHERE z.буцаасан_огноо IS NULL
  AND z.буцаах_огноо < CURDATE();

-- 2) Нэг гишүүний зээлдэлтийн түүх
-- Гомдол 2
SELECT
    z.id,
    g.нэр,
    n.гарчиг,
    z.авсан_огноо,
    z.буцаасан_огноо,
    z.торгууль
FROM Зээлдэлт z
JOIN Гишүүн g ON z.гишүүн_id = g.id
JOIN Ном n ON z.ном_id = n.id
WHERE g.нэр = 'Болд Дорж';

-- 3) Ангилал бүрийн зээлдэлтийн тоо
-- Гомдол 4
SELECT
    n.ангилал,
    COUNT(z.id) AS нийт_зээлдэлт
FROM Ном n
LEFT JOIN Зээлдэлт z ON n.id = z.ном_id
GROUP BY n.ангилал;

-- 4) Хамгийн их зээлдсэн 10 ном
-- Гомдол 7
SELECT
    n.гарчиг,
    COUNT(z.id) AS зээлдсэн_тоо
FROM Зээлдэлт z
JOIN Ном n ON z.ном_id = n.id
GROUP BY n.id, n.гарчиг
ORDER BY зээлдсэн_тоо DESC
LIMIT 10;


-- Гомдол 1
CREATE VIEW vw_OverdueLoans AS
SELECT
    z.id,
    g.нэр,
    n.гарчиг,
    z.авсан_огноо,
    z.буцаах_огноо
FROM Зээлдэлт z
JOIN Гишүүн g ON z.гишүүн_id = g.id
JOIN Ном n ON z.ном_id = n.id
WHERE z.буцаасан_огноо IS NULL
  AND z.буцаах_огноо < CURDATE();

-- Гомдол 4
CREATE VIEW vw_CategoryStats AS
SELECT
    n.ангилал,
    COUNT(DISTINCT n.id) AS нийт_ном,
    COUNT(DISTINCT CASE WHEN z.буцаасан_огноо IS NULL THEN n.id END) AS зээлдэж_байгаа
FROM Ном n
LEFT JOIN Зээлдэлт z ON z.ном_id = n.id
GROUP BY n.ангилал;

-- Гомдол 9
CREATE VIEW vw_BookAvailability AS
SELECT
    n.id AS ном_id,
    n.гарчиг,
    n.нийт_хувь,
    n.нийт_хувь - COUNT(CASE WHEN z.буцаасан_огноо IS NULL THEN z.id END) AS одоогийн_үлдэгдэл
FROM Ном n
LEFT JOIN Зээлдэлт z ON z.ном_id = n.id
GROUP BY n.id, n.гарчиг, n.нийт_хувь;

-- Гомдол 3
DELIMITER $$
CREATE PROCEDURE GetMemberFine(IN member_id INT)
BEGIN
    SELECT
        g.нэр,
        COALESCE(SUM(z.торгууль), 0) AS нийт_торгууль
    FROM Гишүүн g
    LEFT JOIN Зээлдэлт z ON z.гишүүн_id = g.id
    WHERE g.id = member_id
    GROUP BY g.id, g.нэр;
END $$
DELIMITER ;

-- Гомдол 8
DELIMITER $$
CREATE PROCEDURE BorrowBook(IN member_id INT, IN book_id INT)
BEGIN
    DECLARE active_loans INT;
    DECLARE available_copies INT;

    SELECT COUNT(*) INTO active_loans
    FROM Зээлдэлт
    WHERE гишүүн_id = member_id
      AND буцаасан_огноо IS NULL;

    IF active_loans >= 3 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Гишүүн 3-аас олон ном зэрэг зээлж болохгүй';
    END IF;

    SELECT
        n.нийт_хувь - COUNT(CASE WHEN z.буцаасан_огноо IS NULL THEN z.id END)
    INTO available_copies
    FROM Ном n
    LEFT JOIN Зээлдэлт z ON z.ном_id = n.id
    WHERE n.id = book_id
    GROUP BY n.id, n.нийт_хувь;

    IF available_copies IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ном олдсонгүй';
    ELSEIF available_copies <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Номын үлдэгдэл хүрэлцэхгүй';
    ELSE
        INSERT INTO Зээлдэлт (гишүүн_id, ном_id, авсан_огноо, буцаах_огноо)
        VALUES (member_id, book_id, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 14 DAY));
    END IF;
END $$
DELIMITER ;

-- Гомдол 2, 6, 10
CREATE INDEX idx_gishuun_name ON Гишүүн(нэр);
CREATE INDEX idx_z_gishuun ON Зээлдэлт(гишүүн_id);
CREATE INDEX idx_nom_angilal ON Ном(ангилал);
CREATE INDEX idx_z_butsaah_ognoo ON Зээлдэлт(буцаах_огноо);
CREATE INDEX idx_z_butsaasan_status ON Зээлдэлт(буцаасан_огноо);


