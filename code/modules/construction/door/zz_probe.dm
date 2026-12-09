/datum/unit_test/zz_airlock_probe
	name = "ZZ AIRLOCK PROBE"

/datum/unit_test/zz_airlock_probe/Run()
	var/turf/target = run_loc_floor_bottom_left
	var/obj/machinery/airlock/probe = allocate(/obj/machinery/airlock, target)
	log_world("PROBE type=[probe.type]")
	log_world("PROBE loc=[probe.loc] icon=[probe.icon] icon_state=[probe.icon_state]")
	log_world("PROBE layer=[probe.layer] plane=[probe.plane] alpha=[probe.alpha] invis=[probe.invisibility] flags=[probe.appearance_flags] dir=[probe.dir]")
	log_world("PROBE overlays=[length(probe.overlays)] appearance=[probe.appearance]")
	log_world("PROBE states=[json_encode(icon_states(probe.icon))]")
	log_world("PROBE material=[probe.airlock_material] electronics=[probe.electronics] wires=[probe.wires]")
	var/icon/probe_icon = icon(probe.icon, probe.icon_state, probe.dir)
	log_world("PROBE icon()=[isnull(probe_icon) ? "NULL" : "ok"]")
	var/obj/structure/door_frame/control = allocate(/obj/structure/door_frame, target)
	log_world("CTRL icon=[control.icon] icon_state=[control.icon_state] layer=[control.layer] plane=[control.plane] alpha=[control.alpha] invis=[control.invisibility] flags=[control.appearance_flags]")
	log_world("CTRL states=[json_encode(icon_states(control.icon))]")
	TEST_FAIL("probe logging only")
