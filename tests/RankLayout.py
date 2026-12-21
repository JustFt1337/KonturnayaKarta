from pathlib import Path
s=Path("release").read_text(encoding="utf8")
def section(a,b):
 i=s.index(a)
 return s[i:s.index(b,i)]
print('local V,E,state={},{},{} local ReplicatedStorage=game:GetService("ReplicatedStorage")')
print(section("local manifest = {}\nlocal function register(kind, name, uri)","-- BEGIN TOKEN CATALOG"))
print(section("-- BEGIN TOKEN CATALOG","for n,id in fieldImages"))
print(section("local function saveEdit(api)","local function model(api, rows)"))
print(section("function E.rankList(","local namesByKind ="))
print(section("local function panel(w, p, x, y, a, h)","local function header(w, p, name, x, y, a)"))
print(section("function V.page(api, w, v, f)","return V\n"))
print(Path("tests/RankLayout.luau").read_text(encoding="utf-8-sig"))
