const test = require("node:test");
const assert = require("node:assert/strict");
const {parse} = require("./analytics.js");
const {analyze,limits,detail} = require("./review.js");
const star = {complete:true,id:1,seconds:40,fullSeconds:2,markSeconds:[8,4,8,12],xOffset:-3,toX150:30};
const rows = stars=>parse({version:1,stars});

test("signals use explicit observed data, preserve input indices and skip unfinished stars",()=>{
  const data = rows([null,star,{...star,gaps:1},{...star,partialStart:true},{...star,complete:false},star]);
  const result = analyze(data);
  assert.deepEqual(result.stars.map(r=>r.index),[1,5]);
  assert.deepEqual(result.stars[0].flags,["bag","marks","x","growth"]);
  assert.ok(result.totals.every(t=>t.observed===2 && t.flagged===2));
  assert.match(detail("x",data[1],String),/3 с до старта/);
  assert.match(detail("x",{xOffset:3.5},String),/3.5 с после старта/);
  assert.match(detail("marks",data[1],String),/12 из 32 с/);
});

test("missing metrics, sparse marks, charge resets and heat do not imply failures",()=>{
  const result = analyze(rows([{seconds:40,complete:true,markSeconds:[30,0,0,1],to6000:27,xResetOffset:4},
    {...star,xOffset:41},{...star,xOffset:-13}]));
  assert.deepEqual(result.stars[0].unknown,["bag","marks","x","growth"]);
  assert.deepEqual(result.stars[0].flags,[]);
  assert.equal(result.totals[2].observed,0);
  assert.deepEqual(analyze(rows([])).stars,[]);
});

test("per-session settings and exact boundaries are repeatable",()=>{
  const data = rows([{...star,fullSeconds:1.999,markSeconds:[16,0,0,16],xOffset:2,toX150:20},
    {...star,seconds:20,fullSeconds:1,markSeconds:[0,0,0,20],xOffset:0,toX150:0}]);
  const neutral = analyze(data);
  assert.ok(neutral.stars.every(s=>!s.flags.length && !s.unknown.length));
  const result = analyze(data,{...limits,x:1,marks:51,growth:49});
  assert.deepEqual(result.stars[0].flags,["marks","x","growth"]);
  assert.deepEqual(result.stars[1].flags,[]);
  assert.deepEqual(analyze(data),neutral);
  for (const patch of [{bag:NaN},{x:-1},{marks:101},{growth:Infinity}]) {
    assert.throws(()=>analyze(data,{...limits,...patch}));
  }
});
