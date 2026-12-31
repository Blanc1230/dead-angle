class_name AmbienceData
## What every map sounds like when nothing happens. Silence is part of the design: spots are rare and never musical.
## open / closed / deep: the outside heard in the open, through closed glazing, and in rooms without windows.
## tones: room id or reverb preset -> room tone bed; RoomVolume.ambience goes before both. spots: [id, pause min s, pause max s, place, volume dB]
## place: room (from the direction of another room), ceiling (above the listener), glass (at a window), sky (direction only)
const MAPS := {
	&"residence": {open = &"rain_open", closed = &"rain_closed", deep = &"rain_deep", opening = &"loop_rain_opening", tone = &"tone_home",
		tones = {&"garage": &"tone_plant", &"room_soft": &"tone_soft", &"tile": &"tone_soft", &"outdoor": &"", &"stairwell": &"tone_plant"},
		spots = [[&"thunder_far", 45.0, 120.0, &"sky", 0.0], [&"timber", 25.0, 80.0, &"room", 0.0], [&"glass_resonance", 50.0, 140.0, &"glass", 0.0], [&"gust", 30.0, 90.0, &"glass", -3.0], [&"vent_tick", 35.0, 110.0, &"ceiling", 0.0], [&"fridge_click", 90.0, 240.0, &"room", 0.0]]},
	&"ward17": {open = &"overcast_open", closed = &"overcast_closed", deep = &"tone_empty", opening = &"loop_city_opening", tone = &"tone_ward",
		tones = {&"corridor": &"tone_corridor", &"garage": &"tone_plant", &"tile": &"tone_empty", &"outdoor": &"", &"stairwell": &"tone_empty"},
		spots = [[&"pipe_knock", 35.0, 110.0, &"room", 0.0], [&"far_door", 70.0, 200.0, &"room", 0.0], [&"lift_motor", 110.0, 260.0, &"room", 0.0], [&"plastic", 25.0, 80.0, &"room", 0.0], [&"drip", 15.0, 60.0, &"room", 0.0], [&"vent_tick", 40.0, 120.0, &"ceiling", 0.0]]},
	&"level38": {open = &"city_open", closed = &"city_closed", deep = &"city_deep", opening = &"loop_city_opening", tone = &"tone_office",
		tones = {&"room_small": &"tone_soft", &"stairwell": &"tone_empty", &"garage": &"tone_plant", &"outdoor": &"", &"server": &"tone_server",
			&"archive": &"tone_soft", &"lobby_n": &"tone_soft", &"mw": &"tone_soft", &"me": &"tone_soft", &"mw_u": &"tone_soft", &"me_u": &"tone_soft"},      # the core without windows is quiet, so the city is there when one comes back to the glass
		spots = [[&"steel_creak", 30.0, 95.0, &"ceiling", 0.0], [&"gust", 25.0, 80.0, &"glass", 0.0], [&"glass_tick", 40.0, 120.0, &"glass", 0.0], [&"lift_motor", 100.0, 240.0, &"room", 0.0], [&"printer_wake", 120.0, 300.0, &"room", 0.0], [&"vent_tick", 45.0, 130.0, &"ceiling", 0.0]]},
	&"training": {open = &"overcast_open", closed = &"overcast_closed", deep = &"tone_empty", opening = &"loop_city_opening", tone = &"tone_plant", tones = {}, spots = [[&"vent_tick", 50.0, 140.0, &"ceiling", 0.0]]},
	&"menu": {open = &"rain_open", closed = &"rain_closed", deep = &"rain_deep", opening = &"loop_rain_opening", tone = &"tone_soft", tones = {}, spots = [[&"thunder_far", 60.0, 160.0, &"sky", -4.0]]},
}
