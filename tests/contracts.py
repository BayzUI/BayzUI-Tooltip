"""Execute an individual pre-existing regression by name on a fresh reader instance."""
from pathlib import Path
import re
from xml.etree import ElementTree as xml

ROOT = Path(__file__).resolve().parents[1]
PATHS = [p.strip().replace("\\", "/") for p in (ROOT/"BayzUI-Tooltip.toc").read_text(encoding="utf-8-sig").splitlines()
         if p.strip() and not p.strip().startswith("#") and p.strip().replace("\\", "/").startswith("Next/")]

def bindings():
    rows = list(xml.parse(ROOT/"Bindings.xml").getroot())
    headers = [row.get("header") for row in rows if row.get("header")]
    assert headers == ["BAYZUIREADER"] and rows[0].get("header") == headers[0], headers
    assert [row.get("name") for row in rows] == ["BAYZUIREADDETAIL","BAYZUIREADOPTIONS"]
    assert all(row.get("category")=="ADDONS" and row.text.strip() for row in rows)
    return rows

def build(rt):
    def source(name):
        return (ROOT/name).read_text(encoding="utf-8-sig")
    paths=list(PATHS)
    assert paths and paths[0]=="Next/Session.lua" and paths[-1]=="Next/Driver.lua"
    assert len(paths)==len(set(paths)) and set(paths)=={p.relative_to(ROOT).as_posix() for p in (ROOT/"Next").glob("*.lua")}
    libs=[("Libs/BayzUILook/Look.lua",source("Libs/BayzUILook/Look.lua")),
          ("Libs/BayzUISettings/Settings.lua",source("Libs/BayzUISettings/Settings.lua"))]
    lua=libs+[(name,source(name)) for name in paths]
    setup=source("tests/client.lua")
    support=source("tests/fixture.lua")
    cases=source("tests/conditions.lua")
    def run(name):
        vm=rt.lua()
        vm.globals().mode="normal"
        vm.execute(setup,name="@tests/client.lua")
        ns=vm.table()
        vm.globals().N=ns
        for file,src in lua:
            vm.execute(src,"BayzUI-Tooltip",ns,name="@"+file)
        vm.execute(support,name="@tests/fixture.lua")
        vm.execute(cases,name="@tests/conditions.lua")
        assert len(re.findall(r"^function cases\."+re.escape(name)+r"\(",cases,re.M))==1,name
        action=vm.globals().cases[name]
        assert action is not None,name
        action()
        vm.execute("assert(BayzUI_Tooltip.metrics.errors==0,N.lastError); assert(checkCount>0,'missing checks')")
        if name=="test_tooltip_whole_addon_load":
            for row in bindings():
                vm.execute(row.text)
            vm.execute("assert(BayzUIFullReadout and BayzUIReadoutPreferences:IsShown())")
        return []
    return run
