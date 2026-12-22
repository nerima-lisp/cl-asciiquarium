# Winter storyboard differences

| Keyframe | Difference | Reason |
| --- | --- | --- |
| 1 | Initial snow depth is 0 instead of 1. | FR-021 requires a new scene to start at depth 0. |
| 1–12 | The status bar includes a creature count and uses the application's labels. | FR-003 requires the creature count and the existing status format. |
| 1–12 | Storyboard comparisons omit added ambient actors and automatic guests. | Landscape and landmark comparisons retain their existing bounds. |
| 3–4 | The hare crosses the shore instead of remaining near the snowman. | FR-007 requires the hare to cross the shore in scene 2. |
| 8 and later ticks in scene 4 | The fox remains visible until tick 2144 rather than leaving at tick 1982. | Implementation judgment: preserve the existing boundary test, which requires visibility through scene tick 494 and departure at tick 495. |
| 9–10 | Blizzard flakes form longer bands than in the storyboard. | The shorter candidate exceeded the NFR-004 rendering limit in all three measurements below. |
| 10 | The fisher remains on screen at tick 2475. | FR-007 requires the protagonist of scene 5 to be visible at its midpoint; the storyboard places the fisher indoors by tick 2445. |
| 11 | The hole freezes at tick 2750 instead of gradually from tick 2750 to 3000. | Implementation judgment: preserve the existing boundary test, which requires the frozen landscape at tick 2750. |
| 6 | The hare is 7 cells to the right of its storyboard position. | Implementation judgment: retain the continuous path. |
| 9 | The hare is 3 cells to the right of its storyboard position. | Implementation judgment: retain the continuous path. |
| 11 | The hare is 9 cells to the right of its storyboard position. | Implementation judgment: retain the continuous path. |
| 1–12 | Cabin walls and the fox use ember rather than their storyboard roles. | Implementation judgment: retain their existing single-color sprites; window cells use a separate focal mask in scenes 5–6. |
| 1–12 | Mountain, cloud, bird, smoke and sky details differ in the upper region. | Implementation judgment: the moving sky and actors use reusable sprites and can cover different cells at a keyframe. |
| 1–12 | Lake markings, fish, skaters and the fisher differ in the lake region. | Implementation judgment: moving actors and water details use independently animated sprites rather than baked-in storyboard cells. |
| 1–12 | Shore markings and the positions of the hare, fox and snowman differ in the ground region. | Implementation judgment: the moving animals follow continuous paths, and sprites overlay the ground. |
| 1–12 | Ground texture and snow marks differ in the accumulation region. | Implementation judgment: the shared snow controller uses sparse `*` marks for each depth, while the storyboard varies its ground texture. |

The table below counts unequal cells in the seed 1 render at each storyboard
tick. Regions use zero-based rows: upper 0–7, lake 8–15, ground 16–19,
accumulation 20–22, and status 23. Weather particles are included here.

| Keyframe | Upper | Lake | Ground | Accumulation | Status |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 10 | 27 | 8 | 4 | 41 |
| 2 | 21 | 82 | 23 | 8 | 41 |
| 3 | 9 | 103 | 33 | 28 | 41 |
| 4 | 9 | 103 | 30 | 28 | 41 |
| 5 | 48 | 140 | 36 | 46 | 41 |
| 6 | 55 | 142 | 47 | 26 | 41 |
| 7 | 56 | 108 | 41 | 26 | 41 |
| 8 | 67 | 155 | 68 | 75 | 41 |
| 9 | 323 | 249 | 121 | 127 | 41 |
| 10 | 329 | 280 | 109 | 142 | 41 |
| 11 | 63 | 119 | 56 | 142 | 41 |
| 12 | 97 | 116 | 41 | 142 | 41 |

For keyframes 9 and 10, respectively 173 and 175 unequal cells contain a
visible `*` at a position selected by the frame-zero blizzard predicate;
this counts visible screen cells, including any other `*` at those positions.
The other
688 and 726 unequal cells include the storyboard's particles as well as
background and actor differences; they cannot all be attributed to the band.

## Decisions

At ticks 2475 and 2750, the truecolor fish cell at (58, 12) is `#323A57`
and the cabin window cell at (9, 7) is `#E8D9A8`. The window mask changes
role when the cabin frame changes, without a per-tick recoloring pass.

The original blizzard predicate is `(mod (+ column (* 31 row) (- frame)) 352) < 32`.
Three runs with the original predicate returned Christmas-to-aquarium ratios of 1.180232, 1.290257, and 1.130260.
The aquarium medians were 0.179583, 0.185663, and 0.152337 ms/frame; the Christmas medians were 0.211950, 0.239553, and 0.172180 ms/frame.
The ratio of the median Christmas time to the median aquarium time was approximately 1.180234.
The candidate predicate `(mod (+ column (* 7 row) (- frame)) 44) < 4` produces shorter streaks at the same long-run density.
Three runs of `scripts/benchmark-render.lisp` returned Christmas-to-aquarium ratios of 1.711847, 1.659835, and 1.609446.
The aquarium medians were 0.147237, 0.147350, and 0.177637 ms/frame; the Christmas medians were 0.252047, 0.244577, and 0.285897 ms/frame.
The ratio of the median Christmas time to the median aquarium time was approximately 1.710533.
It exceeds the NFR-004 limit of 1.2, so the original predicate remains in use for both winter and Christmas.
The one-minute load averages observed near the runs ranged from 31.90 to 38.36; the measurements were not taken at low load.

