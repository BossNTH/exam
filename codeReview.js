/** 
 * @param {number|string} patientId // ID ของผู้ป่วย
 * @param {number} treatmentCost // ค่ารักษาที่ต้องการเบิก
 * @return {Promise<boolean>} // คืนค่า true หากตัดวงเงินสำเร็จ, false หากวงเงินไม่พอ
 */
async function claimInsurance(patientId, treatmentCost) {
  // ดึง Client จาก Connection Pool เพื่อทำ Transaction Scope แยกเฉพาะ
  const client = await db.getClient();

  try {
    // 1. เริ่มต้น Database Transaction
    await client.query('BEGIN');

    // 2. ป้องกัน SQL Injection ด้วย Parameterized Query ($1)
    // 3. ป้องกัน Race Condition ด้วย Row-level Locking (FOR UPDATE)
    // แถวผู้ป่วยรายนี้จะถูก Lock ทันที จนกว่าจะ COMMIT หรือ ROLLBACK
    const res = await client.query(
      `SELECT limit FROM patients WHERE id = $1 FOR UPDATE`,
      [patientId]
    );

    if (res.rows.length === 0) {
      throw new Error(`Patient ID ${patientId} not found`);
    }

    const currentLimit = Number(res.rows[0].limit);

    // 4. ตรวจสอบวงเงินประกัน
    if (currentLimit >= treatmentCost) {
      const newLimit = currentLimit - treatmentCost;

      // 5. อัปเดตวงเงินใหม่ด้วย Parameterized Query ($1, $2)
      await client.query(
        `UPDATE patients SET limit = $1 WHERE id = $2`,
        [newLimit, patientId]
      );

      // 6. ยืนยัน Transaction (และปลด Lock แถวข้อมูล)
      await client.query('COMMIT');
      return true;
    } else {
      // วงเงินไม่พอ ให้ ROLLBACK เพื่อปลด Lock
      await client.query('ROLLBACK');
      return false;
    }

  } catch (error) {
    // หากเกิดข้อผิดพลาดใดๆ ให้ ROLLBACK เสมอเพื่อคืนค่าเดิม
    await client.query('ROLLBACK');
    console.error('Error claiming insurance:', error);
    throw error;

  } finally {
    // คืน Client กลับเข้า Pool เสมอ
    client.release();
  }
}
