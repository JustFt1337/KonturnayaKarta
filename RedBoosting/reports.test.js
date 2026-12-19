const test = require("node:test");
const assert = require("node:assert/strict");
const {series,scale,csv} = require("./reports.js");
const {parse} = require("./analytics.js");
const star = {complete:true,id:1,seconds:20,fullSeconds:5,xOffset:-4.1};
const rows = parse({version:1,stars:[star,{...star,fullSeconds:0,xOffset:0},
  {...star,fullSeconds:null,xOffset:null},{...star,gaps:1,xOffset:99}]});

test("series preserves missing values and zero, skips gaps", () => {
  assert.deepEqual(series(rows,"fullSeconds").map(p=>p.value),[25,0,null]);
  assert.deepEqual(series(rows,"xOffset").map(p=>p.value),[-4.1,0,null]);
});
test("shared symmetric scale ignores excluded stars", () => {
  assert.equal(scale([{rows}],"xOffset"),5);
  assert.equal(scale([{rows},{rows:[{...rows[0],xOffset:8}]}],"xOffset"),8);
  assert.equal(scale([],"xOffset"),1);
  assert.equal(scale([],"stackPeak"),250);
});
test("CSV escapes imported strings and preserves signed numbers and gaps", () => {
  const text = csv([{name:'=a,"b"',rows:rows.map(r=>({...r,field:" +1"}))}]);
  assert.ok(text.startsWith("\uFEFFsession,id,field,"));
  assert.ok(text.includes(`"'=a,""b""",1,"' +1","complete",20,5,,,,-4.1,`));
  assert.match(text,/"gap"/);
  assert.equal(text.trimEnd().split("\r\n").length,5);
});
