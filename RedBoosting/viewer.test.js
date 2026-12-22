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
    URL: {createObjectURL: blob => blob}, setTimeout() {}
  });
  const file = {name:"a.json",text:async () => JSON.stringify({version:1,stars:[
    {field:"Pepper Patch",complete:true,seconds:40,fullSeconds:8},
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
  elements["#metric"].value = "xOffset";
  elements["#metric"].onchange();
  elements["#csv"].onclick();
  const csv = await download.text();
  assert.match(csv,/Pepper Patch/);
  assert.doesNotMatch(csv,/Rose/);
});
