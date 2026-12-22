"use strict";
const files = document.querySelector("#files");
const field = document.querySelector("#field");
const save = document.querySelector("#save");
const csv = document.querySelector("#csv");
const demo = document.querySelector("#demo");
const toolbar = document.querySelector("#toolbar");
const notice = document.querySelector("#status");
const settings = document.querySelector("#settings");
let thresholds = {...ScorchReview.limits};
const metric = document.querySelector("#metric");
for (const [key,label] of Object.entries(Reports.metrics)) metric.add(new Option(label,key));
metric.value = "fullSeconds";
const main = document.querySelector("main");
const errors = document.querySelector("#errors");
const fmt = n => n == null ? "—" : n.toLocaleString("ru-RU",{maximumFractionDigits:2});
const labels = {current:"Текущая",complete:"Полная",gap:"Разрыв",partial:"Неполная",invalid:"Ошибка"};
let sessions = [], report = [];
function add(parent,tag,value) {
  const node = document.createElement(tag);
  if (value !== undefined) node.textContent = value;
  parent.append(node);
  return node;
}
function draw(card,session,limit) {
  const {rows,review} = session;
  if (!review.stars.length) {
    add(card,"p","Нет полных звёзд для разбора. Состояние каждой записи показано в таблице.");
    return;
  }
  const key = metric.value;
  const points = Reports.series(rows,key);
  add(card,"h3",Reports.metrics[key]);
  const signed = key === "xOffset";
  const hint = signed ? `От −${fmt(limit)} до +${fmt(limit)} с · ноль по центру · минус означает событие до старта`
                      : `Шкала от 0 до ${limit}`;
  add(card,"small",points.some(p => p.value != null)
    ? hint+" · нажми на звезду для разбора · прочерк означает пропуск"
    : "Нет показаний по этой метрике. Выбери звезду для разбора остальных.");
  const plot = add(card,"div");
  plot.className = signed ? "plot signed" : "plot";
  const buttons = [];
  add(card,"h3","Что проверить в следующем заходе");
  add(card,"small","Сколько раз сработала подсказка среди звёзд с достаточными данными. Нажми для перехода к следующему случаю.");
  const checks = add(card,"div");
  checks.className = "checks";
  const panel = add(card,"section");
  panel.className = "review";
  panel.setAttribute("aria-live","polite");
  let selected = -1;
  function select(index) {
    if (selected >= 0) buttons[selected].setAttribute("aria-pressed","false");
    selected = index;
    buttons[index].setAttribute("aria-pressed","true");
    const star = review.stars[index], row = rows[star.index];
    panel.replaceChildren();
    const id = row.id == null ? "поз. "+(index+1) : "№"+row.id;
    add(panel,"b",`Звезда ${id} · ${row.field || "поле неизвестно"} · ${fmt(row.seconds)} с`);
    if (star.flags.length) {
      const list = add(panel,"ol");
      for (const key of star.flags) {
        add(list,"li",ScorchReview.detail(key,row,fmt)+". "+ScorchReview.byKey[key].advice);
      }
    } else {
      add(panel,"p",star.unknown.length===review.totals.length
        ? "Для подсказок нет достаточных данных."
        : "В доступных показаниях нет отклонений от выбранных порогов.");
    }
    if (star.unknown.length) {
      add(panel,"small","Недостаточно данных · "+star.unknown.map(key=>ScorchReview.byKey[key].title).join(" / "));
    }
  }
  for (const {key,observed,flagged} of review.totals) {
    const text = observed ? flagged+" из "+observed : "нет данных";
    const button = add(checks,"button",ScorchReview.byKey[key].title+" · "+text);
    button.disabled = !flagged;
    if (!flagged) continue;
    button.className = "active";
    button.onclick = () => {
      const matches = s => s.flags.includes(key);
      const next = review.stars.findIndex((s,i)=>i>selected && matches(s));
      select(next < 0 ? review.stars.findIndex(matches) : next);
      const point = buttons[selected];
      plot.scrollLeft = point.offsetLeft - plot.offsetLeft - (plot.clientWidth - point.offsetWidth)/2;
    };
  }
  for (const [index,p] of points.entries()) {
    const point = add(plot,"button");
    buttons.push(point);
    point.className = "point";
    point.setAttribute("aria-pressed","false");
    const label = p.id == null ? "поз. "+(index+1) : "№"+p.id;
    point.title = [p.field || "Поле неизвестно",label,Reports.metrics[key],fmt(p.value)].join(" · ");
    point.setAttribute("aria-label",point.title);
    point.onclick = () => select(index);
    add(point,"div",fmt(p.value));
    const track = add(point,"div");
    track.className = "track";
    if (p.value != null) {
      const fill = add(track,"div");
      fill.className = p.value < 0 ? "fill negative" : "fill";
      const height = Math.abs(p.value)/limit*(signed ? 50 : 100);
      fill.style.height = height+"%";
      fill.style.bottom = (signed ? 50-(p.value < 0 ? height : 0) : 0)+"%";
    }
    add(point,"small",label);
  }
  const first = review.stars.findIndex(s=>s.flags.length);
  select(first < 0 ? 0 : first);
}
function render() {
  main.replaceChildren();
  report = sessions.map(session => {
    const rows = session.rows.filter(r => !field.value || r.field === field.value);
    return {name:session.name,summary:Scorch.summarize(rows),review:ScorchReview.analyze(rows,thresholds),rows};
  });
  const limit = Reports.scale(report,metric.value);
  for (const session of report) {
    const {summary:s,rows} = session;
    const card = add(main,"article");
    add(card,"h2",session.name);
    add(card,"p",`Полных звёзд ${s.complete} из ${s.total} · Всего ${fmt(s.seconds)} с · Медиана длительности ${fmt(s.medianSeconds)} с · Δ мёда ${fmt(s.honeyDelta)}`);
    const stats = add(card,"div");
    stats.className = "stats";
    for (const [name,m] of [["Полный рюкзак",s.full],["Precision ×10",s.precision],["Bear",s.bear],["3+ Precise Marks",s.marks3Plus]]) {
      const box = add(stats,"div");
      box.className = "stat";
      add(box,"small",name);
      add(box,"b",m.observed ? fmt(m.percent)+"%" : "—");
      if (!m.observed) {
        add(box,"small","Нет данных");
        continue;
      }
      const bar = add(box,"progress");
      bar.setAttribute("aria-label",name);
      bar.max = 100;
      bar.value = m.percent;
      add(box,"small",`${fmt(m.active)} из ${fmt(m.observed)} с`);
    }
    add(card,"p",`Медиана пика стаков ${fmt(s.medianPeak)} (n=${s.peaks}) · Медиана времени до ×150 ${fmt(s.toX150.median)} с (n=${s.toX150.samples})`);
    add(card,"p",`Смещение X от старта Scorch (n=${s.lineup.samples}) · медиана ${fmt(s.lineup.median)} с · медиана модуля ${fmt(s.lineup.medianAbsolute)} с`);
    draw(card,session,limit);
    const details = add(card,"details");
    add(details,"summary","Все записи · прочерк означает отсутствие данных");
    const table = add(add(details,"div"),"table");
    const head = add(table,"tr");
    for (const title of ["№","Поле","Статус","Время, с","Полный, с","×10, с","Bear, с","3+ марки, %","Марки наблюдались, с","До ×150, с","Пик","X, с","Δ мёда"]) add(head,"th",title);
    for (const r of rows) {
      const row = add(table,"tr");
      for (const value of [r.id,r.field,labels[r.status],r.seconds,r.fullSeconds,r.precision10Seconds,r.bearSeconds,r.mark3PlusPercent,r.markObservedSeconds,r.toX150,r.stackPeak,r.xOffset,r.honeyDelta]) add(row,"td",fmt(value));
    }
  }
}
function show(batch, message) {
  sessions = batch.sessions();
  toolbar.hidden = !sessions.length;
  notice.textContent = sessions.length ? (message || "Загружено замеров · "+sessions.length) : "";
  field.replaceChildren(new Option("Все поля",""));
  const names = new Set(sessions.flatMap(s => s.rows.map(r => r.field)).filter(Boolean));
  for (const name of names) field.add(new Option(name,name));
  metric.disabled = field.disabled = csv.disabled = save.disabled = !sessions.length;
  files.disabled = demo.disabled = false;
  render();
}
files.onchange = async () => {
  if (!files.files.length) return;
  files.disabled = metric.disabled = field.disabled = csv.disabled = save.disabled = demo.disabled = true;
  sessions = [];
  errors.textContent = "";
  notice.textContent = "Читаю файлы…";
  main.replaceChildren();
  const batch = ScorchImport.create(Scorch);
  for (const file of files.files) {
    try {
      batch.add(file.name,JSON.parse(await file.text()));
    } catch (e) {
      errors.textContent += file.name+" · "+(e instanceof SyntaxError ? "Некорректный JSON" : e.message)+"\n";
    }
  }
  show(batch);
};
demo.onclick = () => {
  const batch = ScorchImport.create(Scorch);
  const examples = [
    [1,36,3,34,21,[1,5,7,23],166,24,-3],
    [2,40,0,40,29,[0,3,8,29],212,13,0],
    [3,38,1,37,17,[4,6,13,15],174,18,1],
    [4,35,5,32,14,[2,6,12,15],168,21,4],
    [5,42,0,41,20,[1,1,8,32],225,10,-1],
    [6,39,0,39,29,[0,0,0,0],120,null,null],
  ];
  const stars = examples.map(([id,seconds,fullSeconds,precision10Seconds,bearSeconds,markSeconds,stackPeak,toX150,xOffset])=>({
    id,field:"Pepper Patch",complete:true,seconds,fullSeconds,precision10Seconds,bearSeconds,markSeconds,stackPeak,toX150,xOffset
  }));
  batch.add("Пример · Pepper Patch",{version:1,stars});
  files.value = errors.textContent = "";
  show(batch,"Учебные данные · 6 синтетических звёзд");
};
settings.onsubmit = event => {
  event.preventDefault();
  thresholds = Object.fromEntries(Object.keys(ScorchReview.limits).map(key=>[key,document.querySelector("#"+key).valueAsNumber]));
  render();
};
settings.onreset = () => { thresholds = {...ScorchReview.limits}; render(); };
metric.onchange = field.onchange = render;
function download(content,type,extension) {
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([content],{type}));
  a.download = "scorch-report."+extension;
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href),1000);
}
save.onclick = () => download(JSON.stringify({field:field.value || null,sessions:report},null,2),"application/json","json");
csv.onclick = () => download(Reports.csv(report),"text/csv;charset=utf-8","csv");
