# TRAINING: plan
![Plan](training_plan.png)

Drawn from `build/world/training/map.json` by `tools/build_map training --only=plan`. x runs east, z runs south, metres. Building 44.2 x 31.6 m plus the changing room, clear height 7 m.

## Idea
The press shop of a closed works. The steel frame, the crane and the wired glass under the roof are the old building; everything a pupil touches was built in it from boards, sandbags and tape. The live house stands in the hall as a box with its own ceiling. It keeps the floor plan, doors and posts of the first test map (`x -13..13, z -9..9`), because the tests of every system know those rooms by position; its outer doors at both ends of the corridor are new.

## Route
Yellow tape and arrows on the floor lead round the building once, clockwise from the north-west, and end in front of the control room again.

| Stop | Place | What is there |
|---|---|---|
| 0 | Changing room (`lobby`), door, briefing corner by the control room window | lockers, rules, whiteboard |
| 1, 2 | Practice course, `x -26.9..-16.4, z -3.2..2.7` | lane, corner to lean round, beam at 1.28 m to duck under (or walk past), second corner |
| 3 | Practice doors | one closed door at `x -20.4`, one to ease open at `z 9.2` |
| 4 | Handling tables and shooting range, `z 16.4..22.4`, firing line `x -13.5` | four lanes, paper at 7, 12 and 20 m, screens that repeat the hits |
| 5 | Lanes 3 and 4 | steel in a row: more targets than one magazine, single shots and bursts |
| 6 | Dark room (`dark`) | notice beside the door says what to do; black boards, no light (switch by the door), two baffles |
| 7 | Throwing bay | sandbag line, a wall with a window and a doorway, room behind |
| 8 | Ready area with the plan of the house, east door of the house | board, table, HOLD line |
| 9 | Live house, out by the west door to the control room | seven rooms, 24 posts |

The aisle `x -16.3..-13.2` joins the changing room, the west door of the house and the range, so nothing on the route is ever locked in.

## Markers for the lesson logic
All are `Marker3D` children of `Markers`. -Z looks at what the exercise is about; the origin is where the pupil stands.

| Marker | Use |
|---|---|
| `Lesson_0_start` | behind the door of the hall |
| `Lesson_1_move` | start line of the course |
| `Lesson_2_lean`, `Lesson_2_lean_b` | first corner (lean left), second corner |
| `Lesson_3_door`, `Lesson_3_peek` | in front of the closed door, in front of the door to ease open |
| `Lesson_4_weapon`, `Lesson_4_lane` | handling table, lane 2 |
| `Lesson_5_reload`, `Lesson_5_firemode` | lanes 3 and 4 |
| `Lesson_6_dark`, `Lesson_6_dark_inside` | in front of the dark room, inside before the first baffle |
| `Lesson_7_throw` | throwing line, facing the window |
| `Lesson_8_plan`, `Lesson_8_house` | plan of the house, HOLD line at the east door |
| `Lesson_9_debrief` | outside the west door, facing the control room |
| `Target_<lesson>_<n>` | places for the falling steel targets, -Z facing the pupil: `2_lean_1`, `3_peek_1`, `4_lane_1..2`, `5_reload_1..3`, `6_dark_1..2`, `7_throw_1` |

## Paper targets
Every sheet is a `StaticBody3D` in group `paper_targets` (`maps/training/paper_target.gd`): signal `scored(points, total, hits)`, `hits`, `total`, `points_at(p)`, `clear()`. Holes stay on the paper; lanes 2 to 4 repeat them on the screen beside the bench. `kind` 2 is a bystander and scores negative.
