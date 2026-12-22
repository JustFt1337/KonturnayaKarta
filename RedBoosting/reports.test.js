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

test("marks use observed seconds and ×150 stays on a seconds scale in chart and CSV", () => {
  const data = parse({version:1,stars:[
    {...star,markSeconds:[3,0,0,1],toX150:2.4},
    {...star,markSeconds:[2,0,0,0],toX150:0},
    {...star,markSeconds:[0,0,0,0],to6000:8},
    {...star,complete:false,toX150:19}
  ]});
  const sessions = [{name:"a",rows:data}];
  assert.deepEqual(series(data,"mark3PlusPercent").map(p=>p.value),[25,0,null]);
  assert.deepEqual(series(data,"toX150").map(p=>p.value),[2.4,0,null]);
  assert.equal(scale(sessions,"mark3PlusPercent"),100);
  assert.equal(scale(sessions,"toX150"),3);
  const columns = csv(sessions).trimEnd().split("\r\n").map(line=>line.split(",").slice(-4));
  assert.deepEqual(columns,[
    ["markObservedSeconds","mark3PlusSeconds","mark3PlusPercent","toX150"],
    ["4","1","25","2.4"],["2","0","0","0"],["","","",""],["","","","19"]
  ]);
});
