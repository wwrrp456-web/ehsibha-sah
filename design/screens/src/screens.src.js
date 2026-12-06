/* احسبها صح — النموذج التفاعلي للشاشات الثمان.
   كل شاشة دالة render ترجع HTML حسب (الوضع، الحالة). نفس الدوال ترسم الجوال التفاعلي وجوالات المعرض.
   المحتوى من assets/content/*.json كما هو (يُحقن وقت البناء في A.u1 و A.u2). */
const A = window.__ASSETS__;
const U1 = A.u1, U2 = A.u2;
const LES = U2.lessons[2];            // u2l3 جمع وطرح الكسور (الدرس الحالي)
const UNITS = A.units;                // [{id,title_ar,title_en,count}]

/* ---------- أدوات ---------- */
const esc = s => String(s).replace(/[&<>"]/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const NUM = String.raw`[(|√]?[-−]?\d+(?:[.,]\d+)*(?:\/\d+)?[)|²³%]?`;
const RUN = new RegExp(`${NUM}(?:\\s*[-+×÷=]\\s*(?:؟|${NUM}))*`, 'g');
const frac = s => s.replace(/(\d+)\/(\d+)/g, '<span class="fr"><span>$1</span><span>$2</span></span>');
function m(s){ return esc(s).replace(RUN, r => `<span class="eq">${frac(r)}</span>`); }
const en = s => `<span class="en">(${esc(s)})</span>`;
const EXTRA = {
  close:'<path d="M6 6l12 12M18 6L6 18"/>',
  chev:'<path d="M15 6l-6 6 6 6"/>',
  arrow:'<path d="M19 12H5M11 6l-6 6 6 6"/>',
  send:'<path d="M4 12l16-8-6 16-2.5-6.5L4 12Z"/><path d="M11.5 13.5L20 4"/>',
  refresh:'<path d="M20 11a8 8 0 1 0-2.3 5.7"/><path d="M20 4v7h-7"/>',
  plus:'<path d="M12 5v14M5 12h14"/>', minus:'<path d="M5 12h14"/>',
  ext:'<path d="M14 4h6v6M20 4l-9 9"/><path d="M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"/>',
  paste:'<rect x="5" y="4" width="14" height="17" rx="2.5"/><path d="M9 4V3h6v1M9 11h6M9 15h4"/>',
  upload:'<path d="M12 15V4M7 9l5-5 5 5"/><path d="M4 15v4a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-4"/>',
  download:'<path d="M12 4v11M7 10l5 5 5-5"/><path d="M4 15v4a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-4"/>',
  drive:'<path d="M8.5 4h7l5.5 9.5-3.5 6h-11L3 13.5 8.5 4Z"/><path d="M8.5 4l5.5 9.5H21M3 13.5h11L10.5 19.5"/>',
  unlock:'<rect x="5" y="11" width="14" height="10" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 7.5-2"/>',
  text:'<path d="M4 18L9 6l5 12M5.8 14h6.4M15 18l3-7 3 7M15.8 16h4.4"/>',
  info:'<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  shield:'<path d="M12 3l7 3v5c0 4.5-3 8.5-7 10-4-1.5-7-5.5-7-10V6l7-3Z"/><path d="M9 12l2 2 4-4"/>',
  play:'<path d="M16 5.5v13L6 12l10-6.5Z"/>',
  target:'<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="4.5"/><circle cx="12" cy="12" r="1" fill="currentColor"/>',
  clock:'<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  swipe:'<path d="M5 12h14M15 8l4 4-4 4"/>',
};
function ic(n, cls=''){
  let s = A.icons[n];
  if (!s) s = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${EXTRA[n]||''}</svg>`;
  return s.replace('<svg ', `<svg class="i ${cls}" aria-hidden="true" `).replace(/ width="24" height="24"/, '');
}
const chr = (name, st, size, extra='') => `<span class="chr ${extra}" style="width:${size}px;height:${size}px">${A.chars[`${name}-${st}`]}</span>`;
const lessonById = id => [...U1.lessons, ...U2.lessons].find(l => l.id === id);
function confetti(n, live){
  const sy = ['+','×','÷','=','✓','○'], col = ['var(--am)','var(--ac)','var(--am)','var(--pr)','var(--ac)'];
  let h = ''; let seed = 7;
  const r = () => (seed = (seed * 9301 + 49297) % 233280) / 233280;
  for (let i = 0; i < n; i++){
    const x = (r()*100).toFixed(1), y = (r()*36+1).toFixed(1), sz = 14 + Math.round(r()*14), rot = Math.round(r()*80-40);
    h += `<span style="left:${x}%;top:${y}%;font-size:${sz}px;color:${col[i%col.length]};transform:rotate(${rot}deg);--d:${(1.1+r()*.6).toFixed(2)}s;--w:${(r()*.25).toFixed(2)}s;--y0:${400+Math.round(r()*300)}px">${sy[i%sy.length]}</span>`;
  }
  return `<div class="confetti ${live?'live':''}" aria-hidden="true">${h}</div>`;
}
const sbar = () => `<div class="sbar"><span>9:41</span><span class="si"><i style="width:15px;height:10px;clip-path:polygon(0 100%,100% 0,100% 100%)"></i><i style="width:14px;height:10px;border-radius:3px 3px 2px 2px;clip-path:polygon(50% 100%,0 15%,100% 15%)"></i><i style="width:22px;height:11px;border-radius:3px;opacity:.9"></i></span></div>`;
const NAV = [['home','home','الرئيسية'],['map','map','الدروس'],['assistant','assistant','معيار'],['stats','stats','إحصائياتي'],['settings','settings','الإعدادات']];
const bnav = cur => `<nav class="bnav">${NAV.map(([k,i,t]) => `<button data-go="${k}" class="${k===cur?'on':''}"><span class="pill">${ic(i)}</span>${t}</button>`).join('')}</nav><div class="gest"><i></i></div>`;
const gest = () => `<div class="gest bare"><i></i></div>`;

/* ---------- 1. الرئيسية ---------- */
function home(p){
  const days = [['ن','miss'],['ث','ok'],['ر','ok'],['خ','ok'],['ج','ok'],['س','ok'],['ح','today']];
  return sbar() + `<div class="scr">
  <div class="home-hero pat-sym">
    <div class="home-top"><span class="logo">${A.logo}</span><span class="nm">احسبها صح</span><span class="sp"></span>
      <button class="streak-pill" data-go="stats" aria-label="السلسلة 5 أيام">${ic('streak')}<span class="eq">5</span></button></div>
    <div class="greet">
      <div class="txt"><div class="headline">مساء الخير!</div>
        <div class="bubble">سلسلتك <b>5 أيام</b>. حل درس اليوم عشان ما تنقطع.</div></div>
      ${chr('saffour','welcome',132)}
    </div>
    <div class="week">${days.map(([d,s]) => `<div class="d ${s}"><i>${s==='ok'?ic('correct'):''}</i>${s==='today'?'اليوم':d}</div>`).join('')}</div>
  </div>
  <div class="card continue" style="margin-top:16px">
    <div class="kick">${ic('lesson','sm')} الوحدة 2 · ${esc(U2.title_ar)} · الدرس 3 من 9</div>
    <div class="title" style="margin-top:8px">${esc(LES.title_ar)}</div>
    <span class="en-b">${esc(LES.title_en)}</span>
    <div class="flx" style="margin-top:12px"><div class="bar8 sp"><i style="width:22%"></i></div><span class="cap mut eq">2/9</span></div>
    <button class="b b-pr go" data-act="startLesson">كمّل درسك <span class="arr">${ic('arrow','sm')}</span></button>
  </div>
  <div class="sect-h"><span class="tsm">اقتراحات لك</span></div>
  <div class="tiles" style="padding-top:0">
    <button class="tile" data-go="stats"><span class="ico" style="background:var(--wrc);color:var(--wr)">${ic('target')}</span><b class="tsm">راجع نقطة ضعف</b><span class="cap mut">ترتيب العمليات ${en('Order of Operations')}</span></button>
    <button class="tile" data-go="assistant"><span class="ico">${ic('assistant')}</span><b class="tsm">اسأل معيار</b><span class="cap mut">عن أي شيء في درسك</span></button>
  </div>
  </div>` + bnav('home');
}

/* ---------- 2. خريطة الدروس ---------- */
function map(p){
  const u = p.unit || 2;
  const unit = u === 1 ? U1 : U2;
  const n = unit.lessons.length;
  const doneN = u === 1 ? n : 2;           // الوحدة 1 مكتملة، الوحدة 2: درسين
  const xs = [160, 248, 160, 72];
  const gap = 128, top = 56;
  const pts = []; for (let i = 0; i <= n; i++) pts.push([xs[i % 4], top + i * gap]);
  const H = top + n * gap + 120;
  const seg = (a, b) => `M${a[0]} ${a[1]} C${a[0]} ${a[1]+gap*.55} ${b[0]} ${b[1]-gap*.55} ${b[0]} ${b[1]}`;
  let road = '';
  for (let i = 0; i < n; i++){
    const doneSeg = i < doneN;
    road += `<path d="${seg(pts[i],pts[i+1])}" stroke="${doneSeg?'var(--pr)':'var(--ol)'}" stroke-width="${doneSeg?8:6}" stroke-linecap="round" fill="none" ${doneSeg?'':'stroke-dasharray="2 14"'}/>`;
  }
  let st = '';
  unit.lessons.forEach((l, i) => {
    const [x, y] = pts[i];
    const s = i < doneN ? 'done' : i === doneN ? 'cur' : 'lock';
    const icon = s === 'done' ? 'correct' : s === 'cur' ? 'lesson' : 'lock';
    st += `<button class="st ${s} ${s==='cur'?'pulse':''}" style="left:${x}px;top:${y}px" ${s==='cur'?'data-act="startLesson"':s==='lock'?'data-act="locked"':'data-act="startLesson"'} aria-label="${esc(l.title_ar)}">${ic(icon)}</button>`;
    const lft = x >= 160;
    st += `<div class="st-lbl side ${lft?'l':'r'} ${s==='lock'?'lock':''} ${s==='cur'?'curl':''}" style="left:${lft?x-40-124:x+40}px;top:${y}px"><span>${esc(l.title_ar)}</span>${s==='cur'?'<span class="cap" style="font-weight:600;color:var(--pr)">ابدأ من هنا</span>':''}</div>`;
    if (s === 'cur'){
      const sx = lft ? x + 34 : x - 34 - 80;
      st += `<div style="position:absolute;left:${sx}px;top:${y-62}px">${chr('saffour','welcome',80)}</div>`;
    }
  });
  const [tx, ty] = pts[n];
  const tdone = u === 1;
  st += `<button class="st test ${tdone?'done':'lock'}" style="left:${tx}px;top:${ty}px" data-act="${tdone?'openQuiz':'locked'}" aria-label="اختبار الوحدة">${ic(tdone?'star':'quiz','lg')}</button>`;
  st += `<div class="st-lbl ${tdone?'':'lock'}" style="left:${tx}px;top:${ty+44}px;font-weight:600">اختبار الوحدة ${u}<span class="cap">${tdone?'نجحت <span class="eq">7/8</span>':'ينفتح بعد ما تخلص الدروس'}</span></div>`;
  const pct = Math.round(doneN / n * 100);
  const C = 2 * Math.PI * 24;
  return sbar() + `<div class="scr">
   <div class="appbar"><div class="headline">خريطة الدروس</div><button class="ibtn" data-go="stats" aria-label="الإحصائيات">${ic('stats')}</button></div>
   <div class="units">${UNITS.map((x, i) => {
      const k = i + 1, cls = k === u ? 'on' : k === 1 ? 'done' : k > 2 ? 'lock' : '';
      return `<button class="unit-chip ${cls}" ${k<=2?`data-unit="${k}"`:'data-act="locked"'}><span class="n">${k===1&&u!==1?ic('correct','sm').replace('class="i','style="width:14px;height:14px;stroke-width:3" class="i'):k>2?ic('lock','sm').replace('class="i','style="width:13px;height:13px" class="i'):k}</span>${esc(x.title_ar)}</button>`;
   }).join('')}</div>
   <div class="unit-card card" style="padding:14px 16px">
     <div class="ring"><svg viewBox="0 0 56 56"><circle cx="28" cy="28" r="24" fill="none" stroke="var(--sv)" stroke-width="6"/><circle cx="28" cy="28" r="24" fill="none" stroke="var(--pr)" stroke-width="6" stroke-linecap="round" stroke-dasharray="${C*pct/100} ${C}" transform="rotate(-90 28 28)"/></svg><span class="eq">${doneN}/${n}</span></div>
     <div class="sp"><div class="cap mut">الوحدة ${u}</div><div class="tsm">${esc(unit.title_ar)}</div><span class="en-b" style="font-size:13px">${esc(unit.title_en)}</span></div>
   </div>
   <div class="path-wrap" style="height:${H}px"><svg class="road" width="320" height="${H}" viewBox="0 0 320 ${H}">${road}</svg>${st}</div>
   ${u===2?`<div class="next-unit">${ic('lock')}<div><b class="tsm" style="color:var(--tx)">الوحدة 3: ${esc(UNITS[2].title_ar)}</b><div class="cap">تنفتح لما تنجح في اختبار الوحدة 2</div></div></div>`:''}
  </div>` + bnav('map');
}

/* ---------- 3. الدرس (قصص) ---------- */
const CARDS = ['real','explain','interactive','steps','worked','where','go'];
const KIND = {real:['من الحياة','lesson'],explain:['الشرح','hint'],interactive:['جرّب بنفسك','practice'],steps:['الخطوات','report'],worked:['مثال محلول','correct'],where:['وين تستخدمها','map'],go:['التمارين','practice']};
function illuRecipe(){
  // كوبا قياس: نص كوب حليب، وثلث كوب ماء (u2l3 real_life)
  const cup = (x, f, fill, lab) => `<g transform="translate(${x} 0)"><path d="M12 22h76l-8 92a8 8 0 0 1-8 7H28a8 8 0 0 1-8-7Z" fill="#F4FBFA" stroke="none"/>
   <clipPath id="c${x}"><path d="M12 22h76l-8 92a8 8 0 0 1-8 7H28a8 8 0 0 1-8-7Z"/></clipPath>
   <rect x="0" y="${121-99*f}" width="100" height="${99*f+4}" fill="${fill}" clip-path="url(#c${x})"/><path d="M14 ${121-99*f}h72" stroke="#0F3D3A" stroke-width="3" stroke-dasharray="6 5" clip-path="url(#c${x})"/>
   <path d="M12 22h76l-8 92a8 8 0 0 1-8 7H28a8 8 0 0 1-8-7Z" fill="none" stroke="#0F3D3A" stroke-width="5" stroke-linejoin="round"/>
   <path d="M88 40c14 0 18 8 18 18s-6 18-20 18" fill="none" stroke="#0F3D3A" stroke-width="5" stroke-linecap="round"/>
   <path d="M26 ${121-99/2}h14M26 ${121-99/3}h10M26 ${121-99*2/3}h10" stroke="#0F3D3A" stroke-width="3" stroke-linecap="round"/>
   <text x="50" y="146" text-anchor="middle" font-size="15" font-weight="600" fill="var(--tx)" font-family="Readex Pro">${lab}</text></g>`;
  return `<svg viewBox="0 0 300 156" width="280" height="146" aria-label="كوب فيه نص حليب، وكوب فيه ثلث ماء">
   ${cup(170,1/2,'#FFFFFF','حليب ½')}${cup(30,1/3,'#7FD3CA','ماء ⅓')}
   <text x="150" y="80" text-anchor="middle" font-size="34" font-weight="700" fill="var(--pr)" font-family="Readex Pro">+</text></svg>`;
}
function fracBar(d){
  const fits2 = d % 2 === 0, fits3 = d % 3 === 0, both = fits2 && fits3;
  const cells = '<span class="cell"></span>'.repeat(d);
  const row = (num, den, cls, lbl) => `<div class="fb-row"><div class="lab eq">${frac(`${num}/${den}`)}</div><div class="fbar">${cells}<span class="fill ${cls}" style="width:${num/den*100}%"></span></div><div class="lab eq" style="width:54px;font-size:15px;color:var(--tx2)">${lbl}</div></div>`;
  const l2 = fits2 ? frac(`${d/2}/${d}`) : '؟', l3 = fits3 ? frac(`${d/3}/${d}`) : '؟';
  let sum = '';
  if (both){
    const a = d/2, b = d/3;
    sum = `<div class="fb-row"><div class="lab">المجموع</div><div class="fbar">${cells}<span class="fill hl" style="width:${(a+b)/d*100}%"></span></div><div class="lab eq" style="width:54px;font-size:15px">${frac(`${a+b}/${d}`)}</div></div>`;
  }
  const msg = both
    ? `<div class="fb-msg hl">${ic('star','sm')} <span>صار للكسرين نفس المقام: ${m(`${d/2}/${d} + ${d/3}/${d} = ${d/2+d/3}/${d}`)}</span></div>`
    : `<div class="fb-msg">${ic('hint','sm')} <span>${fits2||fits3 ? 'كسر واحد بس ينقسم على هالعدد. جرّب عدد ثاني.' : 'القطع ما تطابق الكسرين. زوّد عدد القطع.'}</span></div>`;
  return `<div class="fb pat-grid">
    ${row(1,2,'',l2)}${row(1,3,'b2',l3)}${sum}
    <div class="fb-ctl"><span class="label">عدد القطع ${en('Denominator')}</span>
     <div class="stepper"><button data-act="fb-" aria-label="أقل">−</button><b class="eq">${d}</b><button data-act="fb+" aria-label="أكثر">+</button></div></div>
    ${msg}</div>`;
}
function lessonCard(p, k){
  const [kname, kic] = KIND[k];
  const head = `<div class="kind"><span class="chip">${ic(kic)}${kname}</span><span class="n eq">${CARDS.indexOf(k)+1}/7</span></div>`;
  const L = LES;
  if (k === 'real') return head + `<div class="illu">${illuRecipe()}</div><p class="lb">${m(L.real_life)}</p>`;
  if (k === 'explain') return head + `<p class="lb">${m(L.explanation)}</p><div class="tsm mut" style="margin-top:4px">المصطلحات</div><div class="terms">${L.terms.map(t => `<div class="term"><b>${esc(t.ar)}</b><span class="en-b" style="color:inherit;opacity:.8">${esc(t.en)}</span></div>`).join('')}</div>`;
  if (k === 'interactive') return head + `<p class="lb" style="font-size:calc(17px*var(--ls))">غيّر عدد القطع لين يصير للكسرين نفس الحجم، وبعدها اجمعهم.</p>${fracBar(p.fb ?? 6)}`;
  if (k === 'steps') return head + `<ol class="steps lb">${L.steps.map(s => `<li><span>${m(s)}</span></li>`).join('')}</ol>`;
  if (k === 'worked'){
    const shown = p.ws ?? 2, W = L.worked_example, all = shown >= W.solution_steps.length;
    return head + `<div class="we pat-dots"><div class="prob">${m(W.problem)}</div>
      ${W.solution_steps.map((s, i) => `<div class="ws ${i<shown?'':'hide'}"><span class="k eq">${i+1}</span><span class="lb">${m(s)}</span></div>`).join('')}</div>
      ${all ? `<div class="ans">${ic('correct')} <span>الجواب: ${m(W.answer)}</span></div>` : `<button class="b b-ton b-sm" data-act="ws" style="align-self:flex-start">الخطوة التالية ${ic('chev','sm')}</button>`}`;
  }
  if (k === 'where') return head + `<p class="lb">${m(L.where_used)}</p><div class="flx" style="margin-top:auto;align-items:flex-end;padding-bottom:40px">${chr('saffour','encourage',96)}<div class="bubble tail-s" style="margin-bottom:24px">باقي خطوة: التمارين!</div></div>`;
  return head + `<div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;gap:8px">${chr('saffour','welcome',150)}<div class="headline">جاهز تتمرّن؟</div><p class="body mut">3 تمارين قصيرة. لو غلطت، معيار يعطيك تلميح.</p></div><button class="b b-pr" data-act="startEx">يلا نتمرّن</button>`;
}
function lesson(p){
  const i = p.card ?? 0, k = CARDS[i];
  return sbar() + `<div class="lesson-top">
     <div class="segs">${CARDS.map((_, j) => `<i class="${j<i?'on':j===i?'cur':''}"></i>`).join('')}</div>
     <div class="ltitle"><button class="ibtn" data-go="map" aria-label="إغلاق">${ic('close')}</button><div class="t">${esc(LES.title_ar)}<small>الوحدة 2 · الدرس 3</small></div><button class="ibtn" data-act="report" aria-label="بلّغ عن خطأ">${ic('report')}</button></div>
   </div>
   <div class="story" data-swipe><div class="scard">${lessonCard(p, k)}</div></div>
   ${k!=='go'?`<button class="meyar-fab" data-go="assistant" aria-label="اسأل معيار">${i===0?'<span class="tip">محتاج مساعدة؟</span>':''}${chr('meyar','welcome',64)}</button>`:''}
   <div class="lnav"><button class="b b-out" data-act="prev" ${i===0?'disabled':''}>السابق</button><button class="b b-pr" data-act="next" ${i===6?'disabled':''}>التالي ${ic('arrow','sm')}</button></div>
   <div class="swipe-hint">اسحب البطاقة يمين للتالي</div>` + gest();
}

/* ---------- 4. التمارين ---------- */
function exercise(p){
  const e = LES.exercises[p.ex ?? 2];
  const st = p.state || 'q';                 // q | wrong1 | wrong2 | correct | done
  if (st === 'done') return lessonDone(p);
  const picks = p.picks || (st==='wrong1' ? [0] : st==='wrong2' ? [0,2] : st==='correct' ? [e.answer_index] : []);
  const solved = picks.includes(e.answer_index), out = !solved && picks.length >= 2;
  const ch = e.choices.map((c, i) => {
    let cls = '', mk = '';
    if (picks.includes(i)) { if (i === e.answer_index){ cls = 'ok'; mk = ic('correct'); } else { cls = 'bad'; mk = ic('wrong'); } }
    else if (out && i === e.answer_index){ cls = 'reveal'; mk = ic('correct'); }
    else if (solved || out) cls = 'off';
    const dis = picks.includes(i) || solved || out;
    return `<button class="choice ${cls} ${p.shake===i?'shake':''}" data-pick="${i}" ${dis?'disabled':''}>${mk?`<span class="mk">${mk}</span>`:''}${m(c)}</button>`;
  }).join('');
  const idx = p.ex ?? 2;
  let below = '';
  if (picks.length === 1 && !solved) below = `<div class="hint">${chr('meyar','encourage',64)}<div><b>تلميح من معيار</b><span class="lb" style="font-size:calc(16px*var(--ls))">${m(e.hint)}</span><div class="cap mut" style="margin-top:4px">جرّب مرة ثانية، تقدر!</div></div></div>`;
  if (out) below = `<div class="card" style="display:flex;flex-direction:column;gap:12px"><div class="reveal-line">${ic('correct')} الجواب الصحيح: ${m(e.choices[e.answer_index])}</div><p class="body mut" style="margin:0">${m(e.hint)}</p><button class="ask-link" data-go="assistant">${ic('assistant','sm')} ليش؟ اسأل معيار</button></div><button class="b b-pr" data-act="nextEx">التالي</button>`;
  const win = solved ? `<div class="win pat-zr">${p.live?confetti(10,true):''}<div class="flx">${chr('saffour','celebrate',84)}<div><h3>صح عليك!</h3><p>${picks.length===1?'من أول محاولة. كمّل كذا.':'وصلت لها. هذا هو التعلّم.'}</p></div></div><button class="b b-am" style="margin-top:14px" data-act="nextEx">${idx===2?'خلّص الدرس':'التالي'}</button></div>` : '';
  return sbar() + `<div class="ex-top"><button class="ibtn" data-go="map" aria-label="إغلاق">${ic('close')}</button>
    <div class="prog">${[0,1,2].map(j => `<i class="${j<idx||(j===idx&&solved)?'ok':j===idx?'cur':''}"></i>`).join('')}</div>
    <span class="label mut">التمرين ${idx+1} من 3</span><button class="ibtn" data-act="report" aria-label="بلّغ عن خطأ">${ic('report','sm')}</button></div>
   <div class="scr"><div class="ex-body">
    <div class="card qcard"><span class="chip">${esc(LES.title_ar)}</span><div class="q ls">${m(e.q)}</div></div>
    <div class="choices">${ch}</div>${below}
   </div></div>${win}` + gest();
}
function lessonDone(p){
  return sbar() + `<div class="done-scr pat-zr">${confetti(28, p.live)}
    <div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;width:100%">
    ${chr('saffour','celebrate',200)}
    <div class="big">خلّصت الدرس!</div>
    <div class="title" style="margin-top:2px">${esc(LES.title_ar)}</div><span class="en-b">${esc(LES.title_en)}</span>
    <div class="statrow"><div><b class="eq">3/3</b><span>تمارين صح</span></div><div><b class="eq">3/9</b><span>الوحدة 2</span></div><div><b class="am">${ic('streak','sm').replace('class="i','style="color:var(--am);vertical-align:-3px" class="i')} <span class="eq">6</span></b><span>أيام سلسلة</span></div></div>
    </div>
    <button class="b b-pr" data-act="afterDone" style="margin-top:18px">كمّل</button>
    <button class="b" style="color:var(--pr);height:48px" data-go="map">ارجع للخريطة</button>
  </div>` + gest();
}

/* ---------- 5. الاختبار ---------- */
const T = U1.unit_test;
function quiz(p){
  const st = p.state || 'pass';              // q | pass | fail
  if (st === 'q'){
    const qi = p.qi ?? 2, q = T[qi], sel = p.sel ?? 1;
    return sbar() + `<div class="ex-top"><button class="ibtn" data-go="map" aria-label="إغلاق">${ic('close')}</button><div class="qdots">${T.map((_, j) => `<i class="${j<qi?'a':j===qi?'c':''}"></i>`).join('')}</div><span class="label mut eq">${qi+1}/8</span></div>
    <div class="scr"><div class="ex-body">
      <div class="flx" style="justify-content:space-between"><div><div class="tsm">اختبار الوحدة 1</div><div class="cap mut">${esc(U1.title_ar)} ${en(U1.title_en)}</div></div><span class="chip out">${ic('hint')}بدون تلميحات</span></div>
      <div class="card qcard"><div class="cap mut">السؤال ${qi+1} من 8</div><div class="q ${/[؀-ۿ]{3}/.test(q.q.replace('؟',''))?'txt':''} ls">${m(q.q)}</div></div>
      <div class="choices list">${q.choices.map((c, i) => `<button class="choice ${sel===i?'sel':''}" data-qsel="${i}">${m(c)}${sel===i?`<span class="mk" style="background:var(--pr);color:var(--onpr)">${ic('correct')}</span>`:''}</button>`).join('')}</div>
      <p class="cap mut" style="text-align:center;margin:0">تقدر تغيّر جوابك قبل ما تضغط «التالي». النتيجة تطلع في الآخر.</p>
    </div></div>
    <div class="lnav" style="padding-bottom:8px"><button class="b b-pr" data-act="qnext" ${sel==null?'disabled':''}>${qi===7?'سلّم الاختبار':'التالي'}</button></div>` + gest();
  }
  const wrong = p.wrong || (st === 'pass' ? ['u1l4'] : ['u1l4','u1l5','u1l8']);
  const score = 8 - wrong.length, pass = score >= 6;
  if (pass) return sbar() + `<div class="done-scr pat-zr" style="padding-top:0">${confetti(40, p.live)}
    ${chr('saffour','celebrate',176)}
    <div class="title mut" style="font-weight:500">اختبار الوحدة 1</div>
    <div class="score eq">${score}/8</div>
    <div class="big" style="font-size:32px">نجحت!</div>
    <p class="body mut" style="margin:4px 0 14px">تحتاج 6 من 8، وجبت ${score}. أنت جاهز للي بعده.</p>
    <div class="unlock">${'<span class="ico" style="width:44px;height:44px;border-radius:14px;background:var(--prc);color:var(--pr);display:grid;place-items:center;flex:none">'+ic('unlock')+'</span>'}<div class="sp"><b class="tsm">انفتحت الوحدة 2</b><div class="cap mut">${esc(U2.title_ar)} ${en(U2.title_en)}</div></div></div>
    ${wrong.length?`<button class="weak" style="width:100%;margin-top:10px" data-act="review"><span class="ico h">${ic('target')}</span><span class="tx"><b>راجع: ${esc(lessonById(wrong[0]).title_ar)}</b><span class="cap mut">${wrong.length===1?'سؤال واحد غلط':`${wrong.length} أسئلة غلط`} · ${en(lessonById(wrong[0]).title_en)}</span></span>${ic('chev','sm')}</button>`:''}
    <div class="sp"></div>
    <button class="b b-pr" data-act="toUnit2" style="margin-top:14px">يلا للوحدة 2</button>
  </div>` + gest();
  return sbar() + `<div class="scr"><div class="done-scr" style="overflow:visible;padding-top:0">
    ${chr('saffour','encourage',150)}
    <div class="title mut" style="font-weight:500">اختبار الوحدة 1</div>
    <div class="score no eq">${score}/8</div>
    <div class="big" style="font-size:28px">قرّبت!</div>
    <p class="body mut" style="margin:4px 0 16px">تحتاج 6 من 8 عشان تنجح. راجع هالدروس وارجع جرّب، الأسئلة بتكون أسهل.</p>
    <div class="stack" style="width:100%">
     <div class="tsm" style="text-align:start">نقاط الضعف</div>
     ${wrong.map(id => { const l = lessonById(id); return `<button class="weak" data-act="review"><span class="ico">${ic('target')}</span><span class="tx"><b>${esc(l.title_ar)}</b><span class="cap mut">${en(l.title_en)}</span></span><span class="b b-ton b-xs">راجع</span></button>`; }).join('')}
    </div>
    <button class="b b-pr" data-act="review" style="margin-top:20px">ابدأ المراجعة</button>
    <button class="b" style="color:var(--pr);height:48px" data-act="retake">عيد الاختبار</button>
  </div></div>` + gest();
}

/* ---------- 6. الإحصائيات ---------- */
function stats(p){
  const ub = [[8,8,'pass'],[2,9],[0,10],[0,8],[0,8],[0,7]];
  const wk = [['ن',0],['ث',6],['ر',9],['خ',3],['ج',12],['س',7],['ح',0,1]];
  const mx = 12;
  const weak = [['u1l4','غلطت فيه مرتين في اختبار الوحدة 1'],['u2l2','4 محاولات غلط في التمارين'],['u1l5','سؤال غلط في اختبار الوحدة 1']];
  return sbar() + `<div class="scr">
   <div class="appbar"><div class="headline">إحصائياتي</div></div>
   <div class="kpis">
    <div class="kpi"><span class="ico">${ic('lesson')}</span><b class="eq">10<small>/50</small></b><span>درس مكتمل</span></div>
    <div class="kpi"><span class="ico fl">${ic('streak')}</span><b class="eq">5</b><span>أيام سلسلة<br>(الأطول 9)</span></div>
    <div class="kpi"><span class="ico">${ic('quiz')}</span><b class="eq">88%</b><span>دقّة التمارين</span></div>
   </div>
   <div class="sect-h"><span class="tsm">نقاط الضعف</span><span class="cap mut">من أخطائك</span></div>
   <div class="stack pad">${weak.map(([id, why]) => { const l = lessonById(id); return `<button class="weak" data-act="review"><span class="ico">${ic('target')}</span><span class="tx"><b>${esc(l.title_ar)}</b><span class="cap mut">${why}</span></span><span class="b b-ton b-xs">راجع</span></button>`; }).join('')}</div>
   <div class="sect-h"><span class="tsm">هالأسبوع</span><span class="cap mut">تمارين محلولة</span></div>
   <div class="card" style="margin:0 20px"><div class="chart">${wk.map(([d, v, t]) => `<div>${v?`<small class="eq">${v}</small>`:''}<i class="${v?'':'z'} ${t?'td':''}" style="height:${v/mx*92}px"></i></div>`).join('')}</div><div class="cdays">${wk.map(([d, v, t]) => `<span class="${t?'td':''}">${t?'اليوم':d}</span>`).join('')}</div></div>
   <div class="sect-h"><span class="tsm">الوحدات</span></div>
   <div class="card" style="margin:0 20px;padding:6px 16px">${UNITS.map((x, i) => { const [d, n, ps] = [ub[i][0], x.count, ub[i][2]]; const lock = i > 1;
      return `<div class="urow ${lock?'lock':''}"><span class="n eq">${lock?ic('lock','sm'):i+1}</span><div class="m"><div class="flx"><span class="label" style="font-weight:${lock?400:600}">${esc(x.title_ar)}</span><span class="cap eq ${lock?'':'mut'}">${d}/${n}</span></div><div class="bar8"><i style="width:${d/n*100}%"></i></div></div></div>`; }).join('')}</div>
   <div class="sect-h"><span class="tsm">درجات الاختبارات</span></div>
   <div class="card" style="margin:0 20px 24px;padding:6px 16px">
     <div class="att"><span class="badge fail eq">5/8</span><div class="sp"><b class="label">الوحدة 1 · المحاولة الأولى</b><div class="cap mut">ما نجح، وراجعت 3 دروس</div></div></div>
     <div class="hr" style="margin:0"></div>
     <div class="att"><span class="badge pass eq">7/8</span><div class="sp"><b class="label">الوحدة 1 · المحاولة الثانية</b><div class="cap mut">نجحت وانفتحت الوحدة 2</div></div>${ic('star','sm').replace('class="i','style="color:var(--am)" class="i')}</div>
   </div>
  </div>` + bnav('stats');
}

/* ---------- 7. المساعد (معيار) ---------- */
const BOT1 = 'هلا! أنا معيار. أشوفك في تمرين 1/4 + 1/6. وش اللي محيّرك فيه؟';
const ME1 = 'ليش ما أجمع البسط مع البسط والمقام مع المقام وتطلع 2/10؟';
const BOT2 = 'سؤال حلو! تخيّل كيكتين: وحدة مقسومة 4 قطع، والثانية 6 قطع. القطع مو بنفس الحجم، فما ينفع نعدّها مع بعض.<br>أول شيء نوحّد المقام <span class="en">(Common Denominator)</span>.<br><b>تلميح:</b> وش أصغر عدد ينقسم على 4 وعلى 6؟';
function botMsg(html, st='welcome'){ return `<div class="botrow"><span class="mini">${chr('meyar',st,36)}</span><div class="msg bot">${html}</div></div>`; }
function assistant(p){
  const st = p.state || 'chat';            // chat | thinking | nokey | offline | limit
  const head = (on=true, sub) => `<div class="as-head"><span class="av">${chr('meyar', st==='thinking'?'thinking':'welcome', 52)}</span><div class="sp"><div class="nm">معيار</div><span class="st"><i class="dot ${on?'':'off'}"></i>${sub || (on?'مساعدك في الدرس · Gemini Flash':'غير متصل')}</span></div><button class="ibtn" data-act="newchat" aria-label="محادثة جديدة">${ic('refresh')}</button></div>`;
  if (st === 'nokey') return sbar() + `<div class="empty pat-sym" style="padding-bottom:12px">${chr('meyar','welcome',180)}
     <div class="headline">خلّني أساعدك!</div>
     <p class="body mut">أنا أشتغل بـ Gemini من Google. أحتاج منك مفتاح مجاني مرة وحدة بس، وتجهيزه ياخذ دقيقتين.</p>
     <button class="b b-pr" data-act="keyguide" style="margin-top:8px">${ic('key','sm')} جهّز المفتاح خطوة بخطوة</button>
     <div class="flx cap mut" style="gap:6px;margin-top:4px">${ic('shield','sm')} المفتاح ينحفظ في جوالك بأمان، وما يوصل لأحد.</div>
     <p class="cap mut" style="margin-top:6px">الدروس والتمارين شغالة بدون المساعد.</p>
   </div>` + bnav('assistant');
  const ctx = `<div class="ctx">${ic('lesson','sm')}<span class="sp">أسأل عن: <b>${esc(LES.title_ar)}</b> · التمرين 3</span>${ic('close','sm')}</div>`;
  let msgs = botMsg(m(BOT1).replace(/1\/4|1\/6/g, x => x));
  const chat = p.chat || [['me', ME1], ['bot', BOT2]];
  chat.forEach(([w, t]) => { msgs += w === 'me' ? `<div class="msg me">${m(t)}</div>` : botMsg(t.includes('<')?t.replace(/(\d+)\/(\d+)/g,(x)=>`<span class="eq">${frac(x)}</span>`):m(t)); });
  if (st === 'thinking' || p.typing) msgs += `<div class="botrow"><span class="mini">${chr('meyar','thinking',36)}</span><div class="msg bot typing"><i></i><i></i><i></i></div></div>`;
  let bottom;
  if (st === 'offline') bottom = `<div class="notice"><div class="flx"><span class="ico">${ic('offline')}</span><div><b class="tsm">ما فيه إنترنت</b><p class="body mut" style="font-size:14px">معيار يحتاج اتصال عشان يرد. الدروس والتمارين شغالة عادي.</p></div></div><button class="b b-out b-sm" data-act="retry" style="align-self:flex-start">${ic('refresh','sm')} جرّب مرة ثانية</button></div>`;
  else if (st === 'limit') bottom = `<div class="notice"><div class="flx"><span class="ico">${ic('key')}</span><div><b class="tsm">خلص حد اليوم</b><p class="body mut" style="font-size:14px">وصلت للحد المجاني اليومي للمساعد، يتجدد بكرة. الدروس والتمارين شغالة عادي.</p></div></div><button class="b b-pr b-sm" data-go="lesson" style="align-self:flex-start">ارجع للدرس</button></div>`;
  else bottom = `<div class="sugg">${['عطني تلميح ثاني','اشرح بمثال من الحياة','وين غلطتي؟'].map(s => `<button data-ask="${s}">${s}</button>`).join('')}</div>
     <div class="composer"><input class="in" placeholder="اكتب سؤالك لمعيار..." aria-label="سؤالك" ${p.interactive?'':'tabindex="-1"'}><button class="send" data-act="send" aria-label="إرسال">${ic('send')}</button></div>`;
  const sub = st==='offline' ? 'غير متصل' : st==='limit' ? 'متوقف لين بكرة' : st==='thinking' ? 'يكتب…' : null;
  return sbar() + head(st!=='offline' && st!=='limit', sub) + `<div class="scr">${ctx}<div class="msgs">${msgs}${st==='limit'?'<div class="sysline">انتقلنا لـ Flash-Lite، وبعدها خلص حدّه بعد</div>':''}</div></div>` + bottom + bnav('assistant');
}

/* ---------- 8. الإعدادات ---------- */
const SCALES = [0.9, 1, 1.15, 1.3];
function settings(p){
  const th = p.themePref || 'auto', si = SCALES.indexOf(p.ls ?? 1), rem = p.rem ?? true, snd = p.snd ?? true;
  const pct = si / 3 * 100;
  return sbar() + `<div class="scr">
   <div class="appbar"><div class="headline">الإعدادات</div></div>
   <div class="sgroup"><h3>المظهر</h3><div class="card">
     <div class="srow"><span class="ico">${ic('moon')}</span><div class="tx"><b>الوضع الليلي ${en('Dark Mode')}</b></div></div>
     <div class="segc">${[['auto','حسب الجوال'],['light','فاتح'],['dark','داكن']].map(([k, t]) => `<button class="${th===k?'on':''}" data-theme-pref="${k}">${t}</button>`).join('')}</div>
     <div class="hr"></div>
     <div class="srow"><span class="ico">${ic('text')}</span><div class="tx"><b>حجم خط الشرح</b><span>${['صغير','عادي','كبير','كبير جداً'][si]}</span></div></div>
     <div class="slider"><span style="font-size:13px;font-weight:600">أ</span><div class="trk"><i style="width:${pct}%"></i><b style="inset-inline-start:${pct}%"></b><div class="stops">${SCALES.map((s, i) => `<button data-ls="${s}" aria-label="${s}"></button>`).join('')}</div></div><span style="font-size:22px;font-weight:600">أ</span></div>
     <div class="preview"><p class="lb" style="margin:0">${m(LES.real_life)}</p></div>
   </div></div>
   <div class="sgroup"><h3>التذكير والأصوات</h3><div class="card">
     <div class="srow"><span class="ico">${ic('bell')}</span><div class="tx"><b>التذكير اليومي</b><span>صفّور يذكّرك عشان ما تنقطع السلسلة</span></div><button class="sw ${rem?'on':''}" data-tog="rem" aria-label="التذكير اليومي"></button></div>
     ${rem?`<div class="srow" style="padding-top:0;min-height:0"><span style="width:40px"></span><button class="chip out" data-act="time">${ic('clock')}<span class="eq">8:30</span> مساءً</button></div>`:''}
     <div class="hr"></div>
     <div class="srow"><span class="ico">${ic('sound')}</span><div class="tx"><b>الأصوات</b><span>صوت خفيف لما تحلها صح</span></div><button class="sw ${snd?'on':''}" data-tog="snd" aria-label="الأصوات"></button></div>
   </div></div>
   <div class="sgroup"><h3>المساعد الذكي</h3><div class="card">
     <div class="srow"><span class="ico">${ic('key')}</span><div class="tx"><b>مفتاح Gemini</b><span>Flash، ولما يخلص الحد Flash-Lite</span></div><span class="okpill">${ic('correct','sm').replace('class="i','style="width:14px;height:14px;stroke-width:3" class="i')}شغّال</span></div>
     <div class="keybox">${ic('shield','sm')}<code>AIza••••••••••••••</code></div>
     <div class="btnrow"><button class="b b-out b-sm" data-act="keyguide">غيّر المفتاح</button><button class="b b-ton b-sm" data-act="testkey">اختبر</button></div>
   </div></div>
   <div class="sgroup"><h3>بياناتك</h3><div class="card">
     <div class="srow"><span class="ico">${ic('backup')}</span><div class="tx"><b>النسخة الاحتياطية</b><span>آخر نسخة: أمس · تقدّمك محفوظ في جوالك</span></div></div>
     <div class="btnrow"><button class="b b-out b-sm" data-act="export">${ic('upload','sm')} تصدير</button><button class="b b-out b-sm" data-act="import">${ic('download','sm')} استيراد</button><button class="b b-out b-sm" data-act="drive">${ic('drive','sm')} Drive</button></div>
     <div class="hr"></div>
     <div class="srow"><span class="ico">${ic('report')}</span><div class="tx"><b>بلاغات الأخطاء</b><span>عندك بلاغين محفوظين</span></div><button class="b b-ton b-xs" data-act="export">تصدير</button></div>
   </div></div>
   <p class="cap mut" style="text-align:center;margin:4px 20px 24px">احسبها صح · الإصدار 1.0 · الدروس تشتغل بدون إنترنت</p>
  </div>` + bnav('settings');
}
function keyguide(p){
  return sbar() + `<div class="appbar"><button class="ibtn" data-go="settings" aria-label="رجوع">${ic('back')}</button><div class="headline" style="font-size:20px">مفتاح Gemini</div></div>
  <div class="scr"><div class="pat-sym" style="padding:0 20px 20px">
    <div class="flx" style="align-items:center">${chr('meyar','welcome',104)}<div><div class="title">3 خطوات وأصير جاهز</div><p class="body mut" style="font-size:14px">المفتاح مجاني من Google. انسخه والصقه هنا.</p></div></div>
    <div class="card stack" style="margin-top:8px;gap:18px">
     <div class="kstep"><span class="k eq">1</span><div class="sp"><b class="tsm">افتح Google AI Studio</b><p class="cap mut">سجّل دخول بحساب Google حقّك.</p><button class="b b-ton b-sm" style="margin-top:8px" data-act="studio">${ic('ext','sm')} افتح AI Studio</button></div></div>
     <div class="kstep"><span class="k eq">2</span><div class="sp"><b class="tsm">اضغط <span class="eq">Create API key</span></b><p class="cap mut">يُفضّل تسوي مشروع خاص بهالتطبيق، وبعدها انسخ المفتاح.</p></div></div>
     <div class="kstep"><span class="k eq">3</span><div class="sp"><b class="tsm">الصقه هنا واختبره</b>
       <div class="kinput"><span>AIza...</span><button class="b b-ton b-xs" data-act="paste">${ic('paste','sm')} لصق</button></div>
       <button class="b b-pr" style="margin-top:12px" data-act="testkey">اختبر المفتاح</button></div></div>
    </div>
    <div class="flx cap mut" style="gap:6px;margin-top:14px;align-items:flex-start">${ic('shield','sm')}<span>ينحفظ مشفّر في جوالك بس، وما ينكتب في أي مكان ثاني. معيار يرسل لـ Gemini سياق درسك الحالي فقط.</span></div>
  </div></div>` + gest();
}

const SCREENS = {home, map, lesson, exercise, quiz, stats, assistant, settings, keyguide};

/* ---------- الجوال (حالة + أحداث) ---------- */
class Phone {
  constructor(el, p){ this.el = el; this.p = Object.assign({theme:'light', ls:1}, p); this.render(); if (p.interactive) this.bind(); }
  set(o){ Object.assign(this.p, o); this.render(); }
  render(){
    const p = this.p;
    this.el.className = `ph t-${p.theme} ${p.full?'full':''}`;
    this.el.style.setProperty('--ls', p.ls);
    this.el.dataset.screen = p.screen; this.el.dataset.state = p.state || '';
    const sc = this.el.querySelector('.scr'); const keep = sc && this._last === p.screen + (p.state||'') ? sc.scrollTop : 0;
    this.el.innerHTML = SCREENS[p.screen](p);
    const ns = this.el.querySelector('.scr'); if (ns && keep) ns.scrollTop = keep;
    if (ns && p.screen === 'assistant' && !p.full) ns.scrollTop = 1e5;
    this._last = p.screen + (p.state||'');
    if (p.toast){ this.el.insertAdjacentHTML('beforeend', `<div class="toast">${p.toast}</div>`); clearTimeout(this._t); this._t = setTimeout(() => this.set({toast:null}), 2200); }
  }
  toast(t){ this.set({toast:t}); }
  go(screen, extra={}){ this.set(Object.assign({screen, state:null, live:false, toast:null}, extra)); const s = this.el.querySelector('.scr'); if (s) s.scrollTop = 0; }
  bind(){
    const el = this.el;
    el.addEventListener('click', e => {
      const t = e.target.closest('button,[data-go]'); if (!t || t.disabled) return;
      const d = t.dataset, p = this.p;
      if (d.go){ if (d.go==='assistant' && p.screen==='lesson') return this.go('assistant'); if (d.go==='lesson') return this.go('lesson',{card:0}); return this.go(d.go); }
      if (d.unit) return this.set({unit:+d.unit});
      if (d.pick != null) return this.pick(+d.pick);
      if (d.qsel != null) return this.set({sel:+d.qsel});
      if (d.ask) return this.ask(d.ask);
      if (d.themePref){ const th = d.themePref==='dark'?'dark':d.themePref==='light'?'light':(matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light'); this.set({themePref:d.themePref, theme:th}); syncCtrl(this); return; }
      if (d.ls){ this.set({ls:+d.ls}); syncCtrl(this); return; }
      if (d.tog) return this.set({[d.tog]: !(p[d.tog] ?? true)});
      switch (d.act){
        case 'startLesson': return this.go('lesson', {card:0, ws:0, fb:2});
        case 'next': return this.card(+1);
        case 'prev': return this.card(-1);
        case 'ws': return this.set({ws:(p.ws??0)+1});
        case 'fb+': return this.set({fb:Math.min(12,(p.fb??2)+1)});
        case 'fb-': return this.set({fb:Math.max(1,(p.fb??2)-1)});
        case 'startEx': return this.go('exercise', {ex:0, picks:[], state:'q'});
        case 'nextEx': return (p.ex??0) >= 2 ? this.set({state:'done', live:true}) : this.set({ex:(p.ex??0)+1, picks:[], state:'q', live:false});
        case 'afterDone': return this.go('map', {unit:2});
        case 'openQuiz': return this.go('quiz', {state:'q', qi:0, sel:null, answers:[]});
        case 'qnext': { const ans = [...(p.answers||[]), p.sel]; if (p.qi >= 7){ const wrong = T.filter((q, i) => ans[i] !== q.answer_index).map(q => q.lesson_id); return this.set({state: 8-wrong.length>=6?'pass':'fail', wrong, live:true}); } return this.set({qi:p.qi+1, sel:null, answers:ans}); }
        case 'retake': return this.go('quiz', {state:'q', qi:0, sel:null, answers:[]});
        case 'toUnit2': return this.go('map', {unit:2});
        case 'review': return this.go('map', {unit:1, toast:'في التطبيق: يفتح الدرس المقترح للمراجعة'});
        case 'locked': return this.toast('مقفل: خلّص اللي قبله أول');
        case 'keyguide': return this.go('keyguide');
        case 'send': { const inp = el.querySelector('.composer .in'); const v = inp && inp.value.trim(); if (v) this.ask(v); return; }
        case 'newchat': return this.set({chat:[], typing:false});
        case 'retry': return this.set({state:'chat'});
        default: return this.toast('معاينة تصميم: هذا الزر يشتغل في التطبيق');
      }
    });
    el.addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.matches('.composer .in')){ const v = e.target.value.trim(); if (v) this.ask(v); } });
    // سحب بطاقات الدرس: يمين = التالي (tokens: lessonStory)
    let x0 = null, card = null;
    el.addEventListener('pointerdown', e => { const s = e.target.closest('[data-swipe]'); if (!s || e.target.closest('button')) return; x0 = e.clientX; card = s.querySelector('.scard'); card.style.transition = 'none'; });
    el.addEventListener('pointermove', e => { if (x0 == null) return; const dx = e.clientX - x0; card.style.transform = `translateX(${dx}px) rotate(${dx/40}deg)`; });
    const up = e => { if (x0 == null) return; const dx = e.clientX - x0; x0 = null; card.style.transition = ''; card.style.transform = ''; if (dx > 60) this.card(+1); else if (dx < -60) this.card(-1); };
    el.addEventListener('pointerup', up); el.addEventListener('pointerleave', up);
  }
  card(dir){
    const p = this.p, n = Math.max(0, Math.min(6, (p.card??0) + dir)); if (n === p.card) return;
    this.set({card:n});
    const c = this.el.querySelector('.scard'); if (!c) return;
    c.style.transition = 'none'; c.style.transform = `translateX(${dir>0?-40:40}px)`; c.style.opacity = '.0';
    requestAnimationFrame(() => requestAnimationFrame(() => { c.style.transition = ''; c.style.transform = ''; c.style.opacity = ''; }));
  }
  pick(i){
    const p = this.p, e = LES.exercises[p.ex??0], picks = [...(p.picks||[]), i];
    this.set({picks, shake: i === e.answer_index ? null : i, live: i === e.answer_index});
  }
  ask(q){
    const p = this.p, chat = [...(p.chat || [['me', ME1], ['bot', BOT2]]), ['me', q]];
    const R = {'عطني تلميح ثاني':'أكيد. جرّب تعدّ مضاعفات 6: ‏6، 12، 18... أي واحد فيها ينقسم على 4 كمان؟',
      'اشرح بمثال من الحياة':'تخيّل عندك ربع ساعة وتضيف لها سدس ساعة. لو حوّلناهم لدقايق: 15 + 10 = 25 دقيقة. نفس الفكرة: نحوّل للوحدة نفسها قبل الجمع. وش يقابلها في الكسور؟',
      'وين غلطتي؟':'جمعت المقامات مع بعض (4 + 6). المقام ما ينجمع، هو اسم حجم القطعة. وحّده أول، وبعدها اجمع البسوط بس. وش المقام المشترك في رأيك؟'};
    this.set({chat, typing:true, state:'chat'});
    const sc = this.el.querySelector('.scr'); if (sc) sc.scrollTop = 1e5;
    setTimeout(() => { this.set({chat:[...chat, ['bot', R[q] || 'سؤال حلو! هذي معاينة تصميم، وفي التطبيق يرد عليك Gemini بتلميح واحد يناسب سؤالك ويسألك عن الخطوة الجاية.']], typing:false}); const s = this.el.querySelector('.scr'); if (s) s.scrollTop = 1e5; }, 1300);
  }
}

/* ---------- الصفحة ---------- */
const svgUri = s => `url("data:image/svg+xml,${encodeURIComponent(s)}")`;
document.documentElement.style.setProperty('--zr', svgUri(A.pat.zero));
const symStyle = document.createElement('style');
symStyle.textContent = `.t-light{--sym:${svgUri(A.pat.symbols.replaceAll('#000','#25A398'))}}.t-dark{--sym:${svgUri(A.pat.symbols.replaceAll('#000','#5FD3C6'))}}.page-hero .bgpat{background-image:${svgUri(A.pat.symbols.replaceAll('#000','#ffffff'))}}`;
document.head.appendChild(symStyle);

let proto;
function syncCtrl(ph){
  document.querySelectorAll('[data-ctl-theme]').forEach(b => b.setAttribute('aria-pressed', b.dataset.ctlTheme === ph.p.theme));
  document.querySelectorAll('[data-ctl-ls]').forEach(b => b.setAttribute('aria-pressed', +b.dataset.ctlLs === ph.p.ls));
}
const phones = [];
function mount(){
  const pe = document.getElementById('proto');
  if (pe){ proto = new Phone(pe, {screen:'home', theme:'light', interactive:true}); syncCtrl(proto);
    document.querySelectorAll('[data-ctl-theme]').forEach(b => b.onclick = () => { proto.set({theme:b.dataset.ctlTheme, themePref:b.dataset.ctlTheme}); syncCtrl(proto); });
    document.querySelectorAll('[data-ctl-ls]').forEach(b => b.onclick = () => { proto.set({ls:+b.dataset.ctlLs}); syncCtrl(proto); });
    document.querySelectorAll('[data-ctl-go]').forEach(b => b.onclick = e => { e.preventDefault(); const [s, st] = b.dataset.ctlGo.split(':'); const ex = {state:st||null}; if (s==='lesson') Object.assign(ex,{card:0,ws:0,fb:2}); if (s==='exercise') Object.assign(ex,{ex:0,picks:[],state:'q'}); if (s==='quiz') Object.assign(ex,{state:'q',qi:0,sel:null,answers:[]}); proto.go(s, ex); window.scrollTo({top:0,behavior:'smooth'}); });
  }
  document.querySelectorAll('.ph[data-spec]').forEach(el => {
    const o = JSON.parse(el.dataset.spec);
    phones.push(new Phone(el, o));
    el.setAttribute('inert', '');
  });
}
mount();
window.__phones = phones;
