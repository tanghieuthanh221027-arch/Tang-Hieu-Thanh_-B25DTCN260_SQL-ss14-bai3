USE RikkeiClinicDB;

DELIMITER //

CREATE PROCEDURE dispense_medicine (
    IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_total DECIMAL(18,2);
    DECLARE v_patient_count INT;
    DECLARE v_medicine_count INT;

    START TRANSACTION;
    SELECT COUNT(*)
    INTO v_patient_count
    FROM Patients
    WHERE patient_id = p_patient_id;

    IF v_patient_count = 0 THEN
	ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Bệnh nhân không tồn tại';
    END IF;

    SELECT COUNT(*)
    INTO v_medicine_count
    FROM Medicines
    WHERE medicine_id = p_medicine_id;

    IF v_medicine_count = 0 THEN
	ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Thuốc không tồn tại';
    END IF;

    IF p_quantity <= 0 THEN
	ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Số lượng phải lớn hơn 0';
    END IF;

    SELECT stock, price
    INTO v_stock, v_price
    FROM Medicines
    WHERE medicine_id = p_medicine_id;

    IF v_stock < p_quantity THEN
	ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Số lượng tồn kho không đủ';
    ELSE
        UPDATE Medicines
        SET stock = stock - p_quantity
        WHERE medicine_id = p_medicine_id;

        SET v_total = v_price * p_quantity;
        
        UPDATE Patient_Invoices
        SET total_due = total_due + v_total,last_updated = NOW()
        WHERE patient_id = p_patient_id;
        COMMIT;
    END IF;
END //
DELIMITER ;

CALL dispense_medicine(1, 1, 10);

CALL dispense_medicine(1, 2, 10);

-- dữ liệu đầu vào : p_patient_id , p_medicine_id , p_quantity 
-- dùng IN để nhận tham số đầu vào , dùng message_text để trả thông báo 
-- giải pháp là phải đồng bộ 2 thao tác là trừ tồn kho thuốc và cộng công nợ 
-- b1 : lấy dữ liệu đầu vào 
-- b2 : START TRANSACTION 
-- b3 : kiểm tra dữ liệu hợp lệ (kiểm tra tồn tại thuốc và bệnh nhân , số tồn kho >= 0)
-- b4 : lấy tồn kho và giá thuốc rồi kiểm tra tồn kho nếu sai thì rollback còn đúng thì cho cập nhật và tính tổng tiền , trừ tồn kho , cộng công nợ
-- b5 : sau khi code đúng hết , dùng commit để lưu 