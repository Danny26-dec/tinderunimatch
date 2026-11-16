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
const signs=['Aries','Tauro','Géminis','Cáncer','Leo','Virgo','Libra','Escorpio','Sagitario','Capricornio','Acuario','Piscis'];
function ageFromDob(iso,now=new Date()) {
 if(dayOfYearKey(iso)===null)return null;
 const p=Object.fromEntries(new Intl.DateTimeFormat('en-CA',{timeZone:'America/La_Paz',year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(now).map(p=>[p.type,p.value]));
 let age=Number(p.year)-Number(iso.slice(0,4));if(Number(p.month+p.day)<Number(iso.slice(5,7)+iso.slice(8,10)))age--;return age>=0?age:null;
}
function publicBirth(ownDob,otherDob,own={},other={}) {
 const match=birthMatches(ownDob,otherDob),showBirthday=other.showBirthday===true&&dayOfYearKey(otherDob)!==null,showZodiac=other.showZodiac===true&&zodiac(otherDob)!==null;
 return {sameBirthday:showBirthday&&own.showBirthday===true&&match.sameBirthday,sameZodiac:showZodiac&&own.showZodiac===true&&match.sameZodiac,sharedZodiac:showZodiac&&own.showZodiac===true&&match.sameZodiac?match.sharedZodiac:null,...(showBirthday?{birthdayDayMonth:otherDob.slice(8,10)+'/'+otherDob.slice(5,7)}:{}),...(showZodiac?{zodiac:zodiac(otherDob)}:{})};
}
module.exports={birthMatches,zodiac,signs,ageFromDob,publicBirth};
