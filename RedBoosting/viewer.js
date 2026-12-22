"use strict";
const files = document.querySelector("#files");
const field = document.querySelector("#field");
const save = document.querySelector("#save");
const csv = document.querySelector("#csv");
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
function draw(card,rows,limit) {
  const key = metric.value;
  const points = Reports.series(rows,key);
  add(card,"h3",Reports.metrics[key]);
  if (!points.some(p => p.value != null)) {
    add(card,"p","Нет показаний для полных звёзд");
    return;
  }
  const signed = key === "xOffset";
  const hint = signed ? `От −${fmt(limit)} до +${fmt(limit)} с · ноль по центру · минус означает событие до старта`
                      : `Шкала от 0 до ${limit}`;
  add(card,"small",hint+" · только полные звёзды · прочерк означает пропуск");
  const plot = add(card,"div");
  plot.className = signed ? "plot signed" : "plot";
  const caption = add(card,"small","Выберите столбец, чтобы увидеть поле и номер звезды");
  for (const [index,p] of points.entries()) {
    const point = add(plot,"div");
    point.className = "point";
    point.tabIndex = 0;
    const label = p.id == null ? "поз. "+(index+1) : "№"+p.id;
    point.title = [p.field || "Поле неизвестно",label,Reports.metrics[key],fmt(p.value)].join(" · ");
    point.onfocus = point.onmouseenter = point.onclick = () => { caption.textContent = point.title; };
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
}
function render() {
  main.replaceChildren();
  report = sessions.map(session => {
    const rows = session.rows.filter(r => !field.value || r.field === field.value);
    return {name:session.name,summary:Scorch.summarize(rows),rows};
  });
  const limit = Reports.scale(report,metric.value);
  for (const session of report) {
    const {summary:s,rows} = session;
    const card = add(main,"article");
    add(card,"h2",session.name);
    add(card,"p",`Полных звёзд ${s.complete} из ${s.total} · Всего ${fmt(s.seconds)} с · Медиана длительности ${fmt(s.medianSeconds)} с · Δ мёда ${fmt(s.honeyDelta)}`);
    for (const [name,m] of [["Полный рюкзак",s.full],["Precision ×10",s.precision],["Bear",s.bear],["3+ Precise Marks",s.marks3Plus]]) {
      if (!m.observed) {
        add(card,"p",name+" · нет данных");
        continue;
      }
      add(card,"div",`${name}  ${fmt(m.percent)}% · ${fmt(m.active)} из ${fmt(m.observed)} с`);
      const bar = add(card,"progress");
      bar.setAttribute("aria-label",name);
      bar.max = 100;
      bar.value = m.percent;
    }
    add(card,"p",`Медиана пика стаков ${fmt(s.medianPeak)} (n=${s.peaks}) · Медиана времени до ×150 ${fmt(s.toX150.median)} с (n=${s.toX150.samples})`);
    add(card,"p",`Смещение X от старта Scorch (n=${s.lineup.samples}) · медиана ${fmt(s.lineup.median)} с · медиана модуля ${fmt(s.lineup.medianAbsolute)} с`);
    draw(card,rows,limit);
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
files.onchange = async () => {
  files.disabled = metric.disabled = field.disabled = csv.disabled = save.disabled = true;
  sessions = [];
  errors.textContent = "";
  main.replaceChildren();
  for (const file of files.files) {
    try {
      sessions.push({name:file.name,rows:Scorch.parse(JSON.parse(await file.text()))});
    } catch (e) {
      errors.textContent += file.name+" · "+e.message+"\n";
    }
  }
  field.replaceChildren(new Option("Все поля",""));
  const names = new Set(sessions.flatMap(s => s.rows.map(r => r.field)).filter(Boolean));
  for (const name of names) field.add(new Option(name,name));
  metric.disabled = field.disabled = csv.disabled = save.disabled = !sessions.length;
  files.disabled = false;
  render();
};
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
