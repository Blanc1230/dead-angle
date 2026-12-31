# THE RESIDENCE: plan
![Plan](residence_plan.png)

Drawn from `build/world/residence/map.json` by `tools/build_map residence --only=plan`, so the picture always matches the built map. x runs east, z runs south, in metres; footprint 34.0 x 22.3 m plus terrace, yard and forecourt. Floors at -3.4, 0.0 and +3.4.

## Idea
A closed concrete block on a slope, cut open twice: an entrance court in front and a 6 x 6 m garden with one tree in the middle. Every main room looks at the garden or through it, so a lit room is nearly always seen through a dark one and across wet glass. Low, narrow passages (2.35 to 2.4 m) release into the living room (6.6 m).

## Sequence
Road, gate, court (open sky, pool, low canopy), pivot door, hall (2.7 m, black marble, garden straight ahead), garden passage (2.4 m), living room (6.6 m). The hearth block carries the gallery and is open on both sides: the library is seen through the fire.

## Zones
| Level | Rooms |
|---|---|
| 0.0 | court, hall, wc, cloak, archive, study, c1 and c2 (garden passages), garden, snug (library under the gallery), living, dining, kitchen, media, c3 (service passage), stair B, laundry, scullery, terrace, yard, road |
| +3.4 | gallery, u_n, u_e, u_s (ring round the garden), guest1, guest2, gbath, master, wardrobe, mbath, loggia |
| -3.4 | stair B, b_hall, utility, storage, garage, forecourt |

## Loops (at least two routes between any two zones)
1. Hall, c1, living, dining, c2, hall: the ring round the garden, with two sliding leaves open into the garden itself as a short cut.
2. Living, stair A, gallery, u_n, stair B, hall.
3. Gallery, u_n, u_e, u_s; u_s ends in an open window high in the living room wall (sight and fire, no passage).
4. Hall, c3, laundry, scullery, kitchen; c2, media, kitchen; hall, archive, study, c3.
5. Bedroom, dressing room, u_e, u_s; bedroom, bathroom.
6. Garage, stair B, b_hall, storage, garage; garage, forecourt, steps to the terrace, living; forecourt, steps to the yard, c3 and road.

## Sightlines worth a photograph
| Mark | From, to | What it does |
|---|---|---|
| arrival | gate, porch | light pool under a low slab, black water |
| hall | porch, garden | tree behind two layers of glass, reflections in marble |
| passage | hall, living | compression, then height |
| living | south-east corner, hearth and gallery | the whole section of the house |
| library | under the gallery, through the hearth, to the glass wall | dark foreground, night behind |
| axis | living, dining, kitchen | 27 m through two frames |
| garden | c2, across the garden, living | lit room through a dark one |
| terrace | outside, living | the house as a lantern |

## Light at 23:40
Practicals only: coves and book wall wash (3000 K look), hearth, floor lamp, table bar, open refrigerator (neutral), tree uplights, porch. Sky: cold, dim, overcast. Static sources are baked and hidden in play; hearth, floor lamp, table bar, refrigerator, tree, porch, entry, desk and bedside are live with shadows.

Light on people: every main route has a lit wall or a window behind it, so somebody 8 m away stands out by at least 5 units of lightness; `res://qa/tools/world_people.gd` measures 29 places. Sources added for this are ordinary fittings: picture lights in the hall and both garden passages, a line in the skirting and under the hall bench, the lamp on the console, brackets and the paused film in the media room, the edge light of the pool.

## Traces
Dinner for four stopped half way, one chair pushed back; wet footprints from the open terrace leaf round the sofa to the stair; one kitchen drawer out; refrigerator open; telephone off the hook by the sofa; suitcase half packed upstairs; bathroom tap running; a film paused at two thirds; wet prints from the front door to the telephone; in the plant room the distribution board open, one breaker down, the ladder below it; the second garage bay empty with wet tyre tracks; a packed bag in the guest room.

## Doors on purpose apart
Plant room (`x 18.6`) and store to garage (`z 14.6`) stand at least 2.6 m from the next door round the corner. The laundry has an open doorway instead of a door, because its leaf and the one of the yard door shut the narrow service passage between them. Closer pairs made the bot, and people, reach for a door they could not see yet.
