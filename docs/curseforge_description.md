<!--
CurseForge Project ID: 1755570
CurseForge title: BayzUI Tooltip - Auction Prices, Inspect & Item Stats
CurseForge slug: bayzui-tooltip
CurseForge categories: Tooltip, Auctions & Economy
CurseForge summary (EN): Modern unified tooltips with live auction prices, 7-day trends, gear score, unit inspect, guild info & alt bag counts.
CurseForge summary (KO): 캐릭터·NPC·아이템·주문·퀘스트 통합 스타일 툴팁, 경매장 시세·7일 추세, 장비 점수·살펴보기, 부캐 보유 수량.
-->
# BayzUI - Tooltip

**English** · [한국어](#한국어)

Clean dark card tooltips for WoW Forever, with extra information on players, NPCs, items, herbs and ore, spells and auras.

![Tooltip examples](https://raw.githubusercontent.com/BayzUI/BayzUI-Tooltip/main/docs/images/ui_en.png)

![Settings window](https://raw.githubusercontent.com/BayzUI/BayzUI-Tooltip/main/docs/images/settings_en.png)

*In-game screenshots with the addon set to English. The game client is Korean, so game text such as zone, item and spell names stays Korean. Character and player names and chat text are blurred.*

## Features

### Card skin
- Dark slate background, angular or default border, top gloss, optional fade-out, health bar with numbers.
- Border colour follows class, NPC reaction, item quality or quest difficulty.
- Optional 3D model of the unit in the tooltip's left margin. Scale 50–200%, opacity, and follow-cursor (6 directions), default or static position.
- Lines added by this addon end with a small grey "BayzUI - Tooltip" tag.

### Players and NPCs
- Players: title, first name and surname, guild, average item level, talent split, mount, movement speed, target of target, party members targeting the unit, PvP rank.
- NPCs: current cast, your threat (%) and tanking, target, alive time and layer, drop and quest tracking, NPC ID.

### Items
- Korean/English names side by side, item sources (dungeon, boss, quest, vendor, craft, world drop), collection status, bag/bank count, max stack, vendor price, saved Auction House price, IDs.
- Sources, collection and counts come as one block under the name; long source lists show “+N more” and open with **Shift**.
- Shops BayzUI users saw in the game show as a “Sold by:” line; recipes show where the recipe itself comes from.
- Reagents show how many recipes use them.
- **Compare with equipped gear without Shift** (option, off by default).
- Tooltips close when the mouse moves quickly out of the game window (option, on by default).
- Tooltips appear after the mouse rests for a moment (option, 0.1 s by default; 0 shows them at once). Sweeping the mouse over bags and bars no longer stutters.
- Hover chat links to see their tooltip without clicking.

### Gathering skill
- Herbs, ore veins and skinnable corpses show the skill they need and your current skill, in difficulty colours.

### Spells and auras
- Who cast a buff or debuff (class colour), spell ID and icon.

### Merchant
- Auto-sell grey junk and auto-repair (hold Shift to skip), Auction House prices collected while you browse, and a full price scan with a progress bar at the top right of the auction window (while the server's 15-minute wait runs it shows the time left and starts by itself when it ends).

## Working with other BayzUI addons
- **BayzUI - Bags** installed: auto-sell and auto-repair are set there; the options here turn grey. The AH price line also shows its change against the 7-day average from the Bags price history.
- **BayzUI - Error Catcher** installed: hiding the Issue Reporter is set there.
- **BayzUI - Best Gear** shows a source block on gear: this addon leaves out its own source lines for that item.
- **BayzUI - Professions** shows "used in" and recipe learned status: this addon leaves out its own lines for that item.

## Gamepad
- With the gamepad UI on, BayzUI windows work with a gamepad: D-pad to move, A (✕) to press, X (□) for right-click, LB/RB to scroll, B (○) to close. A key guide in your pad's button style shows under the window.
- With no game window open, press **View (Back) / Create** to move to the BayzUI frames on screen. Press it again or B to go back.
- To use another button: Key Bindings > AddOns > BayzUI > "Gamepad: move to / leave the BayzUI frames" (with BayzUI-MapFinder installed).

## Record sharing
- Shared by all BayzUI addons and **on by default**: quest NPCs, rare monster sightings, item drops and gathering spots you have seen yourself are shared with other BayzUI users.
- `/bzshare on` / `off`, `/bzshare channel on` / `off`, `/bzshare status`

## Commands
- `/bzt` (`/et`, `/bztip`, `/bayzuitooltip`, `/툴팁`) — open the settings
- `/bzt static` — place the static tooltip position
- `/bzt reset` — restore all defaults
- `/bzt lang auto|ko|en|de|fr|es|ru|cn|tw` — change the language

Languages: English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.

---

## 한국어

WoW Forever용 다크 카드 스타일 툴팁입니다. 플레이어 · NPC · 아이템 · 약초와 광맥 · 주문과 오라에 정보를 더 붙여 줍니다.

![툴팁 예시](https://raw.githubusercontent.com/BayzUI/BayzUI-Tooltip/main/docs/images/ui_ko.png)

![설정창](https://raw.githubusercontent.com/BayzUI/BayzUI-Tooltip/main/docs/images/settings_ko.png)

*실제 게임 화면입니다(WoW Forever, 한국어 클라이언트). 캐릭터 · 다른 플레이어 이름과 채팅 내용은 가렸습니다.*

## 기능

### 카드 스킨
- 다크 슬레이트 배경, 직각/기본 테두리, 위쪽 광택, 서서히 사라지기, 수치가 보이는 체력 바.
- 테두리 색은 직업 · NPC 우호도 · 아이템 품질 · 퀘스트 난이도를 따릅니다.
- 툴팁 왼쪽 여백에 3D 모델 표시(선택). 크기 50~200%, 투명도, 마우스 따라가기(6방향) · 게임 기본 · 고정 위치.
- 이 애드온이 덧붙인 줄 끝에는 작은 회색 "BayzUI - Tooltip" 표시가 붙습니다.

### 플레이어 · NPC
- 플레이어: 칭호, 이름 성, 길드, 평균 아이템 레벨, 특성 배분, 탈것, 이동 속도, 대상의 대상, 이 대상을 선택한 파티원, PvP 계급.
- NPC: 시전 중인 주문, 내 위협 수준(%) · 탱킹, 대상, 생존 시간 · 위상, 드랍 · 퀘스트 수집 추적, NPC ID.

### 아이템
- 한 · 영 이름 병기, 획득처(던전 · 보스 · 퀘스트 · 상인 · 제작 · 월드 드랍), 수집 상태, 가방/은행 보유 수량, 최대 겹침, 상점 판매가, 저장된 경매장 시세, ID.
- 획득처 · 수집 · 보유 줄은 이름 아래 한 묶음으로 나오고, 획득처가 많으면 “외 N곳”으로 줄였다가 **Shift**를 누르면 펼칩니다.
- BayzUI 사용자가 게임에서 확인한 상점은 “판매:” 줄로, 도안에는 도안 자체의 획득처가 나옵니다.
- 재료에는 그 재료를 쓰는 제조법 수를 표시합니다.
- **Shift 없이 착용 장비 비교** (옵션, 기본 꺼짐).
- 마우스를 빠르게 게임 창 밖으로 옮기면 툴팁이 닫힙니다 (옵션, 기본 켬).
- 마우스가 잠깐 머물러야 툴팁이 나옵니다 (옵션, 기본 0.1초, 0이면 바로). 가방·단축바 위로 마우스를 훑어도 끊기지 않습니다.
- 채팅창 링크에 마우스를 올리기만 해도 툴팁 표시.

### 채집 숙련도
- 약초 · 광맥 · 가죽을 벗길 수 있는 시체에 필요한 숙련도와 내 숙련도를 난이도 색으로 표시합니다.

### 주문 · 오라
- 버프 · 디버프를 건 사람(직업 색), 주문 ID, 아이콘.

### 상점
- 회색 잡템 자동 판매 · 자동 수리(Shift를 누르면 건너뜀), 경매장을 둘러볼 때 시세 저장, 경매장 창 오른쪽 위의 진행 막대로 보는 전체 시세 수집(서버의 15분 대기 중에는 남은 시간을 보여 주고 끝나면 바로 수집).

## 다른 BayzUI 애드온과 함께 쓰기
- **BayzUI - Bags**가 있으면 잡템 판매 · 자동 수리는 그쪽에서 설정합니다(이 애드온의 칸은 회색). 경매장 시세 줄에는 BayzUI - Bags 시세 기록의 7일 평균 대비 등락도 붙습니다.
- **BayzUI - Error Catcher**가 있으면 이슈 리포터 숨김은 그쪽에서 설정합니다.
- **BayzUI - Best Gear**가 장비의 획득처 블록을 보여 주면 이 애드온은 그 아이템의 획득처 줄을 생략합니다.
- **BayzUI - Professions**가 재료 사용처 · 도안 배움 상태를 보여 주면 이 애드온은 그 줄을 생략합니다.

## 게임패드
- 게임패드 UI를 켜면 BayzUI 창을 패드로 다룰 수 있습니다. 방향키로 이동, A(✕)로 누르기, X(□)로 오른쪽 클릭, LB/RB로 스크롤, B(○)로 닫기입니다. 창 아래에 연결된 패드 모양으로 키 안내가 나옵니다.
- 블리자드 창이 열려 있지 않을 때 **보기(Back) / Create 버튼**을 누르면 화면의 BayzUI 프레임으로 이동합니다. 다시 누르거나 B를 누르면 돌아갑니다.
- 다른 버튼을 쓰려면: 설정 > 단축키 > 애드온 > BayzUI > "게임패드: BayzUI 창으로 이동/돌아가기" (BayzUI-MapFinder 설치 시)

## 기록 공유
- 모든 BayzUI 애드온이 함께 쓰며 **기본으로 켜져 있습니다**. 직접 확인한 퀘스트 NPC, 희귀 몬스터 목격, 아이템 드롭, 채집 위치를 다른 BayzUI 사용자와 나눕니다.
- `/bzshare on` / `off` (또는 `/공유`), `/bzshare channel on` / `off`, `/bzshare status`

## 명령어
- `/bzt` (`/et`, `/bztip`, `/bayzuitooltip`, `/툴팁`) — 설정창 열기
- `/bzt static` — 고정 위치 조절
- `/bzt reset` — 모든 설정 초기화
- `/bzt lang auto|ko|en|de|fr|es|ru|cn|tw` — 언어 변경

지원 언어: English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.

---

**Support:** If you find this addon useful, you can support its development. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

**후원:** 애드온이 도움이 되셨다면 개발 후원으로 응원해 주세요. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

---

**Data credits:** Most item drop and vendor sources come from **Classic-DB** of the CMaNGOS project ([cmangos/classic-db](https://github.com/cmangos/classic-db), GNU GPL v3). Its license ships with the addon (`LICENSE-DATA.md`).

**데이터 출처:** 아이템 드롭처·판매처 상당수는 CMaNGOS 프로젝트의 **Classic-DB**([cmangos/classic-db](https://github.com/cmangos/classic-db), GNU GPL v3)에서 가져왔습니다. 라이선스 파일(`LICENSE-DATA.md`)을 애드온에 함께 넣었습니다.

---

## Part of the BayzUI Suite (19 Modular Addons)

All **BayzUI** addons share a unified look, combat-safe architecture, gamepad navigation, and optional cross-addon integrations:

| Addon | Focus | Slash |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | Categorized bags & empty bag groups, alt bank viewer, AH price history, gold ledger & quick junk bar for WoW Forever. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | Find BiS & instant gear upgrades for DPS/Tank/Heal with drop sources, crafting, quests, wishlist & 3-color bag arrows. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | Compact party & raid grid for one-click class buffs and instant poison/disease/curse/magic dispels, combat-safe. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | Shared offline database for the BayzUI suite: items, Forever drops, raids, dungeons, quests, recipes & NPC spots. | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | Smart one-button druid shapeshift automatically choosing aquatic, travel, cat, bear or indoor form with zero taint. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D dungeon & raid routes with live in-dungeon position tracking, shortest-path nav, loot & LFG search. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lightweight Lua error, taint & blocked-action catcher with clean stack traces and one-click copy for WoW Forever. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | One-key fishing with automatic lure & rod swap, catch journal, session stats and guild-shared fish pool map markers. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | Clean dedicated flight master map displaying taxi points, travel times and flight costs without world map icon clutter. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | Customize fonts and scaling independently for game UI, chat frames, floating combat numbers and nameplates (CJK ready). | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | Drag, Ctrl+Wheel resize and permanently save positions for default WoW UI frames with combat-safe layout restoration. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | Auto-sorted LFG dungeon chat board, easy recruitment poster, watch/ignore player notes & 100% silent addon layer swap. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | Offline world map database for NPCs, mobs, quests, hunter pets, herb/ore heatmaps, road routing & 3D waypoint arrow. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | Browse learned & unlearned profession recipes in one tabbed window, track alt crafters and inspect reagent usage tooltips. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | All-in-one Forever quest tracker, map pins, auto accept/turn-in, Tier 0.5/1 & Undermine tracker, PvP Hub & XP summary. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) **(this addon)** | Modern unified tooltips with live auction prices, 7-day trends, gear score, unit inspect, guild info & alt bag counts. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | Real-time 9-language chat translator (EN/KO/ZH/JA/RU/DE/FR/ES) with WoW terms, gamer slang dictionary & spam filter. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | Sleek player, target, focus, pet, party & raid unit frames with threat glow, castbars, heal prediction & raid readiness. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | Auto-grouped utility action bar for potions, food, hearthstone, class buffs, professions & cooldowns with clean styling. | `/bzub, /bzbar` |

## BayzUI 통합 애드온 시리즈 (19종)

모든 **BayzUI** 애드온은 통일된 디자인·전투 안전 구조·게임패드 조작 및 상호 연동을 지원합니다:

| 애드온 | 주요 기능 | 명령어 |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | 분류별 통합 가방·가방 종류별 빈 칸 분류, 부캐 가방·은행, 경매장 시세 그래프·장바구니, 골드 원장, 잡템 빠른 삭제. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | 직업·레벨별 BiS 및 즉시 업그레이드 장비 탐색, 던전·제작·퀘스트 출처 안내, 위시리스트, 가방 3색 업그레이드 화살표. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | 파티·공격대 직업 버프와 독·질병·저주·마법 디버프 해제를 클릭 한 번으로 시전하는 전투 안전 보조 그리드. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | BayzUI 애드온들이 함께 쓰는 오프라인 게임 자료 (아이템, Forever 드롭, 던전·레이드, 제조법, 퀘스트, NPC 위치). | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | 단축키 하나로 물속·야외·실내·전투 상황에 맞는 드루이드 변신을 자동 선택하는 전투 안전 원버튼 변신 애드온. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D 던전·레이드 공략 경로, 던전 내 실시간 위치 추정·최단 경로 내비게이션, 드롭 필터, LFG 바로가기. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lua 오류·애드온 차단·경고를 깔끔한 창에 모아 원클릭으로 복사할 수 있는 경량 오류 수집기. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | 원버튼 낚시, 자동 미끼·낚싯대 착용, 세션 통계, 어종 도감, 세계지도 낚시 포인트·물고기 떼 공유. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | 비행 조련사 대화 시 다른 애드온 아이콘 없이 목적지·요금·예상 비행 시간만 깔끔하게 보여주는 전용 비행 지도. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | 게임 UI·채팅창·전투 숫자·이름표의 글꼴과 크기를 각각 자유롭게 바꾸는 다국어(한글/CJK 완벽 대응) 글꼴 변경기. | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | 기본 게임 UI 창을 드래그로 자유롭게 이동·저장하고 Ctrl+마우스 휠로 크기를 조절하는 전투 안전 창 이동기. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | 채팅 파티 모집 글 던전별 자동 정리, 모집 글 작성기, 관심·차단 플레이어 메모, 채팅 도배 없는 100% 무음 위상 이동. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | 오프라인 월드맵 몬스터·NPC·퀘스트·사냥꾼 야수 검색, 서식지 히트맵, 도로 경로 안내, 시체 웨이포인트 화살표. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | 전문 기술 창 옆에 배우지 않은 전문 기술 탭을 추가해 전체 제조법·획득처·재료 용도·부캐 보유 기술을 한눈에 확인. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | 퀘스트 추적기·지도 핀·자동 수락/완료(호위 보호), Forever Tier 0.5/1·언더마인 일일·PvP 허브·레벨업 성장 요약. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) **(현재 애드온)** | 캐릭터·NPC·아이템·주문·퀘스트 통합 스타일 툴팁, 경매장 시세·7일 추세, 장비 점수·살펴보기, 부캐 보유 수량. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | 9개 언어(한·영·중·일·러·독·불·스) 실시간 채팅 번역, 와우 용어·게임 은어 사전 내장, 스팸 필터 지원. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | 내 캐릭터·대상·대상의 대상·주시·소환수·파티·공격대 통합 유닛프레임, 시전바, 위협 강조, 공격대 준비 점검 창. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | 물약·음식·귀환석·전문기술·직업 보조 스킬을 자동 분류해 보여주는 깔끔한 전투 안전 유틸리티 단축바. | `/bzub, /bzbar` |
