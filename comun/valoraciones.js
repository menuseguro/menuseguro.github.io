/* ==========================================================================
   MenúSeguro · valoraciones (nota sobre 10)
   Lo que comparten la app del cliente y la del restaurante para pintar la nota.
   ========================================================================== */
const RATE_MIN = 3;      // valoraciones necesarias para enseñar la media (igual que en ratings_summary)
const RATE_TAGS = {comida:'Comida rica', trato:'Buen trato', alergenos:'Alérgenos bien explicados', rapido:'Servicio rápido', precio:'Buen precio', sitio:'Sitio agradable'};
const RATE_BANDS = ['9-10','7-8','5-6','3-4','1-2'];
const fmtScore = s => Number(s).toLocaleString('es-ES',{maximumFractionDigits:1});
const rateWord = s => s>=9?'Excelente':s>=8?'Muy bueno':s>=7?'Bueno':s>=5?'Correcto':s>=3?'Mejorable':'Malo';
const nRatings = n => `${n} ${n===1?'valoración':'valoraciones'}`;
const nDishes = n => `${n} ${n===1?'plato subido':'platos subidos'}`;

/* El aro: un plato con diez porciones, tantas llenas como la nota (8,4 = ocho y casi media) */
function ringHtml(score, cls=''){
  const R=44, C=2*Math.PI*R, gap=3.2, seg=C/10-gap;
  const arc = (i,f,c) => `<circle class="${c}" cx="50" cy="50" r="${R}" fill="none" pathLength="${C}" stroke-dasharray="${(seg*f).toFixed(2)} ${C.toFixed(2)}" transform="rotate(${-90+i*36+(gap/2)/C*360} 50 50)" style="--k:${i}"/>`;
  let s='';
  for(let i=0;i<10;i++){ s+=arc(i,1,'off'); const f=Math.max(0,Math.min(1,(score||0)-i)); if(f>0.04) s+=arc(i,f,'on') }
  return `<span class="ring ${cls}"><svg viewBox="0 0 100 100" aria-hidden="true">${s}</svg><b>${score?fmtScore(score):'–'}</b></span>`;
}
const topTags = (r,max=3) => (r.tags||[]).filter(t=>RATE_TAGS[t.k]).slice(0,max);
