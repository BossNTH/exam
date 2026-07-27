SELECT 
    d.id AS doctor_id,
    d.name AS doctor_name,
    d.specialty
FROM 
    doctors d

-- 1. ต้องเข้ากะทำงานที่ครอบคลุมช่วงเวลา 10:00 - 11:00 น. ในวันที่ 19 มีนาคม 2026
JOIN 
    doctor_shifts ds ON d.id = ds.doctor_id
    AND ds.shift_start <= '2026-03-19 10:00:00'
    AND ds.shift_end >= '2026-03-19 11:00:00'

WHERE 
    -- 2. เงื่อนไข: ต้องไม่อยู่ในระหว่าง "พักกะ" ช่วง 10:00 - 11:00 น.
    -- (ถ้าพักกะทับซ้อน ให้ตัดออก)
    NOT (
        ds.break_start IS NOT NULL 
        AND ds.break_end IS NOT NULL
        AND ds.break_start < '2026-03-19 11:00:00'
        AND ds.break_end > '2026-03-19 10:00:00'
    )

    -- 3. เงื่อนไข: ต้องไม่มีนัดหมายที่ status = 'confirmed' ทับซ้อนกับช่วง 10:00 - 11:00 น.
    -- (ครอบคลุมทั้งนัดในช่วงนี้ และนัดก่อนหน้าที่กินเวลาล้นมาหลัง 10:00 น.)
    AND NOT EXISTS (
        SELECT 1 
        FROM appointments a
        WHERE a.doctor_id = d.id
          AND a.status = 'confirmed'
          AND a.start_time < '2026-03-19 11:00:00'
          AND a.end_time > '2026-03-19 10:00:00'
    );
