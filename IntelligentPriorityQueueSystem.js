/**
 * คำนวณความสำคัญและดึงผู้ป่วยที่ต้องได้รับการรักษาด่วนที่สุดออกจากคิว
 * @param {Array} queue - รายชื่อผู้ป่วยในคิว [{ id, type, severityScore, entryTime }]
 * @param {number} currentTime - เวลาปัจจุบัน (หน่วย: นาที)
 * @return {Object|null} ผู้ป่วยที่ด่วนที่สุด (และลบออกจาก queue)
 */
function getUrgentPatient(queue, currentTime) {
  if (!queue || queue.length === 0) return null;

  // ฟังก์ชันคำนวณ Effective Priority สำหรับการเปรียบเทียบ
  const getPatientTier = (patient) => {
    const isWaitTimeExceeded = (patient.type === 'N') && ((currentTime - patient.entryTime) > 60);
    return (patient.type === 'E' || isWaitTimeExceeded) ? 1 : 0;
  };

  let highestPriorityIndex = 0;

  for (let i = 1; i < queue.length; i++) {
    const current = queue[i];
    const highest = queue[highestPriorityIndex];

    const currentTier = getPatientTier(current);
    const highestTier = getPatientTier(highest);

    let isMoreUrgent = false;

    if (currentTier !== highestTier) {
      // 1. เงื่อนไข Tier (Emergency/Upgraded Normal มาก่อน)
      isMoreUrgent = currentTier > highestTier;
    } else if (current.severityScore !== highest.severityScore) {
      // 2. เงื่อนไข Severity Score (คะแนนสูงกว่ามาก่อน)
      isMoreUrgent = current.severityScore > highest.severityScore;
    } else {
      // 3. เงื่อนไข Tie-breaker: เวลาที่เข้าคิว (มาก่อนได้รับการรักษา ก่อน)
      isMoreUrgent = current.entryTime < highest.entryTime;
    }

    if (isMoreUrgent) {
      highestPriorityIndex = i;
    }
  }

  // ดึงผู้ป่วยที่มีความสำคัญสูงสุดออกจาก Array
  const [urgentPatient] = queue.splice(highestPriorityIndex, 1);
  return urgentPatient;
}
