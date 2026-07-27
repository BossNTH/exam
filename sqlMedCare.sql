-- ============================================================
-- MySQL / MariaDB Compatible Version for phpMyAdmin (MedCare)
-- ============================================================

-- 1. ตาราง drug_allergies (ประวัติการแพ้ยา)
CREATE TABLE IF NOT EXISTS drug_allergies (
    allergy_id      BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id      BIGINT NOT NULL,
    drug_id         BIGINT NOT NULL,
    severity        VARCHAR(20) NOT NULL CHECK (severity IN ('LOW', 'MODERATE', 'SEVERE', 'ANAPHYLAXIS')),
    reaction        TEXT,
    status          VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'INACTIVE', 'SUSPECTED')),
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT uq_patient_active_drug_allergy UNIQUE (patient_id, drug_id, status)
);

CREATE INDEX idx_drug_allergies_patient_drug ON drug_allergies(patient_id, drug_id, status);


-- 2. ตาราง prescriptions (ใบสั่งยา)
CREATE TABLE IF NOT EXISTS prescriptions (
    prescription_id     BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id          BIGINT NOT NULL,
    drug_id             BIGINT NOT NULL,
    doctor_id           BIGINT NOT NULL,
    dosage              VARCHAR(100) NOT NULL,
    status              VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'DISPENSED', 'REJECTED')),
    
    is_overridden       BOOLEAN NOT NULL DEFAULT FALSE,
    override_reason     TEXT,
    overridden_by       BIGINT,
    
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT chk_override_integrity CHECK (
        (is_overridden = FALSE) OR 
        (is_overridden = TRUE AND override_reason IS NOT NULL AND TRIM(override_reason) <> '' AND overridden_by IS NOT NULL)
    )
);

CREATE INDEX idx_prescriptions_patient ON prescriptions(patient_id);
CREATE INDEX idx_prescriptions_doctor ON prescriptions(doctor_id);


-- 3. Trigger สำหรับป้องกันการบันทึกใบสั่งยาที่แพ้ (MySQL / MariaDB Syntax)
DELIMITER //

DROP TRIGGER IF EXISTS trg_check_drug_allergy_before_insert //
CREATE TRIGGER trg_check_drug_allergy_before_insert
BEFORE INSERT ON prescriptions
FOR EACH ROW
BEGIN
    DECLARE v_count INT DEFAULT 0;
    
    SELECT COUNT(*) INTO v_count
    FROM drug_allergies
    WHERE patient_id = NEW.patient_id
      AND drug_id = NEW.drug_id
      AND status = 'ACTIVE';

    IF v_count > 0 THEN
        IF NEW.is_overridden = FALSE OR NEW.override_reason IS NULL OR TRIM(NEW.override_reason) = '' THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SAFETY BLOCK: Patient has active drug allergy. Prescription cannot be saved without authorized override.';
        END IF;
    END IF;
END //

DROP TRIGGER IF EXISTS trg_check_drug_allergy_before_update //
CREATE TRIGGER trg_check_drug_allergy_before_update
BEFORE UPDATE ON prescriptions
FOR EACH ROW
BEGIN
    DECLARE v_count INT DEFAULT 0;
    
    SELECT COUNT(*) INTO v_count
    FROM drug_allergies
    WHERE patient_id = NEW.patient_id
      AND drug_id = NEW.drug_id
      AND status = 'ACTIVE';

    IF v_count > 0 THEN
        IF NEW.is_overridden = FALSE OR NEW.override_reason IS NULL OR TRIM(NEW.override_reason) = '' THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SAFETY BLOCK: Patient has active drug allergy. Prescription cannot be saved without authorized override.';
        END IF;
    END IF;
END //

DELIMITER ;
