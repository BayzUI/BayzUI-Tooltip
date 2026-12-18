"""Run interactions that cross addon boundaries. Takes the existing project root as input."""
from pathlib import Path
import importlib.util,sys,zipfile
from types import SimpleNamespace
from lupa.lua51 import LuaRuntime
base=Path(sys.argv[1])
root=Path(__file__).resolve().parents[1]
tests=base/'tools'/'addon_tests'
def load(name):
    spec=importlib.util.spec_from_file_location(name,tests/'suites'/(name+'.py'))
    mod=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod
helper=load("tooltip_core")
up=helper._updater()
errors=[]
for p in sorted((root/'Next').glob("*.lua")):
    src=p.read_text(encoding='utf-8')
    for find in (up.lua_rule_problems,up.lua_global_problems):
        for ln,note in find(src): errors.append(f'{p.name}:{ln} {note}')
    raw=p.read_bytes()
    if b"\r" in raw: assert raw.count(b"\n")==raw.count(b"\r\n")
print("rules",errors)
ub=load("utilitybar")
vm=ub._start(SimpleNamespace(lua=lambda:LuaRuntime(unpack_returned_tuples=True)))
vm.execute("""
BayzUI_Tooltip={immediateHover=true,ShowDelay=function()return 0 end}
for _,pair in ipairs({{"item:13446","SetItemByID:13446"},{"slot:13","SetInventoryItem:13"},{"spell:임프 소환","SetSpellByID:688"}}) do
    local b=BTN(pair[1])
    TIP={}
    ENTER(b)
    local first=table.concat(TIP,",")
    assert(first:find(pair[2],1,true) and first:find("Show",1,true),pair[1].." "..first)
    LEAVE(b)
    ADVANCE(1.3)
    local _,n=table.concat(TIP,","):gsub("Show","")
    assert(n==1,"duplicate "..pair[1])
end
""")
assert not ub._problems(vm),ub._problems(vm)
print("utility hover + cancellation OK")
assert not errors,errors
