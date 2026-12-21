# Winter storyboard differences

| Keyframe | Difference | Reason |
| --- | --- | --- |
| 1 | Initial snow depth is 0 instead of 1. | FR-021 requires a new scene to start at depth 0. |
| 1–12 | The status bar includes a creature count and uses the application's labels. | FR-003 requires the creature count and the existing status format. |
| 3–4 | The hare crosses the shore instead of remaining near the snowman. | FR-007 requires the hare to cross the shore in scene 2. |
| 8 and later ticks in scene 4 | The fox remains visible until tick 2144 rather than leaving at tick 1982. | The existing boundary test requires it to remain visible through scene tick 494 and leave at tick 495. |
| 9–10 | Blizzard flakes form longer bands than in the storyboard. | The shorter candidate exceeded the NFR-004 rendering limit in all three measurements below. |
| 10 | The fisher remains on screen at tick 2475. | FR-007 requires the protagonist of scene 5 to be visible at its midpoint; the storyboard places the fisher indoors by tick 2445. |
| 11 | The hole has begun freezing at the start of scene 6. | The existing winter boundary test requires the frozen landscape at tick 2750. |

## Decisions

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

The remaining differences have not yet been classified.
