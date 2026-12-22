const test = require("node:test");
const assert = require("node:assert/strict");
const {parse,summarize} = require("./analytics.js");
const star = {complete:true,seconds:10,fullSeconds:10,precision10Seconds:0,honeyDelta:-10,xOffset:-2,stackPeak:149};
const analyze = (stars,current) => summarize(parse({version:1,stars,current}));

test("time-weighted coverage and signed offsets", () => {
  const s = analyze([star,{...star,seconds:90,fullSeconds:0,precision10Seconds:90,xOffset:2,honeyDelta:30}]);
  assert.equal(s.full.percent,10);
  assert.equal(s.precision.percent,90);
  assert.equal(s.honeyDelta,20);
  assert.equal(s.medianSeconds,50);
  assert.deepEqual(s.lineup,{samples:2,median:0,medianAbsolute:2});
});

test("current, partial, gapped and invalid records stay out of totals", () => {
  const s = analyze([star,{...star,partialStart:true},{...star,gaps:1},{...star,complete:false},null,{...star,seconds:0}],star);
  assert.equal(s.total,7);
  assert.equal(s.complete,1);
  assert.equal(s.seconds,10);
});

test("missing metrics do not become zero or use replica estimates", () => {
  const s = analyze([{complete:true,seconds:5,fullSeconds:6,bearSeconds:-1,peak:6000,studioHeatMin:50},star]);
  assert.equal(s.full.observed,10);
  assert.equal(s.bear.percent,null);
  assert.equal(s.honeyDelta,null);
  assert.equal(s.medianPeak,149);
  assert.equal(s.peaks,1);
  assert.equal(s.lineup.samples,1);
});

test("empty Luau tables and malformed exports", () => {
  assert.equal(analyze({}).medianSeconds,null);
  assert.equal(analyze([]).full.percent,null);
  assert.throws(() => parse({version:2,stars:[]}));
  assert.throws(() => analyze({unexpected:1}));
});

test("X-Flame offsets must fall inside the sampler window", () => {
  const rows = parse({version:1,stars:[-13,-12,0,10,11].map(xOffset=>({...star,xOffset}))});
  assert.deepEqual(rows.map(row=>row.xOffset),[null,-12,0,10,null]);
  assert.equal(summarize(rows).lineup.samples,3);
});

test("3+ mark coverage weights only seconds with known geometry", () => {
  const rows = [
    {...star,markSeconds:[1,1,1,1]},
    {...star,markSeconds:[0,0,0,6]},
    {...star,markSeconds:[0,0,0,0]},
    {...star,gaps:1,markSeconds:[0,0,0,7]},
    star
  ];
  assert.deepEqual(analyze(rows).marks3Plus,{observed:10,active:7,percent:70});
  assert.equal(analyze([{...star,markSeconds:[10,0,0,0]}]).marks3Plus.percent,0);
  assert.equal(analyze([{...star,seconds:0.3,markSeconds:[0.1,0.2,0,0]}]).marks3Plus.percent,0);
});

test("unobserved, malformed and impossible mark buckets leave metrics unknown", () => {
  const cases = [undefined,null,{},[],[0,0,0,0],[1,2,3],[1,2,3,4,0],
    [0,0,0,-1],[0,0,null,1],[0,"1",0,1],[0,0,Infinity,1],[0,0,0,11]];
  const rows = parse({version:1,stars:cases.map(markSeconds=>({...star,markSeconds}))});
  for (const r of rows) {
    assert.equal(r.markObservedSeconds,null);
    assert.equal(r.mark3PlusSeconds,null);
    assert.equal(r.mark3PlusPercent,null);
  }
  assert.equal(summarize(rows).marks3Plus.percent,null);
});

test("time to ×150 counts observed zero, ignores heat, estimates, gaps and invalid times", () => {
  const base = {...star,stackPeak:180};
  const rows = [0,10,11,null,-1,"3"].map(toX150 => ({...base,toX150}));
  rows.push({...base,peak:6000,to6000:3,studioHeatMin:6025,toX151:4},
    {...base,toX150:2,partialStart:true},{...base,toX150:3,gaps:1});
  assert.deepEqual(analyze(rows,{...base,toX150:1}).toX150,{samples:2,median:5});
  assert.deepEqual(analyze([base]).toX150,{samples:0,median:null});
});
