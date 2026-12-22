"use strict";

// Retrospective checks for completed stars. Aggregates cannot reconstruct frame order.
const ScorchReview = (() => {
  const limits = Object.freeze({bag:5, marks:50, x:2, growth:50});
  const checks = [
    {key:"bag", title:"Полный рюкзак", advice:"Проверь, успеваешь ли освободить рюкзак до следующей серии сбора.",
     value:r => r.fullSeconds == null ? null : 100 * r.fullSeconds / r.seconds,
     flag:(n,t,r) => r.fullSeconds >= 2 && n >= t.bag},
    {key:"marks", title:"Позиция в марках", advice:"Сравни позиции в поле и время на пересечении трёх марок.",
     value:r => r.markObservedSeconds >= 0.8*r.seconds ? r.mark3PlusPercent : null,
     flag:(n,t) => n < t.marks},
    {key:"x", title:"Старт X-Flame", advice:"Перед следующей звездой сравни заряды X-Flame и Scorch.",
     value:r => r.xOffset,
     flag:(n,t) => Math.abs(n) > t.x},
    {key:"growth", title:"Разгон до ×150", advice:"Сравни расположение огней в начале этой звезды с более быстрым разгоном на том же поле.",
     value:r => r.toX150 == null ? null : 100 * r.toX150 / r.seconds,
     flag:(n,t) => n > t.growth},
  ];
  const byKey = Object.fromEntries(checks.map(check=>[check.key,check]));

  function analyze(rows, thresholds = limits) {
    for (const key of Object.keys(limits)) {
      const n = thresholds[key];
      if (!Number.isFinite(n) || n < 0 || (key !== "x" && n > 100)) throw new Error("Проверьте пороги подсказок");
    }
    const totals = checks.map(({key})=>({key,observed:0,flagged:0}));
    const stars = [];
    rows.forEach((row,index)=>{
      if (row.status !== "complete") return;
      const flags = [], unknown = [];
      checks.forEach(({key,value,flag},i)=>{
        const metric = value(row);
        if (!Number.isFinite(metric)) { unknown.push(key); return; }
        totals[i].observed++;
        if (flag(metric,thresholds,row)) {
          totals[i].flagged++;
          flags.push(key);
        }
      });
      // Keep the row index even when different input records have the same visible id.
      stars.push({index,flags,unknown});
    });
    return {version:1,thresholds:{...thresholds},totals,stars};
  }

  function detail(key, r, fmt) {
    switch (key) {
      case "bag": return `Полный рюкзак суммарно ${fmt(r.fullSeconds)} из ${fmt(r.seconds)} с`;
      case "marks": return `В 3+ марках ${fmt(r.mark3PlusSeconds)} из ${fmt(r.markObservedSeconds)} с наблюдения`;
      case "x": return r.xOffset > 0
        ? `X-Flame замечен через ${fmt(r.xOffset)} с после старта`
        : `X-Flame замечен за ${fmt(-r.xOffset)} с до старта`;
      case "growth": return `×150 впервые замечено через ${fmt(r.toX150)} из ${fmt(r.seconds)} с`;
    }
  }
  return {limits,byKey,analyze,detail};
})();
if (typeof module !== "undefined") module.exports = ScorchReview;
