# Scoring
The code is `game/mission/mission_scoring.gd`; the constants there are the truth and this page explains them. `docs/qa/results/matrix*.md` shows what they give in practice.

**Idea.** A mission is worth 1000 points, split into parts that differ per mode. The sum of the parts decides the grade. The sum times the difficulty factor is the score that is shown and recorded. An S therefore stands for the same skill on every difficulty, and a high score needs both skill and a hard level.

## Points at stake
| Part | Clearance | Recovery | Survival | Training |
|---|---|---|---|---|
| Objectives | 300 | 350 | 400 | 400 |
| Time | 150 | 150 | not judged | 300 |
| Accuracy | 200 | 100 | 250 | 300 |
| Damage avoided | 200 | 200 | 350 | not judged |
| Loud moments | 150 | 200 | not judged | not judged |

Survival has no par time because its waves set the pace, and no noise because the opponents know where you are.

## How each part is earned
Every part is `points at stake x f`, with `f` limited to 0..1 and the result rounded.

| Part | f |
|---|---|
| Objectives | done / total |
| Time | 1 up to par, then falling in a straight line to 0 at 2.5 x par |
| Accuracy | (hits / shots - 0.15) / (0.90 - 0.15). One shell counts as one hit however many pellets arrive. No shot fired gives 1 |
| Damage avoided | 1 - lost health / 100. Health that is dressed and lost again counts again |
| Loud moments | 1 - moments / (3 + 0.8 x opponents) |

A **loud moment** is a sound of the player that carries 30 m or further. Suppressed shots carry 24 m and do not count. Sounds less than 1.5 s apart are one moment, so a burst or a fight without a pause counts once.

**Par time** = base of the building and mode + 15 s for every opponent above the smallest garrison. A careful player reaches it; finishing faster gives nothing extra, so there is no reason to run.

| Base, seconds | Clearance | Recovery |
|---|---|---|
| Training hall | 150 | 120 |
| THE RESIDENCE (from 5 opponents) | 420 | 360 |
| WARD 17 (from 8) | 660 | 540 |
| LEVEL 38 (from 10) | 600 | 480 |

The training round judges only the run through the house: 50 s par, shots and hits of the run.

**A mission that was lost or left** keeps its share of the objectives. Accuracy counts half of that share; time, damage and noise count nothing. Its grade is always D.

## Grade and difficulty
| Grade | S | A | B | C | D |
|---|---|---|---|---|---|
| Points before the factor | 920 | 780 | 640 | 480 | less, or not completed |

| Difficulty | Recruit | Regular | Professional | Veteran | Realism |
|---|---|---|---|---|---|
| Factor | 0.7 | 1.0 | 1.3 | 1.65 | 2.0 |

Best possible score: 700 on Recruit to 2000 on Realism.

## Example
THE RESIDENCE, recovery, Recruit, played by the test bot (matrix of 2026-12-25 14:03): item brought out, 64 s, 11 of 11 hits, 69 health lost, 5 loud moments, 5 opponents.
Objectives 350 + time 150 + accuracy 100 + damage 200 x 0.31 = 62 + noise 200 x (1 - 5 / 7) = 57, together 719: grade **B**. Score 719 x 0.7 = **503**.

## What comes out
The matrix of 2026-12-25 14:03 (45 missions by a bot that aims well and hurries): S 14, A 17, B 6, C 1, D 2, five missions without a result. Before the scale was tightened the same bot got S in 32 of 40.

## For the interface
`result.breakdown` is an array of `{key, value, unit, points, max}`. `value` is finished text except for the units `percent` and `health`. The points add up to the sum that decides the grade; `score` is that sum times the factor. `tools/qa` checks after every played mission that the rows add up to 1000 at most, that `score` follows from them and that every key has a text.
