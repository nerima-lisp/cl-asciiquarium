# Christmas storyboard substitutions

The comparison uses the 12 80×24 storyboard frames at scene offsets 0 and 275. Each implementation frame starts with seed 1, holds the storyboard weather from tick 0, and advances to the frame tick. The counts include all 1,920 cells, including weather and the status bar. Holding snow or blizzard from tick 0 reaches snow level 3; the storyboard does not specify a preceding weather history or accumulation level.

| Keyframes | Difference | Reason |
| --- | --- | --- |
| 1–12 | Status bar symbol, labels, creature count, snow level, and playing state | The application status bar reports the public creature kinds and snow level. The storyboard counts moving figures and uses a different mockup label. The shared status bar also serves the other scenes. |
| 2, 4–7, 9, 11–12 | Chimney smoke position | The storyboard moves the smoke every 20 ticks. The implementer chose to keep smoke in the background image rather than animate it. |
| 4 | Ground visible through the children on one row | The sprite uses transparent spaces, so the ground remains visible underneath. |
| 4–7, 9, 12 | Snow glyphs, positions, and accumulated snow | The implementation moves snow over time and changes accumulation with continuous weather. The storyboard uses a fixed snow lattice without a preceding weather history. Snow particles may cover underlying objects in either image. |
| 5–12 | House window glyphs and switching times | The implementation uses `[*]` for lit windows so the state is visible without color. It switches the three houses in sequence; the storyboard depicts six windows with color and different switching times. |
| 10–11 | Blizzard cloud band, snow glyphs, and positions | The shared blizzard uses moving horizontal runs. Its current grouping was selected to keep the measured rendering cost within NFR-004; the storyboard uses a cloud band and a different particle lattice. |

## 判断

- Restore the lamps, fence, lake, tree, moon, stars, and scene-four sleigh position from the storyboard. Keep the shared snow renderer and status bar unchanged.
- Make the sledders follow the hill independently. The hat sled follows the storyboard through its midpoint and reaches the end by tick 495, as FR-007 requires.
- Preserve the summoned sleigh's existing path. The story sleigh uses the storyboard crossing and releases presents at its position.
- Use two houses and a lamp below 80 columns, as in the 60-column storyboard. The three-house layout exceeded the 45% fill limit at 60×18 during snow.
- Hide night stars during blizzards and restore them when the weather clears, following the storyboard cloud band. The change was also intended to reduce rendering cost, but a later measurement found only about a 1% increase per frame when stars were restored and did not establish that hiding them is necessary for NFR-004.
