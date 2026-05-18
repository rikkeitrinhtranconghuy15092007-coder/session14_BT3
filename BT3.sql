DROP PROCEDURE IF EXISTS DispenseMedicine;

DELIMITER //

CREATE PROCEDURE DispenseMedicine(
    IN  p_patient_id   INT,
    IN  p_medicine_id  INT,
    IN  p_quantity     INT,
    OUT p_message      VARCHAR(100)
)
BEGIN
    DECLARE v_current_stock INT;
    DECLARE v_price DECIMAL(18,2);

    -- Handler bắt mọi lỗi bất ngờ
    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống: Giao dịch bị hủy';
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Lấy thông tin tồn kho và đơn giá
    SELECT stock, price 
    INTO v_current_stock, v_price
    FROM Medicines 
    WHERE medicine_id = p_medicine_id;

    -- Kiểm tra tồn kho
    IF v_current_stock < p_quantity THEN
        ROLLBACK;
        SET p_message = 'Lỗi: Số lượng tồn kho không đủ';
    ELSE
        -- Bước 1: Trừ tồn kho
        UPDATE Medicines 
        SET stock = stock - p_quantity 
        WHERE medicine_id = p_medicine_id;

        -- Bước 2: Cộng vào công nợ bệnh nhân
        UPDATE Patient_Invoices 
        SET total_due = total_due + (p_quantity * v_price)
        WHERE patient_id = p_patient_id;

        COMMIT;
        SET p_message = 'Đã cấp phát thành công';
    END IF;
END //

DELIMITER ;

-- Biến để nhận thông báo
SET @msg = '';

-- Test 1: Cấp phát hợp lệ
CALL DispenseMedicine(1, 101, 2, @msg);
SELECT @msg AS Ket_qua;

-- Test 2: Cấp phát vượt tồn kho (phải báo lỗi và rollback)
CALL DispenseMedicine(1, 101, 100, @msg);   -- Giả sử tồn kho chỉ có 10
SELECT @msg AS Ket_qua;