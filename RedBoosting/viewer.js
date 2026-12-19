"use strict";
const files = document.querySelector("#files");
const field = document.querySelector("#field");
const save = document.querySelector("#save");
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
function render() {
  main.replaceChildren();
  report = [];
  for (const session of sessions) {
    const rows = session.rows.filter(r => !field.value || r.field === field.value);
    const s = Scorch.summarize(rows);
    report.push({name:session.name,summary:s,rows});
    const card = add(main,"article");
    add(card,"h2",session.name);
    add(card,"p",`Полных звёзд ${s.complete} из ${s.total} · Всего ${fmt(s.seconds)} с · Медиана длительности ${fmt(s.medianSeconds)} с · Δ мёда ${fmt(s.honeyDelta)}`);
    for (const [name,m] of [["Полный рюкзак",s.full],["Precision ×10",s.precision],["Bear",s.bear]]) {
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
    add(card,"p",`Медиана пика стаков ${fmt(s.medianPeak)} (n=${s.peaks}) · Смещение X от старта Scorch (n=${s.lineup.samples}) · медиана ${fmt(s.lineup.median)} с · медиана модуля ${fmt(s.lineup.medianAbsolute)} с`);
    const details = add(card,"details");
    add(details,"summary","Все записи · прочерк означает отсутствие данных");
    const table = add(add(details,"div"),"table");
    const head = add(table,"tr");
    for (const title of ["№","Поле","Статус","Время, с","Полный, с","×10, с","Bear, с","Пик","X, с","Δ мёда"]) add(head,"th",title);
    for (const r of rows) {
      const row = add(table,"tr");
      for (const value of [r.id,r.field,labels[r.status],r.seconds,r.fullSeconds,r.precision10Seconds,r.bearSeconds,r.stackPeak,r.xOffset,r.honeyDelta]) add(row,"td",fmt(value));
    }
  }
}
files.onchange = async () => {
  files.disabled = field.disabled = save.disabled = true;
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
  field.disabled = save.disabled = !sessions.length;
  files.disabled = false;
  render();
};
field.onchange = render;
save.onclick = () => {
  const a = document.createElement("a");
  const json = JSON.stringify({field:field.value || null,sessions:report},null,2);
  a.href = URL.createObjectURL(new Blob([json],{type:"application/json"}));
  a.download = "scorch-report.json";
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href),1000);
};
