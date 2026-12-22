const test = require("node:test");
const assert = require("node:assert/strict");
const Scorch = require("./analytics.js");
const ScorchImport = require("./import.js");

const star = {id:1,field:"Pepper Patch",seconds:20,complete:true,reason:"ended",
  fullSeconds:3,precision10Seconds:18,markSeconds:[1,2,3,4],toX150:7,stackPeak:170,honeyDelta:20};
const packet = (stars,patch={}) => ({
  run:"a".repeat(32),kind:"interval",at:1800000000,stars,rows:[],events:[],
  meta:{source:"MAIN",build:7},...patch
});
const active = (seconds,at) => packet([{id:1,seconds}],{
  at,kind:"recovered",meta:{source:"MAIN",build:7,activeStar:1}
});
function load(packets) {
  const batch = ScorchImport.create(Scorch);
  for (const data of packets) batch.add("private-file.json",data);
  return batch.sessions();
}

test("Scorch v1 keeps file names, array order and current even alongside MAIN", () => {
  const batch = ScorchImport.create(Scorch);
  const original = {version:1,stars:[{...star,id:3},null,star],current:star};
  batch.add("one.json",original);
  batch.add("private-file.json",packet([star]));
  batch.add("two.json",{version:1,stars:{}});
  assert.deepEqual(batch.sessions(),[
    {name:"one.json",rows:Scorch.parse(original)},
    {name:"two.json",rows:[]},
    {name:"Замер MAIN №1",rows:Scorch.parse({version:1,stars:[star]})}
  ]);
});

test("MAIN groups by run and id, sorts stars and resolves repeats in either order", () => {
  const second = {...star,id:2,honeyDelta:70};
  const other = {...star,field:"Rose Field"};
  const packets = [
    packet([other],{run:"b".repeat(32),kind:"stop"}),
    active(9,1800000099),
    packet([second,star,star]),
    packet([second],{kind:"disconnect"}),
    packet([],{kind:"start"})
  ];
  const expected = [
    {name:"Замер MAIN №1",rows:Scorch.parse({version:1,stars:[star,second]})},
    {name:"Замер MAIN №2",rows:Scorch.parse({version:1,stars:[other]})}
  ];
  assert.deepEqual(load(packets),expected);
  assert.deepEqual(load(packets.reverse()),expected);
  assert.equal(Scorch.summarize(expected[0].rows).honeyDelta,90);
});

test("MAIN activeStar is current, the latest snapshot wins and a closed partial supersedes it", () => {
  const packets = [active(4,20),active(5,20),active(2,10)];
  const [session] = load(packets);
  assert.deepEqual(load(packets.reverse()),[session]);
  assert.deepEqual(session.rows,Scorch.parse({version:1,stars:[],current:{id:1,seconds:5}}));
  assert.equal(Scorch.summarize(session.rows).complete,0);
  const final = packet([{id:1,seconds:5,complete:false,reason:"stopped"}],{at:19,kind:"unload"});
  const [closed] = load([final,...packets]);
  assert.equal(closed.rows[0].status,"partial");
  assert.equal(closed.rows.length,1);
});

test("an interval can contain both finished stars and a current star repeated in the next packet", () => {
  const live = {id:3,seconds:0,field:"Pepper Patch"};
  const closed = [star,{...star,id:2}];
  const interval = packet([...closed,live],{meta:{source:"MAIN",build:7,activeStar:3}});
  const [first] = load([interval]);
  assert.deepEqual(first.rows,Scorch.parse({version:1,stars:closed,current:live}));
  const end = packet([{...star,id:3}],{kind:"disconnect",at:1800000001});
  const [merged] = load([end,interval,end]);
  const summary = Scorch.summarize(merged.rows);
  assert.equal(summary.total,3);
  assert.equal(summary.complete,3);
  assert.equal(summary.honeyDelta,60);
});

test("MAIN retains only normalized rows and anonymous names, without mutating input", () => {
  const data = packet([{...star,start:232,honeyStart:345,unknownExample:"private",bins:[[0,1000,7]]}]);
  data.meta.precise = {targetList:["private"]};
  data.report_id = "private";
  data.rows = [["private"]];
  data.events = [["private"]];
  const before = structuredClone(data);
  const batch = ScorchImport.create(Scorch);
  batch.add("private.json",data);
  const expected = [{name:"Замер MAIN №1",rows:Scorch.parse({version:1,stars:[star]})}];
  assert.deepEqual(batch.sessions(),expected);
  assert.deepEqual(data,before);
  data.stars[0].seconds = 200;
  batch.sessions()[0].rows[0].seconds = 300;
  assert.deepEqual(batch.sessions(),expected);
});

test("malformed and mixed packets fail atomically without exposing file or payload", () => {
  const batch = ScorchImport.create(Scorch);
  batch.add("private.json",packet([star]));
  const before = batch.sessions();
  for (const data of [
    null,[],{version:2,stars:[]},{version:1,stars:42},{stars:[]},{sessions:[]},
    packet([],{version:1}),packet([],{current:star}),packet([],{meta:{source:"MAIN",build:6}}),
    packet([],{meta:{source:"private",build:7}}),packet([],{run:"private"}),packet([],{kind:"private"}),
    packet([],{at:NaN}),packet({}),packet([null]),packet([{id:-1}]),packet([{id:1.5}]),
    packet([{...star,id:2},{id:"private"}]),packet([],{meta:{source:"MAIN",build:7,activeStar:1}})
  ]) {
    assert.throws(() => batch.add("private.json",data),error => !error.message.includes("private"));
    assert.deepEqual(batch.sessions(),before);
  }
});
