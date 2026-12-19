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
