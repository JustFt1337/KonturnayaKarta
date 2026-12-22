const test = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");
const path = require("node:path");

test("viewer keeps valid sessions, filters fields and exports the selected rows", async () => {
  let download;
  class Element {
    children = [];
    style = {};
    value = "";
    textContent = "";
    append(child) { this.children.push(child); }
    add(child) { this.append(child); }
    replaceChildren(...children) { this.children = children; }
    setAttribute() {}
    click() { download = this.href; }
  }
  const elements = {};
  const document = {
    querySelector: key => elements[key] ??= new Element(),
    createElement: () => new Element()
  };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname,"viewer.js"),"utf8"), {
    Reports: require("./reports.js"), Scorch: require("./analytics.js"), document, Option: Element, Blob,
    ScorchReview: require("./review.js"), ScorchImport: require("./import.js"),
    URL: {createObjectURL: blob => blob}, setTimeout() {}
  });
  const file = {name:"a.json",text:async () => JSON.stringify({version:1,stars:[
    {field:"Pepper Patch",complete:true,seconds:40,fullSeconds:8,markSeconds:[2,3,0,5],toX150:4},
    {field:"Rose",complete:false,seconds:1}
  ]})};
  elements["#files"].files = [file,{name:"bad.json",text:async () => "{"},{...file,name:"b.json"}];
  await elements["#files"].onchange();
  assert.match(elements["#errors"].textContent,/bad.json/);
  assert.equal(elements.main.children.length,2);
  elements["#field"].value = "Pepper Patch";
  elements["#field"].onchange();
  elements["#save"].onclick();
  const report = JSON.parse(await download.text());
  assert.equal(report.sessions.length,2);
  assert.equal(report.sessions[0].rows.length,1);
  assert.equal(report.sessions[0].summary.full.percent,20);
  assert.deepEqual(report.sessions[0].review.stars,[{index:0,flags:["bag"],unknown:["marks","x"]}]);
  assert.equal(report.sessions[0].summary.marks3Plus.percent,50);
  assert.deepEqual(report.sessions[0].summary.toX150,{samples:1,median:4});
  const texts = node => [node.textContent,...node.children.flatMap(texts)];
  for (const [key,label,value] of [
    ["mark3PlusPercent","3+ Precise Marks, %","50"],["toX150","Время до ×150, с","4"]
  ]) {
    elements["#metric"].value = key;
    elements["#metric"].onchange();
    const card = elements.main.children[0];
    assert.ok(texts(card).includes(label));
    assert.ok(texts(card).some(t=>t.includes("5 из 10 с")));
    assert.ok(texts(card).some(t=>t.includes("до ×150 4 с (n=1)")));
    assert.ok(texts(card.children.find(n=>n.className === "plot")).includes(value));
  }
  elements["#metric"].value = "xOffset";
  elements["#metric"].onchange();
  elements["#csv"].onclick();
  const csv = await download.text();
  assert.match(csv,/Pepper Patch/);
  assert.doesNotMatch(csv,/Rose/);

  elements["#demo"].onclick();
  assert.equal(elements.main.children.length,1);
  const card = elements.main.children[0];
  const panel = card.children.find(n=>n.className === "review");
  assert.match(texts(panel).join(" "),/Звезда №1/);
  card.children.find(n=>n.className === "checks").children[0].onclick();
  assert.match(texts(panel).join(" "),/Звезда №4/);
  for (const [id,valueAsNumber] of Object.entries({bag:100,marks:0,x:12,growth:100})) {
    elements["#"+id] = {valueAsNumber};
  }
  elements["#settings"].onsubmit({preventDefault(){}});
  elements["#save"].onclick();
  const [sample] = JSON.parse(await download.text()).sessions;
  assert.equal(sample.review.stars.length,6);
  assert.ok(sample.review.stars.every(star=>star.flags.length===0));
  elements["#settings"].onreset();
  elements["#save"].onclick();
  assert.ok(JSON.parse(await download.text()).sessions[0].review.stars[0].flags.includes("bag"));
});
