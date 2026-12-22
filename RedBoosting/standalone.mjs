// Build the same file-local viewer with no sibling files or external requests.
import {readFileSync,writeFileSync} from "node:fs";
import {createHash} from "node:crypto";

const output = process.argv[2];
if (!output || !/\.html$/i.test(output)) throw Error("Usage: node RedBoosting/standalone.mjs <new-output.html>");
const read = file=>readFileSync(new URL(file,import.meta.url),"utf8").replace(/\r\n?/g,"\n");
const allowed = [];
let html = read("index.html").replace(/<script src="([\w.-]+\.js)"><\/script>/g,(_,name)=>{
  const source = read(name);
  if (/<\/script/i.test(source)) throw Error("Cannot inline "+name);
  allowed.push("'sha256-"+createHash("sha256").update(source).digest("base64")+"'");
  return "<script>"+source+"</script>";
});
if (!allowed.length || html.includes("<script src") || !html.includes("script-src 'self'")) {
  throw Error("Unexpected viewer structure");
}
html = html.replace("script-src 'self'","script-src "+allowed.join(" "));
writeFileSync(output,html,{flag:"wx"});
