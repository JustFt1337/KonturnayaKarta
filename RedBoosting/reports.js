"use strict";

const Reports = (() => {
  const metrics = {
    fullSeconds: "Полный рюкзак, %",
    precision10Seconds: "Precision ×10, %",
    bearSeconds: "Bear, %",
    mark3PlusPercent: "3+ Precise Marks, %",
    toX150: "Время до ×150, с",
    stackPeak: "Пик стаков",
    xOffset: "Смещение X, с"
  };

  function series(rows, key) {
    return rows.filter(r => r.status === "complete").map(r => {
      const raw = r[key];
      const value = raw == null ? null : key.endsWith("Seconds") ? raw / r.seconds * 100 : raw;
      return {id:r.id, field:r.field, value};
    });
  }

  // Use one scale for every file in the comparison.
  function scale(sessions, key) {
    if (key === "stackPeak") return 250;
    if (key !== "xOffset" && key !== "toX150") return 100;
    let limit = 1;
    for (const session of sessions) {
      for (const point of series(session.rows,key)) {
        if (point.value != null) limit = Math.max(limit, Math.abs(point.value));
      }
    }
    return Math.ceil(limit);
  }

  function cell(value) {
    if (value == null) return "";
    if (typeof value === "number") return String(value);
    // Keep imported text literal in spreadsheets, including leading controls.
    const safe = /^[\s\u0000-\u001f]*[=+@-]|^[\t\r\n]/u.test(value) ? "'"+value : value;
    return '"' + safe.replaceAll('"','""') + '"';
  }

  function csv(sessions) {
    const keys = ["id","field","status","seconds","fullSeconds","precision10Seconds",
      "bearSeconds","stackPeak","xOffset","honeyDelta","markObservedSeconds",
      "mark3PlusSeconds","mark3PlusPercent","toX150"];
    const lines = [["session",...keys].join(",")];
    for (const {name,rows} of sessions) {
      for (const row of rows) lines.push([name,...keys.map(k => row[k])].map(cell).join(","));
    }
    return "\uFEFF"+lines.join("\r\n")+"\r\n";
  }
  return {metrics,series,scale,csv};
})();
if (typeof module !== "undefined") module.exports = Reports;
