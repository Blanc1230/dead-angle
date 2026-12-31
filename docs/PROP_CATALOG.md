# Prop catalogue

<!-- ward:begin -->
## Ward 17 and shared equipment
Made by `source/props/hospital` and `source/props/shared`; sheets `docs/catalog/props_ward_<n>.png`. Size is x (width) x y (height) x z (depth); the front faces -Z.
Optional per instance: `mesh.set_instance_shader_parameter("wear_seed", 0..10)` gives repeated props different stains. Marker3D children with metadata `light` tell where a real light belongs.

### Beds and patient care
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `hospital_bed_a` | 1.18 x 1.10 x 2.14 | floor | ward17 | 24840 | static | motorised ward bed, back rest raised, rumpled sheet and thrown-back blanket |
| `hospital_bed_b` | 1.02 x 0.96 x 2.23 | floor | ward17 | 16740 | static | crank ward bed lying flat, rail down on one side, stained mattress with folded blanket and pillow |
| `hospital_bed_c` | 1.05 x 0.96 x 2.23 | floor | ward17 | 19808 | static | crank ward bed, knee break raised, sheet dragged down one side to the floor |
| `hospital_bed_frame` | 1.02 x 0.96 x 2.23 | floor | ward17 | 13088 | static | bare bed frame without mattress, for storage rooms |
| `hospital_bed_tilted` | 1.92 x 1.10 x 2.36 | floor | ward17 | 17304 | static | ward bed with a missing castor, tilted onto one corner, mattress slid half off |
| `bedside_locker` | 0.53 x 0.84 x 0.47 | floor | ward17 | 5000 | static | bedside locker with drawer and door, closed |
| `bedside_locker_open` | 0.53 x 0.84 x 0.80 | floor | ward17 | 5632 | static | bedside locker with the drawer pulled out and the door ajar |
| `crash_cart` | 0.87 x 1.89 x 0.60 | floor | ward17 | 10346 | static | emergency crash cart with five labelled drawers, defibrillator, oxygen cylinder and an IV pole |
| `instrument_trolley` | 0.78 x 0.95 x 0.52 | floor | ward17 | 6504 | dynamic | stainless two-tier instrument trolley with trays, kidney dish and instruments |
| `iv_stand` | 0.61 x 1.97 x 0.58 | floor | ward17 | 6014 | dynamic | IV stand on five castors with a half-empty infusion bag and line |
| `iv_stand_empty` | 0.60 x 1.79 x 0.57 | floor | ward17 | 4780 | dynamic | IV stand without bags, hooks turned |
| `iv_stand_two_bags` | 0.61 x 2.03 x 0.58 | floor | ward17 | 8202 | dynamic | IV stand with two bags, one drained, tangled lines and an infusion pump |
| `overbed_table` | 0.81 x 0.96 x 0.45 | floor | ward17 | 4052 | dynamic | overbed table on a C-frame, chipped laminate top |
| `patient_monitor_flatline` | 0.61 x 1.17 x 0.52 | floor | ward17 | 7106 | dynamic | patient monitor on a cart, still running, flat baseline at 04:17 |
| `patient_monitor_off` | 0.61 x 1.17 x 0.54 | floor | ward17 | 7164 | dynamic | patient monitor on a two-shelf cart, screen dark, leads hanging |
| `glove_box` | 0.24 x 0.13 x 0.13 | table | ward17 | 270 | dynamic | carton of examination gloves, one glove pulled out, movable 0.3 kg |
| `kidney_dish_set` | 0.44 x 0.05 x 0.28 | table | ward17 | 1864 | dynamic | kidney dish with syringe, ampoules, gauze and forceps, movable 0.6 kg |
| `meal_tray` | 0.42 x 0.09 x 0.30 | table | ward17 | 1512 | dynamic | plastic tray with a covered dish, cup and cutlery, movable 1 kg |
| `oxygen_cylinder` | 0.28 x 1.32 x 0.25 | floor | ward17 | 2072 | dynamic | large oxygen cylinder 1.35 m with regulator, free-standing |
| `oxygen_cylinder_small` | 0.54 x 0.11 x 0.26 | floor | ward17 | 956 | dynamic | portable 2 litre oxygen cylinder lying on its side, movable 4 kg |
| `oxygen_cylinder_trolley` | 0.38 x 1.37 x 0.53 | floor | ward17 | 4100 | dynamic | oxygen cylinder strapped to a two-wheel trolley |
| `oxygen_cylinders_rack` | 1.16 x 1.32 x 0.30 | floor | ward17 | 8380 | static | wall rack with four cylinders behind a chain, two full, one capped |
| `toilet_ward` | 0.79 x 0.89 x 0.67 | floor | ward17 any | 3240 | static | floor-standing toilet with plastic seat, cistern and grab rail |
| `tv_wall_old` | 0.51 x 0.66 x 0.57 | wall | ward17 | 1656 | dynamic | old CRT television on a wall arm, dark |
| `walking_frame` | 0.62 x 0.86 x 0.50 | floor | ward17 | 2012 | dynamic | aluminium walking frame, movable 2.5 kg |
| `wash_basin` | 0.56 x 1.35 x 0.44 | wall | ward17 any | 2916 | static | wall-hung wash basin with elbow taps, trap, splash tiles and a fogged mirror; origin on the wall at floor level |

### Theatre, pharmacy, treatment
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `anaesthesia_machine` | 0.79 x 1.75 x 0.88 | floor | ward17 | 12842 | static | anaesthesia machine: gas panel, vaporisers, bellows, monitor, breathing hoses, drawers |
| `exam_couch` | 0.62 x 0.96 x 2.41 | floor | ward17 | 5580 | static | examination couch with paper roll and step stool |
| `operating_table` | 1.60 x 1.19 x 2.14 | floor | ward17 | 8184 | static | operating table with segmented vinyl pads, column and heavy base |
| `scrub_sink` | 1.50 x 1.42 x 0.60 | floor | ward17 | 5512 | static | double stainless scrub sink with knee panels, tall spouts and soap dispensers |
| `stretcher` | 0.71 x 1.38 x 2.31 | floor | ward17 | 9268 | static | hydraulic patient stretcher, back rest slightly raised, rails up |
| `stretcher_jammed` | 1.44 x 1.39 x 2.24 | floor | ward17 | 12284 | static | stretcher wedged in a 0.95 m doorway: turned, nose down on a collapsed castor, pad and sheet dragged; origin at the door centre |
| `stretcher_sheet` | 0.72 x 1.38 x 2.31 | floor | ward17 | 13076 | static | flat stretcher with a creased sheet slipping off one side, one rail down |
| `surgical_lamp` | 2.61 x 1.28 x 1.29 | ceiling | ward17 | 8732 | dynamic | two-headed theatre lamp on ceiling arms, 3.0 m ceiling, heads at 2.0 m; origin at the ceiling plate |
| `worktop_stainless_150` | 1.50 x 1.00 x 0.62 | floor | ward17 | 1896 | static | stainless worktop, 1.5 m, undershelf, splashback |
| `worktop_stainless_sink` | 1.80 x 1.17 x 0.62 | floor | ward17 | 3310 | static | stainless worktop 1.8 m with one sink and tap |
| `xray_lightbox_off` | 0.92 x 0.99 x 0.09 | wall | ward17 | 790 | dynamic | X-ray light box, dark, two films left hanging |
| `xray_lightbox_on` | 0.92 x 0.99 x 0.09 | wall | ward17 | 790 | dynamic | X-ray light box, lit, two films clipped up |
| `cartons_spilled` | 0.87 x 0.14 x 0.83 | floor | ward17 | 1344 | dynamic | medicine cartons and bottles scattered on the floor, 1.1 m patch |
| `cartons_stack` | 0.29 x 0.23 x 0.09 | table | ward17 | 336 | dynamic | short stack of medicine cartons for counters, movable 0.6 kg |
| `medicine_cabinet` | 0.90 x 1.80 x 0.46 | floor | ward17 | 13694 | static | steel medicine cabinet, glazed upper doors, stocked, solid lower doors |
| `medicine_fridge` | 0.62 x 1.72 x 0.66 | floor | ward17 | 9572 | static | pharmacy refrigerator with glazed door, warm display at 11.4 C |
| `pharmacy_shelf_empty` | 0.97 x 2.05 x 0.40 | floor | ward17 | 4536 | static | empty steel rack, dusty, one carton left |
| `pharmacy_shelf_full` | 0.97 x 2.05 x 0.40 | floor | ward17 | 14676 | static | pharmacy rack, full: about 170 cartons and 40 bottles |
| `pharmacy_shelf_half` | 0.97 x 2.05 x 0.40 | floor | ward17 | 12004 | static | pharmacy rack, half emptied, gaps and a few cartons knocked over |
| `pharmacy_shelf_low` | 0.97 x 1.20 x 0.36 | floor | ward17 | 10440 | static | low dispensing shelf, 1.1 m, cartons and bottles |

### Curtains, linen, cleaning
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `blanket_heap` | 1.29 x 0.22 x 1.01 | floor | ward17 | 2040 | dynamic | blanket dropped in a heap on the floor |
| `cleaning_cart` | 0.53 x 1.50 x 1.53 | floor | ward17 | 14122 | static | janitor cart with mop bucket, wringer, mop, bottles and a yellow waste sack |
| `laundry_cart` | 0.94 x 0.85 x 0.66 | floor | ward17 | 8058 | static | canvas laundry cart on castors, full of used linen |
| `linen_shelf` | 1.14 x 1.95 x 0.50 | floor | ward17 | 18372 | static | linen rack, folded sheets, blankets and pillows on five shelves |
| `linen_stack` | 0.38 x 0.24 x 0.44 | table | ward17 | 2268 | dynamic | stack of folded sheets, movable 2 kg |
| `mop_bucket` | 0.48 x 1.50 x 0.42 | floor | ward17 | 4970 | dynamic | wringer bucket with a mop standing in it |
| `sheet_heap` | 0.97 x 0.20 x 0.88 | floor | ward17 | 3276 | dynamic | bed sheet dropped on the floor |
| `ward_curtain_closed_200` | 2.00 x 2.43 x 0.16 | floor | ward17 | 7538 | dynamic | 2.0 m ceiling track (2.75 m ceiling), curtain drawn across; soft-layer collider |
| `ward_curtain_closed_300` | 3.00 x 2.43 x 0.15 | floor | ward17 | 11646 | dynamic | 3.0 m ceiling track, curtain drawn across |
| `ward_curtain_corner` | 2.26 x 2.43 x 1.76 | floor | ward17 | 12716 | dynamic | L-shaped bed bay track 2.2 x 1.7 m, long side closed and half of the short side |
| `ward_curtain_fallen` | 2.00 x 2.73 x 0.36 | floor | ward17 | 7416 | dynamic | curtain torn from half of its hooks, sagging to the floor on one side |
| `ward_curtain_gap_200` | 2.00 x 2.43 x 0.16 | floor | ward17 | 7564 | dynamic | 2.0 m ceiling track, two curtains with a 25 cm gap |
| `ward_curtain_half_200` | 2.00 x 2.43 x 0.15 | floor | ward17 | 7152 | dynamic | 2.0 m ceiling track, curtain half open |
| `ward_curtain_open_200` | 2.00 x 2.43 x 0.12 | floor | ward17 | 5994 | dynamic | 2.0 m ceiling track, curtain pushed to one end |
| `wet_floor_sign` | 0.29 x 0.64 x 0.30 | floor | ward17 level38 | 664 | dynamic | folding wet floor sign, standing, movable 0.9 kg |
| `wet_floor_sign_fallen` | 0.64 x 0.29 x 0.30 | floor | ward17 level38 | 664 | dynamic | folding wet floor sign lying on its side, movable 0.9 kg |

### Waiting, nursing station, offices
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `binder_open` | 0.57 x 0.05 x 0.31 | table | ward17 | 1060 | dynamic | open file with patient notes, movable 0.7 kg |
| `binders_row` | 0.62 x 0.31 x 0.27 | table | ward17 | 3474 | dynamic | row of eight lever-arch files, one leaning |
| `computer_old` | 0.55 x 0.36 x 0.62 | table | ward17 | 1488 | dynamic | yellowed CRT computer with keyboard and mouse, dark |
| `corner_guard` | 0.06 x 1.20 x 0.06 | wall | ward17 | 92 | dynamic | vinyl corner guard 1.2 m for outside corners; origin at the corner on the floor |
| `handrail_100` | 1.00 x 0.14 x 0.08 | wall | ward17 | 116 | static | vinyl corridor handrail 1 m, tiles end to end; origin on the wall |
| `handrail_100_ends` | 1.11 x 0.14 x 0.08 | wall | ward17 | 300 | static | vinyl corridor handrail 1 m with end caps; origin on the wall |
| `handrail_200` | 2.00 x 0.14 x 0.08 | wall | ward17 | 164 | static | vinyl corridor handrail 2 m, tiles end to end; origin on the wall |
| `handrail_200_ends` | 2.11 x 0.14 x 0.08 | wall | ward17 | 348 | static | vinyl corridor handrail 2 m with end caps; origin on the wall |
| `notice_board` | 1.20 x 0.90 x 0.02 | wall | ward17 | 1490 | static | cork notice board 1.2 x 0.9 m with rosters, posters and notes |
| `notice_board_small` | 0.80 x 0.60 x 0.02 | wall | ward17 | 1022 | static | cork board 0.8 x 0.6 m, mostly empty with pins and torn corners |
| `nursing_station` | 3.09 x 1.16 x 1.93 | floor | ward17 | 18500 | static | nurses' station: 3.0 m counter with ledge, side return, two old computers, binders, phone, papers |
| `papers_scattered_a` | 1.13 x 0.06 x 1.23 | floor | ward17 | 1360 | dynamic | patient records scattered on the floor, 1.2 m patch |
| `papers_scattered_b` | 1.30 x 0.05 x 1.17 | floor | ward17 | 720 | dynamic | loose sheets, sparse, 1.6 m patch |
| `poster_evacuation` | 0.60 x 0.43 x 0.02 | wall | ward17 | 822 | dynamic | evacuation plan in an aluminium frame |
| `poster_hand_washing` | 0.44 x 0.61 x 0.01 | wall | ward17 | 238 | dynamic | hand washing poster in a clip frame |
| `reception_counter` | 2.44 x 2.09 x 0.82 | floor | ward17 | 8774 | static | waiting-area reception counter 2.4 m with glazed screen, talk hole and pass slot |
| `sanitiser_dispenser` | 0.12 x 0.26 x 0.11 | wall | ward17 | 466 | dynamic | wall dispenser for hand sanitiser |
| `sharps_box` | 0.19 x 0.25 x 0.13 | wall | ward17 | 706 | dynamic | yellow sharps container with bracket |
| `waiting_chair_loose` | 0.52 x 0.62 x 0.47 | floor | ward17 | 1316 | dynamic | seat shell torn off its beam, lying on the floor, movable 2.2 kg |
| `waiting_chairs_3` | 1.61 x 0.85 x 0.56 | floor | ward17 | 7596 | static | row of three moulded seats on a steel beam |
| `waiting_chairs_4` | 2.14 x 0.85 x 0.56 | floor | ward17 | 9556 | static | row of four moulded seats on a steel beam |
| `waiting_chairs_broken` | 2.14 x 0.85 x 0.56 | floor | ward17 | 8196 | static | row of four seats, one missing, one with a broken back |
| `wall_bumper_200` | 2.00 x 0.20 x 0.03 | wall | ward17 | 108 | static | wall protection rail, 0.2 m high, 2 m, tiles |
| `wall_clock_0417` | 0.31 x 0.31 x 0.05 | wall | ward17 | 824 | dynamic | institutional wall clock stopped at 04:17 |
| `ward_telephone` | 0.18 x 0.11 x 0.30 | table | ward17 | 1854 | dynamic | old desk telephone, movable 0.8 kg |
| `ward_telephone_off_hook` | 0.44 x 0.07 x 0.30 | table | ward17 | 2014 | dynamic | desk telephone, receiver lying beside it, movable 0.8 kg |
| `waste_bin_pedal` | 0.34 x 0.60 x 0.43 | floor | ward17 | 952 | dynamic | steel pedal bin 45 l, movable 5 kg |
| `waste_bin_yellow` | 0.48 x 0.74 x 0.45 | floor | ward17 | 582 | static | clinical waste bin with a flap lid and yellow liner |
| `xray_films_scattered` | 1.13 x 0.04 x 1.20 | floor | ward17 | 728 | dynamic | X-ray films and envelopes on the floor |
| `filing_cabinet_2` | 0.47 x 0.72 x 0.64 | floor | ward17 any | 1500 | static | two-drawer filing cabinet |
| `filing_cabinet_4` | 0.47 x 1.33 x 0.64 | floor | ward17 any | 2564 | static | four-drawer filing cabinet |
| `filing_cabinet_4_open` | 0.47 x 1.33 x 1.05 | floor | ward17 any | 5808 | static | four-drawer filing cabinet, third drawer pulled out with folders |
| `kitchenette` | 1.80 x 2.02 x 0.90 | floor | ward17 | 10772 | static | staff-room kitchenette 1.8 m: base units, sink, wall cupboards, kettle, microwave, mugs |
| `lockers_4` | 1.29 x 1.80 x 0.51 | floor | ward17 any | 6476 | static | bank of four staff lockers, closed |
| `lockers_4_open` | 1.29 x 1.80 x 0.79 | floor | ward17 any | 7014 | static | bank of four staff lockers, two doors standing open |
| `ward_bench` | 1.40 x 0.45 x 0.39 | floor | ward17 any | 2548 | static | changing-room bench 1.4 m, wooden slats |
| `ward_desk` | 1.40 x 0.74 x 0.70 | floor | ward17 | 2896 | static | steel clerical desk 1.4 m, laminate top, drawers; user sits at the back |
| `ward_desk_office` | 1.40 x 1.10 x 0.92 | floor | ward17 | 8600 | static | clerical desk with old computer, phone, files and papers, drawer open |
| `ward_office_chair` | 0.60 x 0.87 x 0.62 | floor | ward17 | 6128 | dynamic | worn swivel task chair without arms, movable 9 kg |
| `ward_office_chair_fallen` | 0.68 x 0.59 x 0.97 | floor | ward17 | 6128 | dynamic | swivel chair tipped over, movable 9 kg |
| `ward_vending_machine` | 0.95 x 1.83 x 0.81 | floor | ward17 | 2286 | static | drinks vending machine, dark, out of order |
| `ward_water_dispenser` | 0.31 x 1.35 x 0.36 | floor | ward17 level38 any | 2196 | dynamic | bottled-water dispenser, bottle a quarter full |

### Ceiling, lighting, plant, lifts
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `batten_125_dead` | 1.24 x 0.08 x 0.14 | ceiling | ward17 level38 | 892 | dynamic | surface-mounted twin fluorescent batten 1.25 m, dead |
| `batten_125_fallen` | 1.12 x 0.86 x 0.21 | ceiling | ward17 level38 | 1268 | dynamic | batten hanging from its cable at one end, tube missing |
| `batten_125_flicker` | 1.24 x 0.08 x 0.14 | ceiling | ward17 level38 | 892 | dynamic | surface-mounted twin fluorescent batten 1.25 m, one failing tube |
| `batten_125_lit` | 1.24 x 0.08 x 0.14 | ceiling | ward17 level38 | 892 | dynamic | surface-mounted twin fluorescent batten 1.25 m, lit |
| `bedhead_panel` | 1.60 x 1.08 x 0.34 | wall | ward17 | 5406 | static | bed-head service panel 1.6 m: gas outlets, sockets, nurse call, reading lamp, monitor rail |
| `ceiling_lamp_round_dead` | 0.34 x 0.10 x 0.34 | ceiling | ward17 level38 | 504 | dynamic | round opal ceiling lamp, dead |
| `ceiling_lamp_round_lit` | 0.34 x 0.10 x 0.34 | ceiling | ward17 level38 | 504 | dynamic | round opal ceiling lamp, lit |
| `ceiling_open_120` | 1.30 x 0.91 x 1.22 | ceiling | ward17 | 3828 | static | 1.2 x 1.2 m of ceiling grid with tiles missing, cables, duct and one tile hanging; needs an opening and 0.35 m of void |
| `ceiling_open_60` | 0.69 x 0.97 x 0.62 | ceiling | ward17 | 1508 | static | one missing 0.6 m tile with wires hanging down |
| `ceiling_tile_broken_floor` | 0.80 x 0.04 x 0.70 | floor | ward17 | 1628 | dynamic | broken mineral tile and dust on the floor |
| `ceiling_tile_stained` | 0.60 x 0.02 x 0.60 | ceiling | ward17 | 200 | static | 0.6 m mineral tile with water stain, sagging, for the ceiling grid |
| `door_closer` | 0.25 x 0.10 x 0.19 | wall | ward17 level38 | 604 | dynamic | overhead door closer with folding arm; origin on the leaf face |
| `door_kick_plate` | 0.85 x 0.25 x 0.00 | wall | ward17 level38 | 556 | dynamic | stainless kick plate 0.85 x 0.25 m, scuffed |
| `door_lever_set` | 0.15 x 0.22 x 0.07 | wall | ward17 level38 | 572 | dynamic | lever handle with long escutcheon and cylinder; origin at the spindle |
| `door_magnet_holder` | 0.10 x 0.10 x 0.06 | wall | ward17 level38 | 344 | dynamic | magnetic hold-open unit for fire doors |
| `door_push_bar` | 0.77 x 2.05 x 0.09 | wall | ward17 level38 | 892 | dynamic | panic bar for a 0.95 m fire door leaf; origin on the leaf face, centre |
| `elevator_cabin_panel` | 0.24 x 0.62 x 0.01 | wall | ward17 level38 | 256 | dynamic | car operating panel with floor buttons |
| `elevator_call_panel` | 0.11 x 0.24 x 0.02 | wall | ward17 level38 | 718 | dynamic | lift call plate with two buttons, down lit |
| `elevator_doors` | 1.34 x 2.22 x 0.16 | floor | ward17 level38 | 2170 | static | closed stainless lift doors 1.1 x 2.1 m in a steel surround; origin on the floor in the wall plane |
| `elevator_doors_ajar` | 1.35 x 2.22 x 0.38 | floor | ward17 | 2606 | static | lift doors stopped 25 cm apart, dark shaft behind |
| `emergency_light` | 0.30 x 0.22 x 0.09 | wall | any | 1068 | dynamic | twin-head battery emergency light, on; origin on the wall |
| `emergency_light_dead` | 0.30 x 0.23 x 0.10 | wall | any | 1068 | dynamic | twin-head battery emergency light, flat battery, one head drooping |
| `gas_outlets_wall` | 0.44 x 0.24 x 0.13 | wall | ward17 | 1816 | dynamic | wall plate with O2, air and vacuum outlets and a flow meter |
| `troffer_120_dead` | 1.20 x 0.09 x 0.60 | ceiling | ward17 level38 | 2364 | dynamic | recessed 1.2 x 0.6 m fluorescent troffer with louvre, dead; ceiling plane at the origin, needs an opening |
| `troffer_120_flicker` | 1.20 x 0.09 x 0.60 | ceiling | ward17 level38 | 2364 | dynamic | recessed 1.2 x 0.6 m fluorescent troffer with louvre, one failing tube, for flicker; ceiling plane at the origin, needs an opening |
| `troffer_120_hanging` | 1.24 x 1.19 x 0.39 | ceiling | ward17 level38 | 2076 | dynamic | troffer torn from the ceiling, hanging by one side and its cable, louvre gone |
| `troffer_120_lit` | 1.20 x 0.09 x 0.60 | ceiling | ward17 level38 | 2364 | dynamic | recessed 1.2 x 0.6 m fluorescent troffer with louvre, lit; ceiling plane at the origin, needs an opening |
| `boiler` | 1.10 x 2.45 x 2.27 | floor | ward17 | 8158 | static | cast heating boiler with burner, flue, gauges and pipework |
| `cable_tray_200` | 2.00 x 0.40 x 0.37 | ceiling | ward17 any | 3704 | static | ladder tray 0.3 m wide with cables, 2.0 m, tiles; origin at the top of the hangers |
| `electrical_cabinet` | 0.80 x 1.90 x 0.35 | floor | ward17 any | 3270 | static | free-standing switch cabinet, two doors, warning label |
| `electrical_cabinet_open` | 0.91 x 1.90 x 0.71 | floor | ward17 any | 8798 | static | switch cabinet with one door open, breakers and wiring |
| `pipe_run_200` | 2.00 x 0.47 x 0.22 | wall | ward17 any | 1780 | static | two lagged pipes and a bare one on brackets, 2.0 m, tiles; origin on the wall |
| `pipe_valves` | 1.60 x 0.65 x 0.29 | wall | ward17 any | 6846 | static | manifold: two pipes with three valves, pressure gauge and drip stains, 1.6 m wide |
| `pipe_vertical` | 0.36 x 2.80 x 0.13 | floor | ward17 any | 1408 | static | floor-to-ceiling riser pair 2.8 m with clamps |
| `step_ladder` | 0.56 x 1.73 x 0.99 | floor | any | 2504 | dynamic | aluminium A-frame step ladder, 1.7 m, open |
| `ward_workbench` | 1.60 x 1.66 x 0.79 | floor | ward17 any | 8228 | static | maintenance workbench with vice, drawers, pegboard and tools |
| `water_pump` | 0.87 x 0.49 x 0.48 | floor | ward17 any | 4776 | dynamic | horizontal circulation pump with motor on a skid |
| `wood_crate` | 0.82 x 0.57 x 0.64 | floor | any | 2940 | static | nailed softwood crate 0.8 x 0.6 x 0.57 m |
| `wood_crate_small` | 0.52 x 0.35 x 0.44 | floor | any | 2620 | static | softwood crate 0.5 x 0.4 x 0.35 m |

### Shared fittings
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `conduit_200` | 2.00 x 0.03 x 0.03 | wall | any | 268 | dynamic | steel conduit 2 m with clips, tiles; along X |
| `fire_alarm_button` | 0.10 x 0.10 x 0.05 | wall | any | 342 | dynamic | break-glass fire alarm call point |
| `fire_bell` | 0.15 x 0.15 x 0.07 | wall | any | 504 | dynamic | red fire alarm bell |
| `fire_extinguisher` | 0.20 x 0.57 x 0.20 | floor | any | 1662 | dynamic | 6 kg powder extinguisher, standing, movable 9.5 kg |
| `fire_extinguisher_wall` | 0.21 x 0.57 x 0.22 | wall | any | 2114 | dynamic | powder extinguisher on a wall hook with bracket; origin on the wall at the bottle foot |
| `fuse_box` | 0.36 x 0.53 x 0.12 | wall | any | 1078 | dynamic | surface-mounted distribution board, closed steel door |
| `fuse_box_open` | 0.47 x 0.53 x 0.42 | wall | any | 3120 | dynamic | distribution board, door open, breakers with one tripped, tags |
| `junction_box` | 0.54 x 0.54 x 0.04 | wall | any | 504 | dynamic | round junction box with conduits |
| `radiator_100` | 1.14 x 0.74 x 0.14 | wall | ward17 any | 7196 | static | two-column steel radiator 1.0 m with valve; origin on the wall at floor level |
| `radiator_140` | 1.54 x 0.74 x 0.14 | wall | ward17 any | 9796 | static | two-column steel radiator 1.4 m |
| `radiator_60` | 0.74 x 0.74 x 0.14 | wall | ward17 any | 4956 | static | two-column steel radiator 0.6 m |
| `security_camera_bullet` | 0.12 x 0.18 x 0.30 | wall | any | 1118 | dynamic | wall camera on a bracket, housing with sunshield |
| `security_camera_dome` | 0.12 x 0.07 x 0.12 | ceiling | any | 420 | dynamic | ceiling dome camera, dark bubble |
| `smoke_detector` | 0.11 x 0.04 x 0.11 | ceiling | any | 732 | dynamic | ceiling smoke detector |
| `smoke_detector_hanging` | 0.13 x 0.16 x 0.12 | ceiling | any | 1260 | dynamic | smoke detector dangling from its wires |
| `sprinkler` | 0.07 x 0.07 x 0.07 | ceiling | any | 796 | dynamic | pendant sprinkler head with escutcheon |
| `sprinkler_pipe_200` | 2.00 x 0.27 x 0.06 | ceiling | ward17 residence any | 1060 | static | red sprinkler pipe 2 m with one head and hangers, tiles; origin on the ceiling |
| `thermostat` | 0.09 x 0.09 x 0.04 | wall | any | 556 | dynamic | round-dial wall thermostat |
| `vent_diffuser_60` | 0.59 x 0.04 x 0.59 | ceiling | ward17 level38 | 344 | dynamic | square four-way ceiling diffuser 0.6 m |
| `vent_grille_dark_60x15` | 0.60 x 0.15 x 0.01 | wall | residence level38 | 880 | dynamic | slim dark grille 0.6 x 0.15 m |
| `vent_grille_floor_loose` | 0.60 x 0.01 x 0.30 | floor | ward17 any | 1156 | dynamic | grille fallen off the wall, lying on the floor, movable 1.2 kg |
| `vent_grille_wall_30x15` | 0.30 x 0.15 x 0.01 | wall | any | 844 | dynamic | louvred air grille 0.3 x 0.15 m |
| `vent_grille_wall_60x30` | 0.60 x 0.30 x 0.01 | wall | ward17 any | 1156 | dynamic | louvred air grille 0.6 x 0.3 m, painted, dusty |
| `wall_socket_classic` | 0.09 x 0.09 x 0.01 | wall | ward17 any | 392 | dynamic | yellowed wall socket |
| `wall_socket_classic_2` | 0.15 x 0.09 x 0.01 | wall | ward17 any | 552 | dynamic | yellowed double wall socket |
| `wall_socket_modern` | 0.09 x 0.09 x 0.01 | wall | residence level38 | 204 | dynamic | flat dark wall socket |
| `wall_socket_modern_2` | 0.15 x 0.09 x 0.01 | wall | residence level38 | 348 | dynamic | flat dark double wall socket |
| `wall_socket_white_2` | 0.15 x 0.09 x 0.01 | wall | level38 any | 348 | dynamic | flat white double wall socket |
| `wall_switch_classic_1` | 0.09 x 0.09 x 0.02 | wall | ward17 any | 552 | dynamic | yellowed rocker switch, one gang |
| `wall_switch_classic_2` | 0.09 x 0.09 x 0.02 | wall | ward17 any | 688 | dynamic | yellowed rocker switch, two gangs |
| `wall_switch_modern_1` | 0.09 x 0.09 x 0.01 | wall | residence level38 | 244 | dynamic | flat dark switch, one gang |
| `wall_switch_modern_3` | 0.09 x 0.09 x 0.01 | wall | residence level38 | 516 | dynamic | flat dark switch, three gangs |
| `wall_switch_white_2` | 0.09 x 0.09 x 0.01 | wall | level38 any | 380 | dynamic | flat white switch, two gangs |

### Shared storage and mission items
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `ammo_box` | 0.31 x 0.22 x 0.16 | floor | any | 1654 | dynamic | steel ammunition box, olive, stencilled, movable 7 kg |
| `ammo_box_open` | 0.43 x 0.44 x 0.16 | floor | any | 516 | dynamic | ammunition box, lid open, cartons inside, movable 5 kg |
| `cable_coil` | 0.61 x 0.09 x 0.36 | floor | any | 1240 | dynamic | coiled cable on the floor, movable 3 kg |
| `cable_drum` | 0.77 x 0.65 x 0.78 | floor | any | 7340 | static | wooden cable drum 0.6 m, half wound |
| `cardboard_box_a` | 0.46 x 0.32 x 0.36 | floor | any | 1090 | dynamic | sealed carton 0.45 x 0.35 x 0.32 m, printed, movable 5 kg |
| `cardboard_box_b` | 0.61 x 0.40 x 0.41 | floor | any | 1170 | dynamic | sealed carton 0.60 x 0.40 x 0.40 m, dented, movable 8 kg |
| `cardboard_box_open` | 0.74 x 0.48 x 0.50 | floor | any | 1694 | dynamic | open carton, flaps up, empty, movable 0.8 kg |
| `cardboard_boxes_stack` | 1.09 x 1.10 x 0.47 | floor | any | 5496 | static | stack of five cartons, slightly askew, 1.2 m high |
| `cardboard_flat` | 0.97 x 0.69 x 0.17 | floor | any | 1404 | dynamic | flattened cartons leaning in a bundle; place against a wall |
| `document_case_sealed` | 0.42 x 0.10 x 0.36 | table | any | 2208 | dynamic | mission item: sealed aluminium document case with numbered seal, movable 3.5 kg |
| `encrypted_drive_case` | 0.26 x 0.25 x 0.24 | table | any | 1828 | dynamic | mission item: encrypted drive in a small rugged case, lid open, movable 1.8 kg |
| `field_dressing_pouch` | 0.15 x 0.03 x 0.10 | table | any | 648 | dynamic | sealed field dressing pouch, movable 0.15 kg |
| `medical_pouch` | 0.21 x 0.09 x 0.18 | table | any | 896 | dynamic | olive trauma pouch with cross patch, zipped, movable 0.7 kg |
| `pallet` | 1.20 x 0.15 x 0.80 | floor | any | 2152 | static | wooden pallet 1.2 x 0.8 m |
| `pallet_boxes_tarp` | 1.50 x 0.90 x 1.20 | floor | any | 12392 | static | pallet of cartons under a tarpaulin |
| `pallets_stack` | 1.25 x 0.73 x 0.85 | floor | any | 10760 | static | stack of five pallets |
| `rubbish_bag_black` | 0.49 x 0.63 x 0.54 | floor | any | 2128 | dynamic | tied black refuse sack, movable 6 kg |
| `rubbish_bag_yellow` | 0.50 x 0.59 x 0.49 | floor | ward17 | 2128 | dynamic | tied yellow clinical waste sack, movable 5 kg |
| `rubbish_bags_pile` | 1.08 x 0.62 x 0.87 | floor | any | 6384 | dynamic | heap of three sacks |
| `tarp_draped_large` | 2.12 x 1.05 x 1.33 | floor | any | 5376 | static | tarpaulin over stored furniture, 1.7 x 1.2 x 1.1 m |
| `tarp_floor` | 1.49 x 0.24 x 1.20 | floor | any | 2816 | dynamic | tarpaulin lying in folds on the floor |
| `work_light_off` | 0.84 x 1.69 x 0.79 | floor | any | 4172 | dynamic | twin LED work light on a tripod, off |
| `work_light_on` | 0.84 x 1.69 x 0.79 | floor | any | 4172 | dynamic | twin LED work light on a tripod, 1.68 m, lit |

### Training hall
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `target_paper_civilian` | 0.50 x 1.67 x 0.34 | floor | training | 1034 | dynamic | paper silhouette with raised hands: do not shoot |
| `target_paper_rings` | 0.50 x 1.67 x 0.34 | floor | training | 1234 | dynamic | ring target on a stand |
| `target_paper_threat` | 0.50 x 1.67 x 0.34 | floor | training | 1442 | dynamic | paper silhouette on a stand, scored, bullet holes |
| `target_steel_round` | 0.70 x 1.58 x 0.74 | floor | training | 1884 | static | hanging steel disc target on an A-frame |
| `target_steel_torso` | 0.70 x 1.58 x 0.74 | floor | training | 2312 | static | hanging steel torso target on an A-frame, splash marks |
| `training_barrel` | 0.60 x 0.88 x 0.60 | floor | training any | 1652 | static | blue plastic barrel 0.88 m |
| `training_sandbags` | 1.40 x 0.47 x 0.56 | floor | training any | 10080 | static | low sandbag wall 1.2 x 0.45 m |
| `training_tape_marker` | 0.32 x 0.00 x 0.32 | floor | training | 104 | dynamic | yellow floor tape cross 0.4 m |
| `training_wall_120` | 1.20 x 2.40 x 0.78 | floor | training any | 2508 | static | plywood wall 1.2 x 2.4 m on feet |
| `training_wall_240` | 2.40 x 2.40 x 0.78 | floor | training any | 2838 | static | plywood wall 2.4 x 2.4 m on feet |
| `training_wall_door_240` | 2.40 x 2.40 x 0.78 | floor | training any | 4358 | static | plywood wall 2.4 x 2.4 m with a 0.95 x 2.1 m doorway |
| `training_wall_low_120` | 1.20 x 1.10 x 0.78 | floor | training any | 1812 | static | plywood barricade 1.2 x 1.1 m |
| `training_wall_port_120` | 1.20 x 2.00 x 0.78 | floor | training any | 4312 | static | barricade 1.2 x 2.0 m with two firing ports |
| `training_wall_window_240` | 2.40 x 2.40 x 0.78 | floor | training any | 5042 | static | plywood wall 2.4 x 2.4 m with a window opening 1.0 x 0.9 m |

### Signage
| id | size m | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `sign_exit_ceiling_dead` | 0.44 x 0.26 x 0.05 | ceiling | any | 520 | dynamic | emergency exit sign, dark, double sided on a ceiling stem |
| `sign_exit_ceiling_left_dead` | 0.44 x 0.26 x 0.05 | ceiling | any | 520 | dynamic | emergency exit sign, dark, double sided on a ceiling stem |
| `sign_exit_ceiling_left_lit` | 0.44 x 0.26 x 0.05 | ceiling | any | 520 | dynamic | emergency exit sign, lit, double sided on a ceiling stem |
| `sign_exit_ceiling_lit` | 0.44 x 0.26 x 0.05 | ceiling | any | 520 | dynamic | emergency exit sign, lit, double sided on a ceiling stem |
| `sign_exit_ceiling_right_dead` | 0.44 x 0.26 x 0.05 | ceiling | any | 520 | dynamic | emergency exit sign, dark, double sided on a ceiling stem |
| `sign_exit_ceiling_right_lit` | 0.44 x 0.26 x 0.05 | ceiling | any | 520 | dynamic | emergency exit sign, lit, double sided on a ceiling stem |
| `sign_exit_dead` | 0.44 x 0.17 x 0.04 | wall | any | 362 | dynamic | emergency exit sign, dark |
| `sign_exit_left_dead` | 0.44 x 0.17 x 0.04 | wall | any | 362 | dynamic | emergency exit sign, dark |
| `sign_exit_left_lit` | 0.44 x 0.17 x 0.04 | wall | any | 362 | dynamic | emergency exit sign, lit |
| `sign_exit_lit` | 0.44 x 0.17 x 0.04 | wall | any | 362 | dynamic | emergency exit sign, lit |
| `sign_exit_right_dead` | 0.44 x 0.17 x 0.04 | wall | any | 362 | dynamic | emergency exit sign, dark |
| `sign_exit_right_lit` | 0.44 x 0.17 x 0.04 | wall | any | 362 | dynamic | emergency exit sign, lit |
| `sign_extinguisher` | 0.18 x 0.22 x 0.01 | wall | any | 366 | dynamic | fire extinguisher sign |
| `sign_fire_door` | 0.22 x 0.07 x 0.01 | wall | any | 318 | dynamic | fire door notice |
| `sign_hv` | 0.18 x 0.22 x 0.01 | wall | any | 366 | dynamic | electrical hazard sign |
| `sign_l38_3801` | 0.20 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | door plate 3801 Boardroom |
| `sign_l38_3804` | 0.20 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | door plate 3804 Meeting Room |
| `sign_l38_3807` | 0.20 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | door plate 3807 Meeting Room |
| `sign_l38_3812` | 0.20 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | door plate 3812 Trading Floor |
| `sign_l38_3815` | 0.20 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | door plate 3815 Server Room |
| `sign_l38_3818` | 0.20 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | door plate 3818 Executive Office |
| `sign_l38_3820` | 0.20 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | door plate 3820 Pantry |
| `sign_l38_3822` | 0.20 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | door plate 3822 Print Room |
| `sign_l38_direction` | 1.05 x 0.81 x 0.03 | ceiling | level38 | 656 | dynamic | suspended direction sign, double sided, hangs 0.42 m below the ceiling |
| `sign_l38_floor` | 0.50 x 0.70 x 0.02 | wall | level38 | 150 | dynamic | floor marker by the lifts |
| `sign_l38_stairs` | 0.16 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | pictogram plate Stairs |
| `sign_l38_wc_a` | 0.16 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | pictogram plate Accessible |
| `sign_l38_wc_m` | 0.16 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | pictogram plate Men |
| `sign_l38_wc_w` | 0.16 x 0.20 x 0.00 | wall | level38 | 126 | dynamic | pictogram plate Women |
| `sign_no_entry` | 0.18 x 0.22 x 0.01 | wall | any | 366 | dynamic | no entry sign |
| `sign_no_smoking` | 0.18 x 0.22 x 0.01 | wall | any | 366 | dynamic | no smoking sign |
| `sign_res_camera` | 0.16 x 0.06 x 0.01 | wall | residence | 318 | dynamic | small engraved steel label |
| `sign_res_cellar` | 0.16 x 0.06 x 0.01 | wall | residence | 318 | dynamic | small engraved steel label |
| `sign_res_garage` | 0.16 x 0.06 x 0.01 | wall | residence | 318 | dynamic | small engraved steel label |
| `sign_res_number` | 0.22 x 0.22 x 0.01 | wall | residence | 366 | dynamic | house number plate |
| `sign_res_plant` | 0.16 x 0.06 x 0.01 | wall | residence | 318 | dynamic | small engraved steel label |
| `sign_res_private` | 0.16 x 0.06 x 0.01 | wall | residence | 318 | dynamic | small engraved steel label |
| `sign_w17_archive` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Medical Records |
| `sign_w17_boiler` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Boiler Room |
| `sign_w17_directory` | 0.63 x 0.84 x 0.02 | wall | ward17 | 178 | dynamic | floor directory of the hospital |
| `sign_w17_electric` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Electrical Room |
| `sign_w17_floor3` | 0.40 x 0.40 x 0.00 | wall | ward17 | 2 | dynamic | painted floor number |
| `sign_w17_isolation` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Isolation |
| `sign_w17_laundry` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Soiled Linen |
| `sign_w17_nurses` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Nurses' Station |
| `sign_w17_or1` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Theatre 1 |
| `sign_w17_overhead_a` | 1.41 x 0.96 x 0.03 | ceiling | ward17 | 688 | dynamic | overhead direction sign, three lines, double sided, hangs 0.42 m below the ceiling |
| `sign_w17_overhead_b` | 1.41 x 0.80 x 0.03 | ceiling | ward17 | 688 | dynamic | overhead direction sign, two lines, double sided, hangs 0.42 m below the ceiling |
| `sign_w17_overhead_c` | 1.21 x 0.80 x 0.03 | ceiling | ward17 | 656 | dynamic | overhead direction sign, two lines, double sided, hangs 0.42 m below the ceiling |
| `sign_w17_pharmacy` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Pharmacy |
| `sign_w17_radiology` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Radiology |
| `sign_w17_room_01` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate 1701 |
| `sign_w17_room_02` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate 1702 |
| `sign_w17_room_03` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate 1703 |
| `sign_w17_room_04` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate 1704 |
| `sign_w17_room_05` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate 1705 |
| `sign_w17_room_06` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate 1706 |
| `sign_w17_room_07` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate 1707 |
| `sign_w17_room_08` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate 1708 |
| `sign_w17_staff` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Staff Room |
| `sign_w17_stairs` | 0.20 x 0.25 x 0.01 | wall | ward17 | 366 | dynamic | pictogram plate Stairs |
| `sign_w17_storage` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Storage |
| `sign_w17_theatre` | 1.41 x 0.65 x 0.03 | ceiling | ward17 | 688 | dynamic | operating theatre header, double sided, hangs 0.42 m below the ceiling |
| `sign_w17_treatment` | 0.26 x 0.13 x 0.01 | wall | ward17 | 318 | dynamic | door plate Treatment Room |
| `sign_w17_wall` | 2.20 x 0.43 x 0.00 | wall | ward17 | 2 | dynamic | large wall lettering |
| `sign_w17_wc_a` | 0.20 x 0.25 x 0.01 | wall | ward17 | 366 | dynamic | pictogram plate Accessible |
| `sign_w17_wc_m` | 0.20 x 0.25 x 0.01 | wall | ward17 | 366 | dynamic | pictogram plate Men |
| `sign_w17_wc_w` | 0.20 x 0.25 x 0.01 | wall | ward17 | 366 | dynamic | pictogram plate Women |

<!-- ward:end -->

<!-- BEGIN props villa office -->
## Furniture and equipment: THE RESIDENCE, LEVEL 38, sets (owner: props villa and office)

Scenes: `res://assets/models/<id>/<id>.tscn`. Front faces -Z, origin on the floor at the centre of the footprint (wall pieces: on the wall plane, room side is -Z; ceiling pieces: on the ceiling plane, everything hangs below it).
Lights are not included. Every lamp carries a `Marker3D` named `Light` with metadata `light` = `{kind omni|spot|area, kelvin, lumens, range, angle, size, down, flicker}`: put the real light there. Emissive parts already glow. `<lamp>_off` variants exist for the office luminaires.
`gi` = `static` pieces have UV2 and a lightmap size; parts that are too fine (books, clothes, cables, leaves) are separate nodes with GI mode dynamic. Movable pieces have metadata `movable`, `mass`.
Sets are ordinary scenes made of instances, so single pieces can be moved after `editable instances`. Things that open are separate nodes with the pivot in place: `fridge_open/Door`, `server_rack*/Door`, `elevator_front/DoorL|DoorR` (slide by metadata `door_travel`), `wall_clock_office/HourHand|MinuteHand`.
Rebuild: `tools/bl source/props/villa|office/<file>.py --only=<id>`, then `tools/gd tool res://qa/tools/props_build.gd --ids=<id>`. Sets: `python3 source/props/sets.py`.

### THE RESIDENCE and general furniture

Contact sheets: [props_villa_1.png](catalog/props_villa_1.png), [props_villa_2.png](catalog/props_villa_2.png), [props_villa_3.png](catalog/props_villa_3.png), [props_villa_4.png](catalog/props_villa_4.png), [props_villa_5.png](catalog/props_villa_5.png), [props_villa_6.png](catalog/props_villa_6.png), [props_villa_7.png](catalog/props_villa_7.png), [props_villa_8.png](catalog/props_villa_8.png)

| id | size x, y, z (m) | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `sofa_low_3` | 2.94 x 0.87 x 1.06 | floor | residence any | 20240 | static | Low three-seat modular sofa, wool weave, three loose back cushions, two throw pillows, sat-in seats |
| `sofa_low_corner` | 3.00 x 0.90 x 1.73 | floor | residence any | 24962 | static | Low modular sofa with chaise on its left, blanket slipping off the chaise |
| `ottoman_low` | 0.93 x 0.43 x 0.93 | floor | residence any | 3130 | static | Square upholstered ottoman matching the modular sofa |
| `lounge_chair` | 0.72 x 1.03 x 0.84 | floor | residence any | 5148 | static | Lounge chair: bent black steel frame, tan leather seat and back, small headrest |
| `coffee_table_stone` | 1.68 x 0.34 x 0.88 | floor | residence any | 496 | static | Coffee table, two overlapping slabs of black marble on recessed plinths |
| `side_table_drum` | 0.45 x 0.47 x 0.45 | floor | residence any | 1244 | static | Round walnut drum side table, 0.45 m |
| `rug_wool` | 3.00 x 0.01 x 2.00 | floor | residence any | 2640 | static | Hand-tufted wool rug 3.0 x 2.0 m with softly waved edge |
| `rug_wool_large` | 4.21 x 0.01 x 2.90 | floor | residence any | 2640 | static | The same wool rug, 4.2 x 2.9 m |
| `rug_dark` | 2.40 x 0.06 x 1.70 | floor | residence level38 any | 2640 | static | Dark flat-woven rug 2.4 x 1.7 m, one corner turned up |
| `media_console` | 2.40 x 0.50 x 0.44 | floor | residence any | 3508 | static | Low floating-look media sideboard in walnut, slatted sliding fronts, 2.4 m |
| `tv_75` | 1.66 x 0.95 x 0.07 | wall | residence any | 306 | dynamic | 75-inch flat television, off, thin black bezel, on a wall bracket |
| `hifi_amp` | 0.43 x 0.11 x 0.36 | table | residence any | 1674 | static | Integrated amplifier, brushed front, three knobs (movable) |
| `record_player` | 0.44 x 0.40 x 0.40 | table | residence any | 3326 | dynamic | Belt-drive turntable, record on the platter, arm lifted, clear lid open (movable) |
| `records_leaning` | 0.20 x 0.32 x 0.31 | table | residence any | 1012 | dynamic | A row of twenty records, some leaning |
| `speaker_tower` | 0.26 x 1.03 x 0.36 | floor | residence any | 3732 | static | Floor-standing loudspeaker, walnut cabinet, exposed drivers |
| `fireplace_linear` | 2.60 x 1.30 x 0.42 | wall | residence any | 3904 | static | Linear gas fireplace, 1.8 m, chimney breast of black marble 0.41 m deep, steel surround, ember bed and logs, glows. Stands against the wall, no niche needed; origin on the wall at floor level |
| `log_basket` | 0.62 x 0.53 x 0.38 | floor | residence any | 2600 | static | Black steel log holder with split firewood |
| `floor_lamp_arc` | 0.40 x 1.54 x 1.10 | floor | residence any | 2180 | dynamic | Slim floor lamp, black stem, linen drum shade, lit |
| `reading_lamp` | 0.25 x 1.31 x 0.73 | floor | residence any | 1380 | dynamic | Reading floor lamp with articulated arm and small spun-metal head, lit |
| `table_lamp_ceramic` | 0.30 x 0.46 x 0.30 | table | residence any | 3688 | dynamic | Table lamp, ribbed black ceramic base, linen shade, lit |
| `wall_lamp_bar` | 0.09 x 0.50 x 0.07 | wall | residence any | 472 | dynamic | Wall light, vertical brass bar with opal tube, lit |
| `pendant_dome` | 0.45 x 1.27 x 0.45 | ceiling | residence any | 3380 | dynamic | Matt black dome pendant 0.45 m on a 1.1 m cable, white inside, lit |
| `pendant_linear` | 1.80 x 1.26 x 0.05 | ceiling | residence level38 any | 360 | dynamic | Linear pendant 1.8 m, black extrusion, warm diffuser, 1.2 m drop, lit |
| `curtain_heavy_120` | 1.20 x 2.90 x 0.14 | floor | residence any | 2688 | static | Heavy lined drape 1.2 x 2.9 m, hangs in soft folds, blocks sight |
| `curtain_heavy_240` | 2.40 x 2.90 x 0.14 | floor | residence any | 5760 | static | Heavy lined drape 2.4 x 2.9 m, drawn |
| `curtain_heavy_open` | 0.55 x 2.90 x 0.15 | floor | residence any | 2688 | static | Heavy drape pushed aside, tight folds 0.55 m wide |
| `curtain_tall_300` | 3.00 x 5.60 x 0.13 | floor | residence any | 6912 | static | Double-height drape 3.0 x 5.6 m |
| `curtain_rail_300` | 3.00 x 0.03 x 0.02 | ceiling | residence any | 44 | dynamic | Recessed-look black curtain rail 3.0 m |
| `dining_table_260` | 2.60 x 0.74 x 1.00 | floor | residence any | 1008 | static | Walnut dining table 2.6 x 1.0 m, undercut top, two folded black steel legs |
| `dining_chair` | 0.49 x 0.80 x 0.51 | floor | residence level38 any | 3346 | static | Dining chair, walnut frame with curved back rail, wool seat pad |
| `dining_bench` | 1.80 x 0.45 x 0.38 | floor | residence any | 876 | static | Walnut bench 1.8 m |
| `bar_stool` | 0.42 x 0.85 x 0.44 | floor | residence level38 any | 2748 | static | Counter stool 0.66 m, black steel, cognac leather seat with low back |
| `kitchen_island` | 2.80 x 1.27 x 1.05 | floor | residence any | 3910 | static | Kitchen island 2.8 x 1.05 m: black marble waterfall top, walnut fronts, undermount sink with tap, flush hob. Front = working side |
| `kitchen_wall_run` | 3.60 x 2.48 x 0.62 | floor | residence level38 any | 1152 | static | Wall kitchen 3.6 m: walnut base units, marble worktop and splashback, floating shelf with light strip, black wall cupboards |
| `kitchen_tall_units` | 1.84 x 2.42 x 0.63 | floor | residence any | 1972 | static | Tall unit wall 1.8 x 2.4 m: pantry, oven with combi oven above, integrated refrigerator (closed) |
| `fridge_open` | 0.85 x 2.00 x 1.20 | floor | residence level38 any | 8328 | static | Refrigerator 0.6 x 0.65 x 2.0 m standing open, lit, stocked shelves; the only light in a dark kitchen |
| `extractor_ceiling` | 1.20 x 0.95 x 0.60 | ceiling | residence any | 1088 | static | Ceiling extractor over an island, black steel box 1.2 x 0.6 m on two rods, filters, light strip, 0.75 m drop |
| `frying_pan` | 0.34 x 0.10 x 0.58 | table | residence any | 1354 | dynamic | Cast frying pan with a wooden spoon and the start of a sauce (movable) |
| `saucepan` | 0.41 x 0.16 x 0.21 | table | residence level38 any | 1304 | dynamic | Steel saucepan with lid askew (movable) |
| `cutting_board_veg` | 0.44 x 0.06 x 0.30 | table | residence any | 2592 | dynamic | Cutting board with half-chopped vegetables and a chef's knife (movable) |
| `knife_block` | 0.10 x 0.34 x 0.22 | table | residence any | 680 | dynamic | Walnut knife block, one knife missing (movable) |
| `kettle` | 0.17 x 0.18 x 0.32 | table | residence level38 any | 1808 | dynamic | Matt black gooseneck kettle on its base (movable) |
| `dish_towel_hung` | 0.51 x 0.47 x 0.09 | wall | residence any | 3124 | dynamic | Linen kitchen towel over a rail |
| `soap_bottles` | 0.16 x 0.19 x 0.08 | table | residence level38 any | 1184 | dynamic | Hand soap and washing-up liquid by the sink (movable) |
| `plate_dinner` | 0.27 x 0.02 x 0.27 | table | residence any | 792 | dynamic | Dinner plate 27 cm (movable) |
| `bowl_small` | 0.15 x 0.06 x 0.15 | table | residence any | 720 | dynamic | Small bowl 15 cm (movable) |
| `plate_stack` | 0.27 x 0.14 x 0.27 | table | residence any | 7632 | dynamic | Stack of six plates and four bowls (movable) |
| `wine_glass` | 0.08 x 0.21 x 0.08 | table | residence any | 1216 | dynamic | Wine glass, empty with a trace (movable) |
| `wine_glass_red` | 0.08 x 0.21 x 0.08 | table | residence any | 1496 | dynamic | Wine glass one third full of red wine (movable) |
| `wine_glass_fallen` | 0.17 x 0.09 x 0.22 | table | residence any | 1216 | dynamic | Wine glass on its side (movable) |
| `tumbler` | 0.07 x 0.09 x 0.07 | table | residence any level38 | 280 | dynamic | Water glass, empty (movable) |
| `tumbler_water` | 0.07 x 0.09 x 0.07 | table | residence any level38 | 392 | dynamic | Water glass, half full (movable) |
| `wine_bottle` | 0.07 x 0.30 x 0.07 | table | residence any | 1016 | dynamic | Red wine bottle with label, corked (movable) |
| `wine_bottle_open` | 0.16 x 0.30 x 0.09 | table | residence any | 968 | dynamic | Opened red wine bottle, cork beside it (movable) |
| `whisky_bottle` | 0.09 x 0.26 x 0.09 | table | residence any | 564 | dynamic | Square whisky decanter with stopper, one third full (movable) |
| `candle_holder` | 0.10 x 0.26 x 0.10 | table | residence any | 710 | dynamic | Black candle holder with a half-burnt candle, unlit (movable) |
| `candle_lit` | 0.10 x 0.29 x 0.10 | table | residence any | 770 | dynamic | The same candle, lit (small light marker) (movable) |
| `place_setting_eaten` | 0.56 x 0.21 x 0.40 | table | residence any | 4488 | dynamic | Place setting, half-eaten meal, crossed cutlery, wine and water glass, crumpled napkin. Front = the diner's side |
| `place_setting_eaten_b` | 0.55 x 0.21 x 0.43 | table | residence any | 4208 | dynamic | Second half-eaten setting, knife fallen aside |
| `place_setting_eaten_c` | 0.73 x 0.11 x 0.44 | table | residence any | 4056 | dynamic | Third setting, barely touched, glass overturned |
| `place_setting_empty` | 0.46 x 0.22 x 0.39 | table | residence any | 3808 | dynamic | Clean place setting, never used |
| `serving_dish` | 0.49 x 0.12 x 0.25 | table | residence any | 2300 | dynamic | Serving dish with the rest of a roast and a carving fork (movable) |
| `bread_board` | 0.42 x 0.09 x 0.25 | table | residence any | 1384 | dynamic | Bread board with a cut loaf, slices, crumbs and a bread knife (movable) |
| `fruit_bowl` | 0.31 x 0.14 x 0.31 | table | residence level38 any | 2512 | dynamic | Turned walnut bowl with apples, pears and lemons (movable) |
| `espresso_cup` | 0.15 x 0.06 x 0.13 | table | residence level38 any | 1892 | dynamic | Espresso cup on a saucer, half drunk (movable) |
| `vase_tall` | 0.40 x 1.13 x 0.45 | table | residence level38 any | 5180 | dynamic | Tall matt black vase with three bare branches |
| `bookshelf_240` | 2.40 x 2.45 x 0.33 | floor | residence level38 any | 17646 | static | Wall-high bookshelf 2.4 x 2.45 m, walnut shelves in a black steel frame, about 150 books, ceramics, boxes, gaps |
| `books_row_60` | 0.58 x 0.28 x 0.20 | table | residence level38 any | 2014 | dynamic | Row of standing books, 0.6 m (movable) |
| `books_row_35` | 0.30 x 0.29 x 0.20 | table | residence level38 any | 954 | dynamic | Short row of books, last one leaning (movable) |
| `books_stack` | 0.26 x 0.12 x 0.19 | table | residence level38 any | 424 | dynamic | Four books lying in a stack (movable) |
| `books_stack_tall` | 0.33 x 0.27 x 0.25 | table | residence level38 any | 954 | dynamic | Floor stack of nine books (movable) |
| `coffee_table_books` | 0.30 x 0.09 x 0.35 | table | residence level38 any | 1032 | dynamic | Two large picture books, reading glasses on top (movable) |
| `magazines_fan` | 0.36 x 0.02 x 0.36 | table | residence level38 any | 342 | dynamic | Three magazines fanned out (movable) |
| `book_open` | 0.30 x 0.02 x 0.22 | table | residence level38 any | 228 | dynamic | Open book, face up (movable) |
| `letters_pile` | 0.30 x 0.01 x 0.35 | table | residence level38 any | 200 | dynamic | Small pile of opened letters and envelopes (movable) |
| `desk_study` | 1.80 x 0.76 x 0.80 | floor | residence any | 1012 | static | Study desk 1.8 x 0.8 m, walnut top on black steel, two slim drawers |
| `desk_lamp` | 0.17 x 0.44 x 0.49 | table | residence level38 any | 508 | dynamic | Slim LED desk lamp, black, lit (movable) |
| `photo_frame_a` | 0.17 x 0.22 x 0.10 | table | residence level38 any | 158 | dynamic | Standing framed photograph, coast (movable) |
| `photo_frame_b` | 0.22 x 0.17 x 0.10 | table | residence level38 any | 158 | dynamic | Standing framed photograph, two people on a pier (movable) |
| `photo_frame_c` | 0.15 x 0.20 x 0.10 | table | residence level38 any | 158 | dynamic | Standing framed photograph, mountain (movable) |
| `chess_board` | 0.49 x 0.11 x 0.42 | table | residence any | 4340 | dynamic | Chess board with an unfinished game (movable) |
| `art_field_large` | 1.20 x 1.60 x 0.04 | wall | residence level38 any | 110 | dynamic | Large abstract painting 1.2 x 1.6 m, blue-black over ochre, thin walnut frame. Origin = picture centre |
| `art_ink` | 0.90 x 1.20 x 0.04 | wall | residence level38 any | 110 | dynamic | Gestural ink on paper 0.9 x 1.2 m, black frame |
| `art_strata_wide` | 2.20 x 1.10 x 0.04 | wall | residence level38 any | 110 | dynamic | Wide layered landscape 2.2 x 1.1 m, over the sofa |
| `art_arcs` | 0.90 x 0.90 x 0.04 | wall | residence level38 any | 110 | dynamic | Hard-edged arcs 0.9 x 0.9 m |
| `art_photo_a` | 0.60 x 0.72 x 0.03 | wall | residence level38 any | 114 | dynamic | Sea photograph 1 of 3, white mount, black frame, glazed |
| `art_photo_b` | 0.60 x 0.72 x 0.03 | wall | residence level38 any | 114 | dynamic | Sea photograph 2 of 3 |
| `art_photo_c` | 0.60 x 0.72 x 0.03 | wall | residence level38 any | 114 | dynamic | Sea photograph 3 of 3 |
| `sculpture_ring` | 0.34 x 0.40 x 0.14 | table | residence level38 any | 1068 | dynamic | Brass ring sculpture on a black marble block (movable) |
| `sculpture_plinth` | 0.38 x 1.55 x 0.36 | floor | residence level38 any | 2508 | static | Smooth abstract stone form on a white plinth, 1.6 m |
| `bed_platform_made` | 1.90 x 0.98 x 2.27 | floor | residence any | 15196 | static | Platform bed 1.6 x 2.0 m, made: duvet, four pillows, throw across the foot |
| `bed_platform_unmade` | 1.90 x 0.98 x 2.22 | floor | residence any | 18850 | static | The same bed slept in: duvet thrown back in heavy folds, dented pillows, creased sheet |
| `bed_single_guest` | 1.30 x 0.98 x 2.22 | floor | residence any | 6396 | static | Guest bed 1.0 x 2.0 m, grey cover, one pillow |
| `bedside_table` | 0.50 x 0.45 x 0.46 | floor | residence any | 432 | static | Bedside table, one drawer slightly open, open shelf |
| `telephone_desk` | 0.21 x 0.09 x 0.27 | table | residence level38 any | 2174 | dynamic | Cordless-free black desk telephone with coiled cord, receiver on the hook (movable) |
| `telephone_off_hook` | 0.42 x 0.06 x 0.24 | table | residence level38 any | 2262 | dynamic | Desk telephone, receiver lying beside it, cord stretched (movable) |
| `wardrobe_open` | 2.40 x 2.50 x 0.60 | floor | residence any | 27184 | static | Wardrobe system 2.4 x 2.5 m, open: hanging clothes, folded knitwear, shoes, drawers, light strip |
| `wardrobe_closed` | 2.44 x 2.52 x 0.62 | floor | residence any | 508 | static | Wardrobe front 2.4 x 2.5 m, four tall walnut doors, one ajar |
| `suitcase_half_packed` | 0.72 x 0.15 x 1.20 | table | residence any | 5252 | dynamic | Hard-shell suitcase open on the bed or floor, half packed, a shirt hanging out |
| `mirror_standing` | 0.62 x 1.79 x 0.25 | floor | residence any | 110 | dynamic | Full-length mirror 0.6 x 1.8 m leaning, black frame |
| `coat_hooks_wet` | 1.40 x 1.17 x 0.23 | wall | residence any | 8676 | dynamic | Wall rail with five hooks, two dripping wet coats, a scarf and a bag. Rail at the origin (hang at 1.7 m) |
| `umbrella_stand` | 0.24 x 0.89 x 0.24 | floor | residence any | 2460 | dynamic | Black steel umbrella stand with two wet umbrellas, small puddle tray |
| `shoes_pair` | 0.34 x 0.10 x 0.33 | table | residence any | 1616 | dynamic | Pair of black leather shoes, kicked off (movable) |
| `slippers_pair` | 0.26 x 0.07 x 0.33 | table | residence any | 1840 | dynamic | Grey felt slippers by the bed (movable) |
| `bathtub_oval` | 1.70 x 0.58 x 0.80 | floor | residence any | 2332 | static | Freestanding oval tub 1.7 x 0.8 m, matt white mineral cast, waste and overflow |
| `tub_filler` | 0.22 x 1.00 x 0.31 | floor | residence any | 1620 | static | Floor-standing black tub mixer with hand shower |
| `washbasin_console` | 1.40 x 0.65 x 0.50 | wall | residence any | 2080 | static | Wall-hung basin unit 1.4 m: marble top, bowl basin, wall tap, two walnut drawers. Origin on the wall at floor level |
| `washbasin_office` | 0.55 x 0.53 x 0.44 | wall | level38 ward17 any | 1436 | static | Plain wall-hung ceramic basin 0.55 m with chrome mixer and bottle trap. Origin on the wall at floor level |
| `toilet_wall_hung` | 0.37 x 1.06 x 0.54 | wall | residence level38 any | 1264 | static | Wall-hung toilet with soft-close lid and black flush plate. Origin on the wall at floor level |
| `shower_glass` | 1.30 x 2.21 x 1.20 | floor | residence any | 2936 | static | Walk-in shower: 1.2 m glass screen with black profile, rain head, hand shower, thermostat, drain. Wall at -y |
| `towel_rail` | 0.53 x 1.20 x 0.12 | wall | residence any | 6492 | dynamic | Heated black towel ladder with two hung towels |
| `towels_folded` | 0.33 x 0.17 x 0.25 | table | residence any | 2844 | dynamic | Stack of three folded towels (movable) |
| `towel_floor` | 0.61 x 0.21 x 0.37 | floor | residence any | 3464 | dynamic | Damp towel dropped on the floor |
| `mirror_round_lit` | 0.80 x 0.80 x 0.03 | wall | residence any | 1608 | dynamic | Round mirror 0.8 m with a soft backlight ring, lit |
| `mirror_wide` | 1.40 x 0.90 x 0.02 | wall | residence level38 ward17 any | 58 | dynamic | Plain wall mirror 1.4 x 0.9 m |
| `toilet_roll_holder` | 0.16 x 0.16 x 0.13 | wall | residence level38 ward17 any | 604 | dynamic | Toilet roll on a black holder, loose end hanging |
| `bath_mat` | 0.80 x 0.02 x 0.50 | floor | residence any | 236 | dynamic | Tufted bath mat, wet footprints |
| `toiletries` | 0.28 x 0.18 x 0.15 | table | residence any | 1568 | dynamic | Tray with toothbrush glass, bottles and cream jar (movable) |
| `shelving_garage` | 1.83 x 2.00 x 0.48 | floor | residence level38 any | 9944 | static | Steel garage shelving 1.8 x 2.0 m loaded with totes, cartons, paint cans and tools |
| `tool_board` | 1.60 x 0.90 x 0.06 | wall | residence any | 10080 | dynamic | Perforated steel tool board 1.6 x 0.9 m with hammers, saw, wrenches, pliers, screwdrivers; one hook empty |
| `workbench` | 1.80 x 1.03 x 0.83 | floor | residence any | 2560 | static | Workbench 1.8 m, thick oak top, steel frame, vice, drawers, clutter shelf |
| `boiler_wall` | 0.44 x 1.49 x 0.38 | wall | residence level38 ward17 any | 1762 | static | Wall-hung gas boiler with display, insulated pipes and flue |
| `water_softener` | 0.33 x 0.71 x 0.61 | floor | residence any | 990 | static | Water softener: resin tank and brine cabinet with control head, hoses |
| `washing_machine` | 0.60 x 0.87 x 0.62 | floor | residence ward17 any | 2178 | static | Front-loading washing machine, glass porthole, laundry inside |
| `bicycle` | 0.57 x 1.00 x 1.75 | floor | residence any | 7558 | dynamic | City bicycle, matt black frame, leather saddle, leaning slightly on its stand |
| `jerrycan` | 0.34 x 0.48 x 0.18 | floor | residence any | 1152 | dynamic | Dark green steel jerrycan (movable) |
| `carton_medium` | 0.45 x 0.32 x 0.35 | floor | residence level38 ward17 any | 80 | dynamic | Taped cardboard box 0.45 m (movable) |
| `carton_small` | 0.30 x 0.18 x 0.24 | floor | residence level38 ward17 any | 80 | dynamic | Small taped cardboard box (movable) |
| `carton_stack` | 1.02 x 0.73 x 0.42 | floor | residence level38 ward17 any | 320 | static | Four moving boxes stacked against a wall |
| `tote_dark` | 0.40 x 0.24 x 0.31 | floor | residence level38 ward17 any | 400 | dynamic | Lidded plastic storage box (movable) |
| `tote_grey` | 0.50 x 0.30 x 0.39 | floor | residence level38 ward17 any | 400 | dynamic | Large grey storage box (movable) |
| `toolbox_red` | 0.43 x 0.26 x 0.21 | floor | residence level38 ward17 any | 396 | dynamic | Dark red steel toolbox (movable) |
| `hose_coil` | 0.35 x 0.12 x 0.34 | floor | residence level38 ward17 any | 4032 | dynamic | Coiled cable or hose (movable) |
| `paint_can` | 0.17 x 0.20 x 0.16 | floor | residence level38 ward17 any | 612 | dynamic | Paint can (movable) |
| `tree_garden` | 3.00 x 3.58 x 3.26 | floor | residence level38 any | 12648 | static | Multi-stem tree for the interior garden, 3.6 m, light airy crown, alpha-tested leaves with wind |
| `tree_garden_small` | 2.70 x 2.46 x 1.65 | floor | residence level38 any | 7592 | static | Young tree 2.4 m, single stem |
| `fern_large` | 0.96 x 0.51 x 1.04 | floor | residence level38 any | 408 | dynamic | Fern, 0.9 m across, wind |
| `fern_small` | 0.53 x 0.35 x 0.52 | floor | residence level38 any | 264 | dynamic | Fern, 0.5 m across, wind |
| `grass_tuft` | 0.69 x 0.55 x 0.57 | floor | residence level38 any | 112 | dynamic | Ornamental grass tuft 0.5 m, wind |
| `grass_low` | 0.65 x 0.31 x 0.77 | floor | residence level38 any | 208 | dynamic | Low sedge patch 0.6 m wide, wind |
| `broadleaf_low` | 0.77 x 0.38 x 0.80 | floor | residence level38 any | 1118 | dynamic | Low broad-leaf plant 0.6 m, wind |
| `planter_round` | 1.19 x 1.10 x 1.32 | floor | residence level38 any | 2320 | dynamic | Round fibre-concrete planter 0.6 m with a broad-leaf plant, 1.3 m tall |
| `planter_long` | 2.02 x 1.14 x 0.86 | floor | residence level38 any | 1188 | static | Long black steel planter 1.6 x 0.4 m with ferns and grasses, a low room divider |
| `planter_tree` | 2.43 x 2.89 x 1.91 | floor | residence level38 any | 8428 | static | Square concrete planter 0.7 m with a 2.6 m indoor tree and ferns |
| `stones_garden` | 1.17 x 0.50 x 0.73 | floor | residence any | 2688 | static | Group of three weathered garden boulders |
| `ivy_wall` | 2.48 x 2.38 x 0.55 | wall | residence any | 2680 | dynamic | Loose climbing plant for a concrete wall, 1.6 x 2.4 m, wind. Origin at the foot |

### LEVEL 38 and general office

Contact sheets: [props_office_1.png](catalog/props_office_1.png), [props_office_2.png](catalog/props_office_2.png), [props_office_3.png](catalog/props_office_3.png), [props_office_4.png](catalog/props_office_4.png), [props_office_5.png](catalog/props_office_5.png), [props_office_6.png](catalog/props_office_6.png)

| id | size x, y, z (m) | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `task_chair` | 0.70 x 1.16 x 0.70 | floor | level38 any ward17 | 10580 | dynamic | Mesh-back task chair: five-star aluminium base, twin casters, upholstered seat, lumbar pad, arms. HERO |
| `task_chair_jacket` | 0.70 x 1.16 x 0.70 | floor | level38 any | 12396 | dynamic | Task chair with a charcoal suit jacket over the back |
| `task_chair_noarms` | 0.70 x 1.16 x 0.70 | floor | level38 any ward17 | 9828 | dynamic | Task chair without arms, blue-grey seat, black base |
| `desk_bench_2` | 1.59 x 1.13 x 1.62 | floor | level38 any | 1804 | static | Double workstation, two 1.6 m desks face to face, fabric screen, cable tray |
| `desk_bench_4` | 3.19 x 1.13 x 1.62 | floor | level38 any | 3164 | static | Four-person bench 3.2 x 1.6 m, face to face, fabric screens |
| `desk_bench_6` | 4.79 x 1.13 x 1.62 | floor | level38 any | 4524 | static | Six-person bench 4.8 x 1.6 m |
| `desk_single` | 1.60 x 0.73 x 0.80 | floor | level38 any ward17 | 1170 | static | Single desk 1.6 x 0.8 m, white steel legs, modesty panel |
| `pedestal_drawers` | 0.42 x 0.57 x 0.59 | floor | level38 any ward17 | 3076 | static | Mobile pedestal, three drawers, lock, cushion-free top |
| `monitor_27_a` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, trading dashboard (movable) |
| `monitor_27_b` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, spreadsheet (movable) |
| `monitor_27_c` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, report document (movable) |
| `monitor_27_d` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, mail (movable) |
| `monitor_27_e` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, line charts (movable) |
| `monitor_27_f` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, slides (movable) |
| `monitor_27_g` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, terminal and logs (movable) |
| `monitor_27_h` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, login screen, locked (movable) |
| `monitor_27_off` | 0.61 x 0.52 x 0.19 | table | level38 any ward17 | 582 | dynamic | 27-inch monitor on a stand, asleep, amber LED (movable) |
| `monitor_ultrawide` | 0.82 x 0.50 x 0.19 | table | level38 any | 524 | dynamic | 34-inch curved monitor, charts |
| `monitors_dual_a` | 1.23 x 0.63 x 0.22 | table | level38 any | 1828 | dynamic | Two 27-inch monitors on a dual arm: trading and charts. Clamps to the rear desk edge |
| `monitors_dual_b` | 1.23 x 0.63 x 0.22 | table | level38 any | 1828 | dynamic | Two monitors on a dual arm: spreadsheet and mail |
| `monitors_dual_c` | 1.23 x 0.63 x 0.22 | table | level38 any | 1828 | dynamic | Two monitors on a dual arm: terminal, second asleep |
| `monitors_dual_off` | 1.23 x 0.63 x 0.22 | table | level38 any | 1828 | dynamic | Two monitors on a dual arm, asleep |
| `keyboard` | 0.44 x 0.02 x 0.13 | table | level38 any ward17 | 4700 | dynamic | Full-size keyboard with legends. Front = the user's side (movable) |
| `mouse` | 0.06 x 0.04 x 0.11 | table | level38 any ward17 | 752 | dynamic | Black wireless mouse (movable) |
| `laptop_open` | 0.33 x 0.22 x 0.29 | table | level38 any residence ward17 | 478 | dynamic | Open laptop, report on screen (movable) |
| `laptop_sleep` | 0.33 x 0.22 x 0.26 | table | level38 any residence ward17 | 478 | dynamic | Open laptop, asleep (movable) |
| `laptop_closed` | 0.32 x 0.02 x 0.22 | table | level38 any residence ward17 | 392 | dynamic | Closed laptop (movable) |
| `docking_station` | 0.20 x 0.03 x 0.28 | table | level38 any ward17 | 672 | dynamic | Docking station with cables |
| `headphones` | 0.19 x 0.16 x 0.08 | table | level38 any ward17 | 1220 | dynamic | Black over-ear headphones (movable) |
| `mug_white` | 0.12 x 0.10 x 0.08 | table | residence level38 ward17 any | 900 | dynamic | Ceramic mug, coffee two thirds full (movable) |
| `mug_dark` | 0.12 x 0.10 x 0.08 | table | residence level38 ward17 any | 900 | dynamic | Dark mug, empty with a dried ring (movable) |
| `mug_red` | 0.12 x 0.10 x 0.08 | table | residence level38 ward17 any | 900 | dynamic | Rust-red mug (movable) |
| `paper_cup_lid` | 0.09 x 0.12 x 0.09 | table | level38 any ward17 | 754 | dynamic | Takeaway coffee cup with lid (movable) |
| `paper_cup_crushed` | 0.06 x 0.08 x 0.11 | table | level38 any ward17 | 520 | dynamic | Crushed paper cup (movable) |
| `notebook_closed` | 0.15 x 0.03 x 0.21 | table | level38 any ward17 | 538 | dynamic | Black notebook with a pen on top (movable) |
| `notebook_open` | 0.30 x 0.02 x 0.21 | table | residence level38 ward17 any | 448 | dynamic | Open notebook with handwritten notes and a pen (movable) |
| `sticky_pad` | 0.08 x 0.01 x 0.08 | table | level38 any ward17 | 14 | dynamic | Pad of sticky notes, written on (movable) |
| `pen_cup` | 0.08 x 0.16 x 0.07 | table | level38 any ward17 | 1718 | dynamic | Steel pen cup with pens and scissors (movable) |
| `paper_tray` | 0.26 x 0.12 x 0.34 | table | level38 any ward17 | 536 | dynamic | Two-tier paper tray with documents (movable) |
| `papers_stack_low` | 0.23 x 0.03 x 0.30 | table | level38 any ward17 | 100 | dynamic | Loose stack of printouts, 3 cm (movable) |
| `papers_stack_high` | 0.26 x 0.16 x 0.34 | table | level38 any ward17 | 480 | dynamic | Untidy tall stack of files, 16 cm (movable) |
| `papers_scattered` | 0.49 x 0.01 x 0.48 | table | level38 any ward17 | 200 | dynamic | Five printed pages spread out: charts, memo, table |
| `paper_ball` | 0.09 x 0.09 x 0.08 | floor | any level38 residence | 168 | dynamic | Crumpled sheet of paper (movable) |
| `desk_plant` | 0.09 x 0.10 x 0.09 | table | residence level38 any | 1352 | dynamic | Small potted succulent (movable) |
| `bag_leather` | 0.54 x 0.40 x 0.31 | floor | residence level38 any | 2392 | dynamic | Cognac leather briefcase standing on the floor, strap on the ground (movable) |
| `backpack` | 0.30 x 0.48 x 0.26 | floor | level38 any | 2404 | dynamic | Black backpack leaning upright (movable) |
| `waste_bin` | 0.28 x 0.33 x 0.28 | floor | level38 any ward17 residence | 826 | dynamic | Round office bin with crumpled paper (movable) |
| `coat_stand` | 0.51 x 1.79 x 0.43 | floor | level38 residence any | 4576 | dynamic | Black coat stand with a raincoat and a scarf |
| `reception_desk` | 3.60 x 1.14 x 0.80 | floor | level38 any | 944 | static | Reception desk 3.6 m: folded white marble front, walnut inner counter, light line at the plinth. Front = visitors; staff side is open |
| `sofa_waiting_2` | 1.76 x 0.77 x 0.80 | floor | level38 any | 8828 | static | Two-seat waiting sofa, black leather on polished legs |
| `sofa_waiting_3` | 2.48 x 0.77 x 0.80 | floor | level38 any | 11956 | static | Three-seat waiting sofa, black leather on polished legs |
| `armchair_lounge` | 0.79 x 0.79 x 0.76 | floor | level38 any residence | 4968 | static | Rounded lounge armchair, grey wool shell, swivel base |
| `table_glass_round` | 0.90 x 0.40 x 0.90 | floor | level38 any residence | 1968 | static | Low round glass table 0.9 m, black steel ring base |
| `access_gates` | 1.72 x 0.98 x 1.40 | floor | level38 any | 1860 | static | Speed gate lane set: three slim steel pedestals with glass wings, two 0.65 m passages. Status lights: left green, right red |
| `elevator_front` | 1.64 x 2.42 x 0.10 | wall | level38 any | 420 | static | Lift front 1.7 x 2.4 m: brushed steel double doors 1.0 m clear (closed), stone-dark architrave. Origin on the wall at floor level; doors are separate nodes DoorL, DoorR |
| `security_desk` | 2.20 x 1.67 x 0.85 | floor | level38 any ward17 | 8640 | static | Security control desk 2.2 m with six camera monitors in two rows, keyboard, radio, mug; cameras 7 and 10 show no signal |
| `meeting_table_glass` | 2.40 x 0.77 x 1.20 | floor | level38 any | 1060 | static | Glass meeting table 2.4 x 1.2 m on a black frame, for six |
| `conference_table` | 5.20 x 1.10 x 1.50 | floor | level38 any | 3892 | static | Boardroom table 5.2 x 1.5 m, boat-shaped walnut top with black inlay, eight gooseneck microphones, cable ports |
| `conference_phone` | 0.28 x 0.04 x 0.31 | table | level38 any | 670 | dynamic | Three-armed conference phone (movable) |
| `chair_conference` | 0.62 x 0.91 x 0.61 | floor | level38 any | 3008 | dynamic | Conference chair: slim black leather sling, polished four-star base, arms |
| `chair_executive` | 0.71 x 1.25 x 0.80 | floor | level38 any residence | 13126 | dynamic | High-back executive swivel chair, black leather, polished five-star base |
| `desk_executive` | 2.20 x 0.75 x 0.95 | floor | level38 any residence | 528 | static | Executive desk 2.2 x 0.95 m, walnut slab with marble inlay, side pedestal, black panel legs |
| `credenza` | 2.00 x 0.66 x 0.48 | floor | level38 any residence | 548 | static | Low walnut credenza 2.0 m, four doors, black plinth, stone top |
| `whiteboard_wall` | 2.40 x 1.21 x 0.09 | wall | level38 any | 466 | dynamic | Whiteboard 2.4 x 1.2 m covered in handwriting: fund diagram, falling chart, four orders |
| `whiteboard_mobile` | 1.91 x 1.85 x 0.60 | floor | level38 any | 2892 | dynamic | Mobile whiteboard 1.8 x 1.0 m on casters, same handwriting |
| `projector_screen_wall` | 2.60 x 1.73 x 0.09 | wall | level38 any | 102 | dynamic | Pull-down projection screen 2.4 x 1.4 m showing a dim slide, black housing. Origin at the housing centre |
| `projector_ceiling` | 0.38 x 0.41 x 0.32 | ceiling | level38 any | 980 | dynamic | White ceiling projector on a short pole |
| `display_wall_85` | 1.90 x 1.09 x 0.05 | wall | level38 any | 110 | dynamic | 85-inch wall display with the Lantern presentation |
| `archive_box` | 0.34 x 0.26 x 0.41 | floor | level38 any | 166 | dynamic | Labelled cardboard archive box with lid (movable) |
| `archive_box_open` | 1.19 x 0.29 x 0.57 | floor | level38 any | 898 | dynamic | Archive box, lid beside it, folders pulled out |
| `archive_shelf_roller` | 1.08 x 2.22 x 1.00 | floor | level38 any | 20872 | static | Mobile archive rack 1.0 x 0.8 x 2.2 m on floor rails, both sides loaded, three-spoke hand wheel on the end panel (at -x) |
| `binders_row_office` | 0.63 x 0.32 x 0.28 | table | level38 any residence | 1302 | dynamic | Seven lever-arch files in a row, one missing, one leaning (movable) |
| `filing_cabinet` | 0.46 x 1.32 x 0.95 | floor | level38 any ward17 residence | 1076 | static | Four-drawer steel filing cabinet, one drawer pulled out with hanging folders |
| `pantry_unit` | 3.00 x 2.40 x 0.62 | floor | level38 any | 11140 | static | Office pantry 3.0 m: white base units, dark stone counter with sink and tap, oak open shelf with cups, wall cupboards, splash light |
| `high_table` | 1.80 x 1.05 x 0.70 | floor | level38 any | 372 | static | Standing-height table 1.8 x 0.7 x 1.05 m, oak top, black frame |
| `coffee_machine` | 0.31 x 0.51 x 0.43 | table | level38 any residence | 1898 | dynamic | Bean-to-cup coffee machine with display, cup under the spout |
| `water_cooler` | 0.37 x 1.37 x 0.40 | floor | level38 any ward17 | 1884 | static | Freestanding water dispenser, 19 l bottle half empty, cup tube |
| `vending_machine_window` | 0.90 x 1.85 x 0.79 | floor | level38 any ward17 | 1024 | static | Snack and drink vending machine 0.9 x 0.8 x 1.85 m, lit, humming window |
| `server_rack` | 0.60 x 2.05 x 1.00 | floor | level38 any | 18700 | static | 42U server rack, closed perforated door, status lights glowing behind it, patch cables. HERO |
| `server_rack_b` | 0.60 x 2.05 x 1.00 | floor | level38 any | 18640 | static | Server rack, second arrangement of machines |
| `server_rack_open` | 0.60 x 2.05 x 1.00 | floor | level38 any | 25660 | static | Server rack with the door open and a tangle of cables pulled out onto the floor |
| `patch_cabinet` | 0.60 x 1.01 x 0.44 | wall | level38 any ward17 | 6214 | static | Wall network cabinet 0.6 x 0.6 m, glass door, patch panel and switch, lit LEDs |
| `floor_cables` | 1.75 x 0.01 x 0.34 | floor | level38 any | 2002 | dynamic | Loose bundle of cables across the floor, 1.6 m |
| `copier` | 0.68 x 1.05 x 0.83 | floor | level38 any ward17 | 1338 | static | Floor-standing copier, touch panel on, paper trays, sheet in the output, lid slightly raised |
| `shredder` | 0.44 x 0.78 x 0.45 | floor | level38 any | 1168 | dynamic | Office shredder, bin window full of strips, a half-eaten page stuck in the slot |
| `lum_panel_600` | 0.60 x 0.03 x 0.60 | ceiling | level38 any ward17 | 120 | dynamic | Recessed LED panel 0.6 x 0.6 m, lit |
| `lum_linear_150` | 1.50 x 0.57 x 0.06 | ceiling | level38 any ward17 | 330 | dynamic | Suspended linear luminaire 1.5 m, 0.5 m drop, lit |
| `lum_slot_120` | 1.20 x 0.06 x 0.07 | ceiling | level38 any ward17 | 68 | dynamic | Recessed linear slot 1.2 m, lit |
| `lum_downlight` | 0.11 x 0.01 x 0.11 | ceiling | level38 any ward17 | 448 | dynamic | Recessed downlight 11 cm, black trim, lit |
| `lum_track_3` | 1.50 x 0.18 x 0.11 | ceiling | level38 any ward17 | 1472 | dynamic | Track 1.5 m with three spotlights, lit |
| `air_diffuser` | 0.60 x 0.03 x 0.60 | ceiling | level38 any ward17 | 408 | dynamic | Four-way ceiling air diffuser 0.6 x 0.6 m |
| `air_slot_120` | 1.20 x 0.01 x 0.12 | ceiling | level38 any ward17 | 328 | dynamic | Linear slot diffuser 1.2 m, two slots |
| `ceiling_speaker` | 0.20 x 0.00 x 0.20 | ceiling | level38 any ward17 | 528 | dynamic | Ceiling loudspeaker, perforated white grille |
| `duct_straight_200` | 0.74 x 0.64 x 2.01 | ceiling | level38 any ward17 | 1508 | static | Rectangular galvanised duct 0.6 x 0.35 m, 2.0 m long (along Z), flanges and hangers. Origin = ceiling, 0.25 m above the duct |
| `duct_elbow` | 1.09 x 0.40 x 1.07 | ceiling | level38 any ward17 | 464 | static | Duct elbow 90 degrees matching the straight piece (opens to +Z and +X) |
| `duct_round_300` | 3.00 x 0.78 x 0.32 | ceiling | level38 any | 4808 | static | Spiral duct 0.3 m diameter, 3.0 m long (along X) on hangers, with a drop and a round diffuser |
| `cable_tray_300` | 3.00 x 0.43 x 0.36 | ceiling | level38 any | 5288 | static | Exposed cable tray 0.3 m wide, 3.0 m long (along X), loaded with cables, on hangers |
| `pipes_wall_valves` | 2.00 x 0.81 x 0.28 | wall | level38 any ward17 residence | 4116 | static | Wall pipework 2.0 m: insulated flow and return, copper line, two valves, gauge, flow arrows |
| `air_handling_unit` | 2.61 x 1.85 x 1.29 | floor | level38 any | 2702 | static | Air handling unit 2.6 x 1.1 x 1.5 m: panelled housing, access doors with handles, window, control box, duct collar, pipes |
| `fire_hose_cabinet` | 0.70 x 0.90 x 0.26 | wall | level38 any ward17 | 8026 | static | Red fire hose cabinet 0.7 x 0.9 m with glass door, hose reel and extinguisher visible |
| `roller_blind_half` | 1.50 x 1.60 x 0.07 | ceiling | level38 any residence | 480 | dynamic | Grey roller blind 1.5 m wide, pulled half down (1.3 m) |
| `roller_blind_low` | 1.50 x 2.37 x 0.07 | ceiling | level38 any residence | 480 | dynamic | Grey roller blind 1.5 m wide, nearly closed (2.3 m) |
| `roller_blind_up` | 1.50 x 0.72 x 0.07 | ceiling | level38 any residence | 480 | dynamic | Grey roller blind 1.5 m wide, rolled up |
| `wall_clock_office` | 0.30 x 0.30 x 0.04 | wall | level38 any ward17 | 1312 | dynamic | Plain wall clock at 17:35, black rim; hands are the nodes HourHand and MinuteHand |
| `lum_track_3_off` | 1.50 x 0.18 x 0.11 | ceiling | level38 any ward17 | 1472 | dynamic | Track 1.5 m with three spotlights, switched off |
| `lum_downlight_off` | 0.11 x 0.01 x 0.11 | ceiling | level38 any ward17 | 448 | dynamic | Recessed downlight 11 cm, black trim, switched off |
| `lum_slot_120_off` | 1.20 x 0.06 x 0.07 | ceiling | level38 any ward17 | 68 | dynamic | Recessed linear slot 1.2 m, switched off |
| `lum_panel_600_off` | 0.60 x 0.03 x 0.60 | ceiling | level38 any ward17 | 120 | dynamic | Recessed LED panel 0.6 x 0.6 m, switched off |
| `lum_linear_150_off` | 1.50 x 0.57 x 0.06 | ceiling | level38 any ward17 | 330 | dynamic | Suspended linear luminaire 1.5 m, 0.5 m drop, switched off |

### Ready arrangements (sets)

Contact sheets: [props_sets_1.png](catalog/props_sets_1.png), [props_sets_2.png](catalog/props_sets_2.png), [props_sets_3.png](catalog/props_sets_3.png)

| id | size x, y, z (m) | mount | tags | tris | gi | description |
|---|---|---|---|---|---|---|
| `set_archive_block` | 6 items | floor | level38 | 105258 | static | Five mobile archive racks, one aisle open, a box on the floor |
| `set_bath` | 6 items | floor | residence | 13072 | static | Tub with filler, towel dropped, side table with toiletries |
| `set_bedroom` | 10 items | floor | residence | 36212 | static | Unmade bed with both bedside tables, slippers, suitcase on the floor |
| `set_bedside` | 4 items | floor | residence | 4740 | static | Bedside table: lamp, book, water, glasses |
| `set_conference` | 20 items | floor | level38 | 37944 | static | Boardroom table, ten chairs in slight disorder, water, papers, laptop, conference phone |
| `set_desk_empty` | 9 items | floor | level38 | 45164 | static | Cleared bench for four, nobody hired yet: docking stations and chairs only |
| `set_desks_a` | 35 items | floor | level38 | 94194 | static | Four-person bench, working day interrupted: trading screens on, jacket on a chair, papers |
| `set_desks_b` | 36 items | floor | level38 | 95780 | static | Four-person bench, mostly tidy, two screens asleep, two locked |
| `set_desks_c` | 34 items | floor | level38 | 83856 | static | Four-person bench in disorder: chair overturned, terminal still running, papers on the floor |
| `set_desks_d` | 51 items | floor | level38 | 137208 | static | Six-person bench, mixed: three screens on, three asleep |
| `set_desks_e` | 18 items | floor | level38 | 47592 | static | Double workstation for an edge or a small office |
| `set_dining_clean` | 9 items | floor | residence | 28776 | static | Dining table with six chairs, vase and fruit, nobody has eaten here |
| `set_dining_interrupted` | 15 items | floor | residence | 38254 | static | Dining table laid for four, dinner broken off: half-eaten plates, wine, candles burning, one chair pushed far back, one glass on its side |
| `set_executive_office` | 11 items | floor | level38 | 24314 | static | Executive desk with laptop, lamp, phone, photographs, high-back chair, two visitors' chairs |
| `set_garden` | 11 items | floor | residence | 18438 | static | Interior garden 3 x 3 m: tree, ferns, grasses, boulders. Place on soil or gravel |
| `set_hall_coats` | 4 items | floor | residence | 15144 | static | Wet coats on the rail, umbrella stand, shoes and a bag below. Origin on the floor at the wall plane |
| `set_high_table` | 7 items | floor | level38 | 10748 | static | Standing table with three stools, cups and a laptop left open |
| `set_kitchen_counter` | 9 items | floor | residence | 22634 | static | Wall kitchen with kettle, plates, coffee machine and fruit |
| `set_kitchen_island` | 11 items | floor | residence | 20792 | static | Island in use: pan on the hob, half-chopped vegetables, open bottle, two stools |
| `set_living_sofa` | 9 items | floor | residence | 37756 | static | Corner sofa, stone table with books and a glass, lounge chair, rug, floor lamp |
| `set_media_wall` | 8 items | floor | residence | 22470 | static | Television, sideboard, hi-fi, record player, loudspeakers. Origin on the floor at the wall plane |
| `set_meeting_glass` | 12 items | floor | level38 | 24186 | static | Glass meeting table for six, mobile whiteboard, coffee cups |
| `set_pantry` | 7 items | floor | level38 | 21166 | static | Pantry with coffee machine, cups, water cooler and vending machine. Origin on the floor, 0.31 m in front of the wall |
| `set_reception` | 11 items | floor | level38 | 41526 | static | Marble reception with two workplaces, visitors' sofa group not included |
| `set_server_row` | 5 items | floor | level38 | 83702 | static | Row of four racks, one open with cables on the floor |
| `set_study` | 9 items | floor | residence | 16774 | static | Study desk with lamp, laptop, letters, record of a late evening |
| `set_waiting` | 7 items | floor | level38 | 28808 | static | Waiting group: two black sofas, round glass table, magazines, planter |

<!-- END props villa office -->

<!-- downloaded props: begin (written by source/textures/make_docs.py) -->
## Downloaded props (Poly Haven CC0; the office chair is CC BY 4.0)
All ids start with `ph_`. Size is width x height x depth. Lamps carry metadata `lamp_surface` (surface index whose emission can be switched).

![props_downloaded_1.png](catalog/props_downloaded_1.png)
![props_downloaded_2.png](catalog/props_downloaded_2.png)
![props_downloaded_3.png](catalog/props_downloaded_3.png)
![props_downloaded_4.png](catalog/props_downloaded_4.png)
![props_downloaded_5.png](catalog/props_downloaded_5.png)
![props_downloaded_6.png](catalog/props_downloaded_6.png)
![props_downloaded_7.png](catalog/props_downloaded_7.png)

| id | size (m) | mount | tags | tris | description |
|---|---|---|---|---|---|
| ph_armchair_leather | 0.82 x 1.02 x 0.99 | floor | residence, level38 | 8916 | low armchair, black leather on a dark wooden frame |
| ph_lounge_chair | 1.01 x 1.17 x 1.19 | floor | residence, level38 | 6148 | moulded shell lounge chair in brown leather, swivel foot |
| ph_ottoman_leather | 0.88 x 0.62 x 0.62 | floor | residence | 4240 | leather ottoman with drawers seams |
| ph_dining_chair | 0.43 x 0.97 x 0.58 | floor | residence, level38 | 6499 | upholstered dining chair, black leather |
| ph_coffee_table_round | 1.30 x 0.49 x 1.30 | floor | residence, level38 | 4044 | round lounge table, white top on bent steel |
| ph_coffee_table_lattice | 1.20 x 0.37 x 1.20 | floor | residence, level38 | 8997 | square lounge table with lattice base |
| ph_side_table | 0.55 x 0.55 x 0.45 | floor | residence | 2756 | small open side table, dark stained |
| ph_sideboard_slatted | 2.44 x 0.68 x 0.52 | floor | residence, level38 | 12000 | 2.4 m sideboard with slatted doors |
| ph_shelf_drawers | 1.14 x 1.88 x 0.49 | floor | residence, level38 | 9500 | 1.9 m steel frame cabinet with open shelves and four drawers |
| ph_shelf_steel_low | 0.94 x 1.83 x 0.43 | floor | residence, level38 | 4348 | steel frame shelf with five boards |
| ph_shelf_steel_wide | 2.35 x 2.31 x 0.72 | floor | residence, level38 | 8396 | 2.35 m display shelf, asymmetrical boards, three drawers |
| ph_chair_plastic | 0.57 x 1.01 x 0.68 | floor | ward17 | 5072 | stacking chair, plastic shell on steel legs |
| ph_stool_metal | 0.45 x 0.46 x 0.47 | floor | ward17, residence | 4500 | worn swivel stool |
| ph_desk_metal | 2.00 x 0.79 x 0.95 | floor | ward17, level38 | 6898 | 2 m steel pedestal desk |
| ph_pendant_opal | 0.43 x 0.95 x 0.43 | ceiling | residence, level38 | 5602 | opal glass pendant, 0.43 m |
| ph_bulkhead_lamp | 0.27 x 0.43 x 0.14 | wall | any | 4446 | caged bulkhead lamp for wet rooms and outside |
| ph_desk_lamp | 0.20 x 0.89 x 0.61 | table | residence, level38 | 6000 | articulated desk lamp, black |
| ph_tube_light_a | 0.91 x 0.04 x 0.04 | ceiling | ward17 | 1496 | bare fluorescent batten 0.91 m |
| ph_tube_light_b | 0.91 x 0.04 x 0.04 | ceiling | ward17 | 2920 | fluorescent batten with reflector |
| ph_tube_light_c | 0.91 x 0.04 x 0.04 | ceiling | ward17 | 2056 | fluorescent batten with side wings |
| ph_vase_white_round | 0.20 x 0.40 x 0.20 | table | residence, level38 | 2598 | white glazed vase, narrow neck, 0.4 m |
| ph_vase_white_square | 0.11 x 0.41 x 0.11 | table | residence, level38 | 2798 | tapered square vase, 0.41 m |
| ph_vase_white_handle | 0.18 x 0.34 x 0.18 | table | residence | 2400 | round vase with handle |
| ph_bust_marble | 0.27 x 0.51 x 0.30 | table | residence | 9000 | plaster bust, 0.5 m |
| ph_bronze_whale | 0.93 x 1.07 x 1.37 | floor | residence, level38 | 3816 | bronze sculpture on a base, 1.07 m |
| ph_bronze_ray | 0.71 x 0.59 x 0.54 | table | level38, residence | 1844 | bronze sculpture, 0.59 m |
| ph_art_frame_a | 0.59 x 0.84 x 0.02 | wall | any | 1400 | slim black frame 0.59 x 0.84, misty coast |
| ph_art_frame_b | 0.59 x 0.84 x 0.02 | wall | any | 1400 | slim black frame 0.59 x 0.84, concrete stair |
| ph_art_frame_c | 0.59 x 0.84 x 0.02 | wall | any | 1400 | slim black frame 0.59 x 0.84, ink field |
| ph_photo_frame | 0.10 x 0.25 x 0.20 | table | residence, level38 | 1000 | desk photo frame |
| ph_cushion_linen | 0.50 x 0.44 x 0.33 | table | residence | 1600 | sofa cushion, linen |
| ph_cushion_wool | 0.57 x 0.45 x 0.43 | table | residence | 1600 | sofa cushion, grey wool |
| ph_plant_broadleaf | 0.70 x 0.84 x 0.66 | floor | residence, level38 | 14999 | broad-leaf plant in a clay pot, 0.63 m |
| ph_plant_succulent | 0.17 x 0.27 x 0.18 | table | residence, level38 | 5000 | small aloe in a white pot |
| ph_fern_b | 0.99 x 0.43 x 0.89 | floor | residence | 2384 | fern, 0.43 m |
| ph_fern_c | 0.87 x 0.35 x 0.77 | floor | residence | 2248 | fern, 0.35 m |
| ph_fern_a | 0.55 x 0.29 x 0.61 | floor | residence | 784 | fern, 0.29 m |
| ph_fern_d | 0.57 x 0.21 x 0.59 | floor | residence | 816 | fern, 0.21 m |
| ph_calathea_a | 0.60 x 0.42 x 0.53 | floor | residence, level38 | 5000 | calathea, 0.42 m, for planters and beds |
| ph_calathea_b | 0.35 x 0.30 x 0.44 | floor | residence, level38 | 3446 | calathea, 0.3 m, for planters and beds |
| ph_calathea_c | 0.38 x 0.28 x 0.38 | floor | residence, level38 | 3542 | calathea, 0.28 m, for planters and beds |
| ph_pachira_small | 0.50 x 0.74 x 0.61 | floor | residence, level38 | 5091 | pachira bush, for planters |
| ph_pachira_medium | 0.98 x 1.15 x 0.92 | floor | residence, level38 | 13999 | pachira tree, for planters |
| ph_pachira_tall | 1.05 x 1.90 x 1.00 | floor | residence, level38 | 17999 | pachira tree, about 2 m |
| ph_teapot | 0.17 x 0.16 x 0.27 | table | residence | 3200 | white porcelain teapot |
| ph_cup_saucer | 0.15 x 0.08 x 0.15 | table | residence, level38 | 1800 | cup on saucer |
| ph_plate_stack | 0.19 x 0.06 x 0.19 | table | residence | 2600 | four stacked plates |
| ph_bottle_wine_a | 0.07 x 0.30 x 0.07 | table | residence | 1297 | wine bottle, bordeaux shape |
| ph_bottle_wine_b | 0.07 x 0.33 x 0.07 | table | residence | 1500 | wine bottle, tall |
| ph_bottle_wine_c | 0.08 x 0.31 x 0.08 | table | residence | 1410 | wine bottle, burgundy shape |
| ph_bottle_champagne | 0.08 x 0.32 x 0.08 | table | residence | 1700 | champagne bottle |
| ph_bowl_wood | 0.30 x 0.17 x 0.29 | table | residence | 2200 | carved wooden bowl, 0.3 m |
| ph_cutting_board | 0.45 x 0.04 x 0.25 | table | residence | 700 | end-grain cutting board |
| ph_apple | 0.10 x 0.09 x 0.10 | table | any | 700 | apple |
| ph_lime | 0.06 x 0.08 x 0.06 | table | residence | 700 | lime |
| ph_stove_old | 0.50 x 0.86 x 0.65 | floor | ward17 | 9000 | 0.5 m electric cooker, staff kitchen |
| ph_covered_car | 1.79 x 1.41 x 4.38 | floor | residence | 12592 | car under a dust cover, 4.4 m |
| ph_tool_chest | 0.69 x 0.65 x 0.41 | table | residence | 7998 | red tool chest with open lid |
| ph_tyre | 0.60 x 0.60 x 0.17 | floor | residence | 2880 | loose tyre |
| ph_ladder | 0.66 x 2.13 x 0.10 | floor | residence, ward17 | 3599 | aluminium ladder section 2.13 m, stands upright, lean it by hand |
| ph_hand_truck | 0.59 x 1.40 x 0.69 | floor | ward17, level38 | 6500 | sack truck |
| ph_trash_bag | 0.53 x 0.57 x 0.46 | floor | any | 2600 | full rubbish bag |
| ph_box_cardboard | 0.39 x 0.34 x 0.51 | floor | any | 1300 | taped cardboard box 0.39 x 0.52 |
| ph_container_plastic | 0.90 x 0.43 x 0.63 | floor | residence, ward17 | 3000 | lidded storage box 0.9 m |
| ph_cleaner_bottle | 0.09 x 0.29 x 0.06 | table | ward17, level38 | 1200 | cleaning agent, 0.29 m |
| ph_cleaner_canister | 0.22 x 0.30 x 0.11 | table | ward17, level38 | 1500 | 5 litre canister |
| ph_sign_wet_floor | 0.30 x 0.63 x 0.36 | floor | ward17, level38 | 228 | folding wet-floor sign |
| ph_aircon_outdoor | 0.80 x 0.93 x 0.37 | floor | ward17, residence | 5999 | outdoor condenser unit |
| ph_rack_worn | 0.92 x 1.90 x 0.60 | floor | ward17 | 6372 | 1.9 m storage rack, worn paint |
| ph_camera_housing | 0.17 x 0.29 x 0.55 | wall | any | 4999 | weatherproof camera housing with bracket |
| ph_camera_small | 0.14 x 0.21 x 0.39 | wall | any | 4499 | small camera housing with bracket |
| ph_fire_alarm | 0.10 x 0.14 x 0.03 | wall | ward17, level38 | 2705 | manual fire alarm |
| ph_fire_extinguisher | 0.28 x 0.66 x 0.37 | floor | any | 5500 | extinguisher in its stand |
| ph_breaker_box | 0.46 x 0.50 x 0.40 | wall | any | 7977 | open breaker panel, door ajar |
| ph_utility_cabinet | 0.52 x 1.12 x 0.43 | floor | ward17, residence | 4404 | 1.1 m power cabinet |
| ph_wall_clock | 0.32 x 0.32 x 0.04 | wall | ward17, level38 | 2400 | round wall clock, stopped at 4:17 |
| ph_wheelchair | 0.82 x 1.10 x 1.09 | floor | ward17 | 13999 | folding wheelchair |
| ph_bed_iron | 0.90 x 1.20 x 2.00 | floor | ward17 | 8995 | old iron ward bed without mattress |
| ph_crutches | 0.38 x 1.60 x 0.20 | floor | ward17 | 2600 | pair of wooden crutches, stand upright, lean by hand |
| ph_medical_case | 0.53 x 0.10 x 0.35 | table | ward17, any | 3718 | first-aid case, open |
| ph_medical_tape | 0.05 x 0.03 x 0.05 | table | ward17 | 600 | roll of tape |
| ph_microscope | 0.21 x 0.46 x 0.50 | table | ward17 | 7499 | laboratory microscope |
| ph_clipboard | 0.23 x 0.04 x 0.34 | table | ward17, level38 | 1298 | clipboard, blank sheet |
| ph_cart_steel | 1.27 x 0.97 x 0.75 | floor | ward17 | 9499 | drawer trolley, repainted hospital white |
| ph_binder_open | 0.37 x 0.02 x 0.20 | table | level38, ward17 | 1499 | open ring notebook |
| ph_binder_closed | 0.17 x 0.03 x 0.20 | table | level38, ward17 | 1299 | closed ring notebook |
| ph_notepad_yellow | 0.22 x 0.01 x 0.31 | table | level38, ward17 | 12 | legal pad |
| ph_sticky_notes | 0.07 x 0.02 x 0.07 | table | level38, ward17 | 12 | sticky note block |
| ph_paper_stack | 0.21 x 0.01 x 0.29 | table | level38, ward17 | 12 | stack of A4 sheets |
| ph_paper_sheet_a | 0.21 x 0.00 x 0.29 | table | level38, ward17 | 120 | loose A4 sheet, slightly curled |
| ph_paper_sheet_b | 0.21 x 0.00 x 0.29 | table | level38, ward17 | 120 | loose A4 sheet |
| ph_pen_cup | 0.08 x 0.19 x 0.08 | table | level38, ward17, residence | 2893 | steel cup with pens |
| ph_stapler | 0.21 x 0.06 x 0.05 | table | level38, ward17 | 2200 | desk stapler |
| ph_projector_screen | 1.09 x 1.80 x 0.92 | floor | level38 | 5500 | tripod projection screen |
| ph_coffee_cart | 2.17 x 1.72 x 1.07 | floor | level38 | 14000 | coffee trolley with machine, cups and supplies |
| ph_duct_single_01 | 0.66 x 0.51 x 0.60 | ceiling | level38, ward17 | 1199 | rectangular air duct, 0.6 m, 0.66 x 0.51 flange |
| ph_duct_double_01 | 0.66 x 0.51 x 1.20 | ceiling | level38, ward17 | 1200 | rectangular air duct, 1.2 m, 0.66 x 0.51 flange |
| ph_duct_triple_01 | 0.66 x 0.51 x 1.80 | ceiling | level38, ward17 | 1199 | rectangular air duct, 1.8 m, 0.66 x 0.51 flange |
| ph_duct_bend_01 | 0.66 x 0.63 x 0.63 | ceiling | level38, ward17 | 1200 | rectangular air duct, elbow down, 0.66 x 0.51 flange |
| ph_duct_bend_02 | 0.83 x 0.51 x 0.83 | ceiling | level38, ward17 | 1200 | rectangular air duct, elbow sideways, 0.66 x 0.51 flange |
| ph_office_chair | 0.90 x 1.10 x 0.86 | floor | level38, ward17 | 3722 | ergonomic task chair on castors, charcoal fabric |
<!-- downloaded props: end -->
