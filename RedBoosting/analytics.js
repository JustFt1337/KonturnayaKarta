"use strict";

// Shared by the local file viewer and Node tests. No game or network dependencies.
const Scorch = (() => {
  const numeric = Number.isFinite;
  const sum = values => values.reduce((a,b) => a+b, 0);

  function median(values) {
    if (!values.length) return null;
    const sorted = [...values].sort((a,b) => a-b);
    const i = Math.floor(sorted.length/2);
    return sorted.length % 2 ? sorted[i] : (sorted[i-1]+sorted[i])/2;
  }

  function normalize(record, live) {
    const r = record ?? {};
    const seconds = numeric(r.seconds) && r.seconds >= 0 ? r.seconds : null;
    const duration = v => numeric(v) && v >= 0 && seconds !== null && v <= seconds ? v : null;
    // The four buckets cover 0, 1, 2 and 3+ geometric overlaps. The sampler
    // skips unknown geometry, so their sum can be shorter than the star.
    const marks = r.markSeconds;
    const observed = Array.isArray(marks) && marks.length === 4 &&
      marks.every(v => numeric(v) && v >= 0) ? sum(marks) : null;
    // Buckets and elapsed time are accumulated separately in the client.
    const known = seconds > 0 && observed > 0 && observed <= seconds * (1 + 1e-9);
    let status = "complete";
    if (live) status = "current";
    else if (!seconds) status = "invalid";
    else if (r.gaps !== undefined && r.gaps !== 0) status = "gap";
    else if (r.complete !== true || r.partialStart || (r.reason && r.reason !== "ended")) status = "partial";
    return {
      id: Number.isSafeInteger(r.id) ? r.id : null,
      field: typeof r.field === "string" && r.field.trim() ? r.field : null,
      status, seconds,
      fullSeconds: duration(r.fullSeconds),
      precision10Seconds: duration(r.precision10Seconds),
      bearSeconds: duration(r.bearSeconds),
      markObservedSeconds: known ? observed : null,
      mark3PlusSeconds: known ? marks[3] : null,
      mark3PlusPercent: known ? marks[3] / observed * 100 : null,
      stackPeak: Number.isInteger(r.stackPeak) && r.stackPeak >= 1 && r.stackPeak <= 250 ? r.stackPeak : null,
      toX150: duration(r.toX150),
      xOffset: numeric(r.xOffset) && r.xOffset >= -12 && seconds !== null && r.xOffset <= seconds ? r.xOffset : null,
      honeyDelta: numeric(r.honeyDelta) ? r.honeyDelta : null
    };
  }

  function parse(data) {
    if (data?.version !== 1) throw Error("Ожидается Scorch JSON версии 1");
    // Empty Luau tables can serialize as {}.
    const stars = data.stars;
    const empty = stars && typeof stars === "object" && !Object.keys(stars).length;
    if (!Array.isArray(stars) && !empty) throw Error("Отсутствует массив stars");
    const rows = empty ? [] : stars.map(r => normalize(r,false));
    if (data.current != null) rows.push(normalize(data.current,true));
    return rows;
  }

  function summarize(rows) {
    const complete = rows.filter(r => r.status === "complete");
    const seconds = sum(complete.map(r => r.seconds));
    function coverage(key, durationKey = "seconds") {
      const known = complete.filter(r => numeric(r[key]) && numeric(r[durationKey]));
      const observed = sum(known.map(r => r[durationKey]));
      const active = sum(known.map(r => r[key]));
      return {observed, active, percent: observed ? active/observed*100 : null};
    }
    const offsets = complete.map(r => r.xOffset).filter(numeric);
    const peaks = complete.map(r => r.stackPeak).filter(numeric);
    const times = complete.map(r => r.toX150).filter(numeric);
    return {
      total: rows.length, complete: complete.length, seconds,
      full: coverage("fullSeconds"), precision: coverage("precision10Seconds"), bear: coverage("bearSeconds"),
      marks3Plus: coverage("mark3PlusSeconds","markObservedSeconds"),
      toX150: {samples: times.length, median: median(times)},
      medianSeconds: median(complete.map(r => r.seconds)),
      medianPeak: median(peaks), peaks: peaks.length,
      lineup: {samples: offsets.length, median: median(offsets), medianAbsolute: median(offsets.map(Math.abs))},
      honeyDelta: seconds && complete.every(r => numeric(r.honeyDelta))
        ? sum(complete.map(r => r.honeyDelta)) : null
    };
  }
  return {parse,summarize};
})();
if (typeof module !== "undefined") module.exports = Scorch;
