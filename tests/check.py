"""Play the tooltip lifecycle against a small Lua 5.1 client model."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import re, sys, runpy

root = Path(__file__).resolve().parents[1]
LIBS = ("Libs/BayzUILook/Look.lua", "Libs/BayzUISettings/Settings.lua")
def load_addon(vm, scripts):
    ns=vm.table()
    vm.globals().N=ns
    for lib in LIBS:
        vm.execute((root/lib).read_text(encoding="utf-8-sig"),"BayzUI-Tooltip",ns,name="@"+lib)
    for file in scripts:
        vm.execute((root/file).read_text(encoding="utf-8-sig"),"BayzUI-Tooltip",ns,name="@"+file)
    return ns

def extra_checks(scripts):
    for test in ('fit_width','companion_label','cursor_options','market_scope','refill_layout','edge_cases','actors','corpse_cursor','pet_cursor','native_tracking','skin_return','item_probe','unit_probe','hover_only','hover_units','hover_facts','hover_options','map_pins', 'scene_transition', 'unit_scenes', 'item_scenes', 'combat_units', 'unit_packets', 'native_unit_skin', 'equipped_identity', 'bag_cursor', 'skill_cursor', 'cursor_tracking', 'ownership', 'filter_ui', 'feature_settings', 'special_preferences', 'attachments', 'wardrobe', 'dungeon_npc', 'pet_layout', 'bar_style', 'context', 'paint_stability', 'event_routing', 'item_updates', 'avoid_windows', 'avoid_compare', 'swap_slots','unit_extra','settings_extra','item_extra','experience','revisit','bag_sections','chat_links','first_fill','pinned_link','side_gap','shift_refill','native_unit_meter','disenchant','merchant_flash','long_text'):
        for client in (("normal","standalone","minimal") if test in ("filter_ui","settings_extra") else ("normal",)):
            vm=LuaRuntime(unpack_returned_tuples=True)
            vm.globals().mode=client
            vm.execute((root/"tests/client.lua").read_text(encoding="utf-8-sig"))
            load_addon(vm, scripts)
            for case in ("fixture",test):
                vm.execute((root/"tests"/(case+".lua")).read_text(encoding="utf-8-sig"),name="@tests/"+case+".lua")
            vm.execute("assert(BayzUI_Tooltip.metrics.errors==0,N.lastError);assert(checkCount>0)")
            print(test,client,vm.globals().report or vm.globals().paintReport or vm.globals().avoidReport or vm.globals().unitExtraReport)

def run():
    runpy.run_path(str(root/'tests/contracts.py'))['bindings']()
    manifest = (root/"BayzUI-Tooltip.toc").read_text(encoding="utf-8-sig")
    all_scripts = [s.strip().replace("\\","/") for s in manifest.splitlines() if s.strip().endswith(".lua")]
    assert all_scripts and all(s.startswith(("Libs/","Next/")) for s in all_scripts), all_scripts
    scripts = [s for s in all_scripts if s.startswith("Next/")]
    assert scripts and len(set(scripts)) == len(scripts)
    for s in scripts:
        src=(root/s).read_text(encoding="utf-8-sig")
        assert not re.search(r"SetScale\s*\(|SetPadding\s*\(|hoverDelay|[●○•]", src), s
    for client in ("normal","standalone","minimal"):
        vm = LuaRuntime(unpack_returned_tuples=True)
        vm.globals().mode=client
        vm.execute((root/"tests/client.lua").read_text(encoding="utf-8-sig"))
        load_addon(vm, scripts)
        vm.execute((root/"tests/replay.lua").read_text(encoding="utf-8-sig"),name="@tests/replay.lua")
        print(client, vm.globals().report)
        if client=="standalone":
            vm.execute((root/"tests/stability.lua").read_text(encoding="utf-8-sig"),name="@tests/stability.lua")
            print(vm.globals().report)
    extra_checks(scripts)
if __name__ == "__main__":
    run()
