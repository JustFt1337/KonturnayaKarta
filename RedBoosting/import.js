"use strict";

// One local selection of Scorch exports and MAIN report packets.
const ScorchImport = (() => {
  const kinds = new Set(["start","interval","recovered","stop","unload","disconnect"]);
  const validId = id => Number.isSafeInteger(id) && id > 0;

  function readPacket(Scorch,data) {
    const {meta,run,kind,at,stars} = data;
    if (meta?.source !== "MAIN" || meta.build !== 7 || !kinds.has(kind) ||
        typeof run !== "string" || !/^[a-f0-9]{32}$/.test(run) ||
        !Number.isSafeInteger(at) || at < 0 || !Array.isArray(stars) ||
        "version" in data || "current" in data) {
      throw Error("Ожидается отчёт Farm MAIN build 7 с массивом stars");
    }
    const active = meta.activeStar;
    if (active !== undefined && (!validId(active) || !stars.some(r => r?.id === active))) {
      throw Error("Текущая звезда MAIN не найдена в stars");
    }
    // Validate the entire packet before modifying an existing session.
    return stars.map(star => {
      if (!validId(star?.id)) throw Error("У звезды MAIN отсутствует корректный id");
      const live = star.id === active;
      const [row] = Scorch.parse(live
        ? {version:1,stars:[],current:star}
        : {version:1,stars:[star]});
      return {at,row};
    });
  }

  function prefer(next,old) {
    if (!old) return true;
    const final = next.row.status !== "current";
    if (final !== (old.row.status !== "current")) return final;
    if (next.at !== old.at) return next.at > old.at;
    // Packets can share a Unix second. Resolve ties without relying on file order.
    if (next.row.seconds !== old.row.seconds) return (next.row.seconds ?? -1) > (old.row.seconds ?? -1);
    return JSON.stringify(next.row) > JSON.stringify(old.row);
  }

  function create(Scorch) {
    const plain = [];
    const runs = new Map();
    function add(name,data) {
      if (!data || typeof data !== "object" || Array.isArray(data)) {
        throw Error("Ожидается Scorch JSON версии 1 или отчёт Farm MAIN build 7");
      }
      if ("version" in data) {
        if ("run" in data || "kind" in data || data.meta?.source !== undefined || data.meta?.build !== undefined) {
          throw Error("Смешаны форматы Scorch и Farm MAIN");
        }
        plain.push({name,rows:Scorch.parse(data)});
        return;
      }
      const rows = readPacket(Scorch,data);
      const byId = runs.get(data.run) ?? new Map();
      for (const entry of rows) {
        const id = entry.row.id;
        if (prefer(entry,byId.get(id))) byId.set(id,entry);
      }
      runs.set(data.run,byId);
    }

    function sessions() {
      const result = plain.map(({name,rows}) => ({name,rows:rows.map(r => ({...r}))}));
      // Stable anonymous names even when the file picker returns a different order.
      for (const [i,run] of [...runs.keys()].sort().entries()) {
        const rows = [...runs.get(run).values()].map(({row}) => ({...row})).sort((a,b) => a.id-b.id);
        result.push({name:"Замер MAIN №"+(i+1),rows});
      }
      return result;
    }
    return {add,sessions};
  }
  return {create};
})();
if (typeof module !== "undefined") module.exports = ScorchImport;
