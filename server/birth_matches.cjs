// Calendar conventions for HU-38/39. No birth date is included in the result.
function dayOfYearKey(iso) {
  if (typeof iso !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(iso)) return null;
  const date = new Date(iso+'T00:00:00Z');
  if (Number.isNaN(+date) || date.toISOString().slice(0,10) !== iso) return null;
  return Number(iso.slice(5,7))*100 + Number(iso.slice(8,10));
}
function zodiac(iso) {
  const day = dayOfYearKey(iso); if (day === null) return null;
  // Conventional tropical date ranges; not an astronomical birth chart.
  const starts = [[120,'Acuario'],[219,'Piscis'],[321,'Aries'],[420,'Tauro'],[521,'Géminis'],[621,'Cáncer'],[723,'Leo'],[823,'Virgo'],[923,'Libra'],[1023,'Escorpio'],[1122,'Sagitario'],[1222,'Capricornio']];
  return starts.findLast(([start])=>day>=start)?.[1] ?? 'Capricornio';
}
function birthMatches(ownDob, otherDob) {
  const own = dayOfYearKey(ownDob), other = dayOfYearKey(otherDob);
  const ownSign = zodiac(ownDob), otherSign = zodiac(otherDob);
  const sameZodiac = ownSign !== null && ownSign === otherSign;
  return {sameBirthday: own !== null && own === other, sameZodiac, sharedZodiac: sameZodiac ? ownSign : null};
}
module.exports={birthMatches,zodiac};
