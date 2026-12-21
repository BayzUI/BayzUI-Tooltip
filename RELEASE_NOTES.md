# v1.0.2

### 한국어
- 드래그로 툴팁 기본 위치를 직접 지정할 수 있는 위젯(`/bzt 위치` · `/bzt widget` · 설정창 버튼)을 추가했습니다.
- `BayzUI-GroupFinder` 동행 일지(로컬 평가·동행 횟수) 툴팁 연동을 추가했습니다.
- 경매장 전체 시세 스캔 프레임 예산을 `4ms`로 줄이고 완료 알림을 분산해 스캔 중 끊김을 크게 줄였으며, 공용 라이브러리를 최신화했습니다.

### English
- Added a draggable Tooltip Default Position widget (`/bzt widget` or via `/bzt` settings) for fixed anchor positioning.
- Added tooltip integration with `BayzUI-GroupFinder` local companion ratings and run counts.
- Lowered Auction House scan per-frame budget to `4ms` and staggered post-scan callbacks to eliminate scan stutter, plus updated shared libraries.
