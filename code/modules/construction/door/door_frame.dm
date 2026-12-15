/obj/structure/door_frame
	name = "door frame"
	desc = "A frame, waiting to become a door."
	icon = 'icons/construction/doors/door_frame.dmi'
	icon_state = "base"
	density = FALSE
	anchored = FALSE
	can_atmos_pass = CANPASS_ALWAYS
	max_integrity = /datum/material/steel::wall_integrity * 0.5
	var/construction_stage = DOOR_CONSTRUCTION_STAGE_FRAME
	var/obj/item/electronics/airlock/electronics
	var/datum/material/plating_material

/obj/item/electronics/airlock
	name = "airlock electronics"

/obj/structure/door_frame/update_overlays()
	. = ..()
	var/static/list/stage_to_key = list(
		DOOR_CONSTRUCTION_STAGE_PLATED = "plated",
		DOOR_CONSTRUCTION_STAGE_SECURED = "anchored",
		DOOR_CONSTRUCTION_STAGE_WIRED = "wired",
		DOOR_CONSTRUCTION_STAGE_BOARD_PLACED = "board",
		DOOR_CONSTRUCTION_STAGE_BOARD_SECURED = "board-secure",
	)
	for(var/key in 1 to construction_stage)
		. += stage_to_key[key]

/obj/structure/door_frame/proc/attempt_plating(mob/user, obj/item/stack/sheet/material_stack)
	if(construction_stage != DOOR_CONSTRUCTION_STAGE_FRAME)
		balloon_alert(user, "frame already assembled!")
		return

	if(material_stack.material_type::door_integrity <= 0)
		balloon_alert(user, "cannot use that to make a door!")
		return

	if(material_stack.get_amount() < 2)
		balloon_alert(user, "not enough!")
		return

	var/obj/item/weldingtool/welder = locate() in user.held_items
	welder ||= locate() in user.loc
	if(!welder)
		balloon_alert(user, "no welder!")
		return

	if(!welder.use_tool(src, user, 2 SECONDS, 5, volume = 50))
		balloon_alert(user, "failed!")
		return

	if(!material_stack.use(2))
		balloon_alert(user, "failed!")
		return

	plating_material = material_stack.material_type
	construction_stage = DOOR_CONSTRUCTION_STAGE_PLATED
	update_appearance(UPDATE_OVERLAYS|UPDATE_ICON_STATE)

/obj/structure/door_frame/proc/attempt_coiling_no_not_snake(mob/user, obj/item/stack/cable_coil/da_coils)
	if(construction_stage != DOOR_CONSTRUCTION_STAGE_SECURED)
		balloon_alert(user, "no")
		return

	if(da_coils.get_amount() < 5)
		balloon_alert(user, "not enough!")
		return

	var/obj/item/screwdriver/screwdriver = locate() in user.held_items
	screwdriver ||= locate() in user.loc
	if(!screwdriver)
		balloon_alert(user, "you and what screwdriver?")
		return

	if(!screwdriver.use_tool(src, user, 2 SECONDS, 0, volume = 50))
		balloon_alert(user, "failed!")
		return

	if(!da_coils.use(5))
		balloon_alert(user, "failed!")
		return

	construction_stage = DOOR_CONSTRUCTION_STAGE_WIRED
	update_appearance(UPDATE_OVERLAYS)

/obj/structure/door_frame/proc/attempt_board_placement(mob/user, obj/item/electronics/airlock/elecs)
	if(construction_stage != DOOR_CONSTRUCTION_STAGE_WIRED)
		balloon_alert(user, "no.")
		return

	if(!do_after(user, src, 2 SECONDS))
		balloon_alert(user, "failed!")
		return

	elecs.forceMove(src)
	electronics = elecs
	construction_stage = DOOR_CONSTRUCTION_STAGE_BOARD_PLACED
	update_appearance(UPDATE_OVERLAYS)

/obj/structure/door_frame/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/stack/sheet))
		attempt_plating(user, attacking_item)
		return ATTACK_CHAIN_SUCCESS

	if(istype(attacking_item, /obj/item/stack/cable_coil))
		attempt_coiling_no_not_snake(user, attacking_item)
		return ATTACK_CHAIN_SUCCESS

	if(istype(attacking_item, /obj/item/electronics/airlock))
		attempt_board_placement(user, attacking_item)
		return ATTACK_CHAIN_SUCCESS

	return ..()

/obj/structure/door_frame/welder_act(mob/living/user, obj/item/tool)
	if(construction_stage == DOOR_CONSTRUCTION_STAGE_BOARD_SECURED)
		attempt_finalize_door(user, tool)
		return ATTACK_CHAIN_SUCCESS

	if(construction_stage != DOOR_CONSTRUCTION_STAGE_PLATED)
		balloon_alert(user, "nothing to weld!")
		return ATTACK_CHAIN_SUCCESS

	if(!tool.use_tool(src, user, 2 SECONDS, 5, volume = 50))
		balloon_alert(user, "failed!")
		return ATTACK_CHAIN_SUCCESS

	construction_stage = DOOR_CONSTRUCTION_STAGE_FRAME
	// im not putting in the effort for smart merging, fuck you -ZTFA
	var/sheet_type = plating_material::sheet_type
	var/obj/item/stack/sheet/sheety_boy = new sheet_type(src, 2)
	user.put_in_hands(sheety_boy)
	plating_material = null
	update_appearance(UPDATE_OVERLAYS)
	return ATTACK_CHAIN_SUCCESS

/obj/structure/door_frame/wrench_act(mob/living/user, obj/item/tool)
	if(!(construction_stage in list(DOOR_CONSTRUCTION_STAGE_PLATED, DOOR_CONSTRUCTION_STAGE_SECURED)))
		balloon_alert(user, "nothing to secure!")
		return ATTACK_CHAIN_SUCCESS

	if(!tool.use_tool(src, user, 2 SECONDS, 5, volume = 50))
		balloon_alert(user, "failed!")
		return ATTACK_CHAIN_SUCCESS

	anchored = !anchored
	construction_stage = anchored ? DOOR_CONSTRUCTION_STAGE_SECURED : DOOR_CONSTRUCTION_STAGE_PLATED
	balloon_alert(user, "[anchored ? "" : "un"]secured.")
	update_appearance(UPDATE_OVERLAYS)
	return ATTACK_CHAIN_SUCCESS

/obj/structure/door_frame/crowbar_act(mob/living/user, obj/item/tool)
	if(construction_stage != DOOR_CONSTRUCTION_STAGE_BOARD_PLACED)
		balloon_alert(user, "nothing to pry!")
		return ATTACK_CHAIN_SUCCESS

	if(!tool.use_tool(src, user, 2 SECONDS, 5, volume = 50))
		balloon_alert(user, "failed!")
		return ATTACK_CHAIN_SUCCESS

	construction_stage = DOOR_CONSTRUCTION_STAGE_WIRED
	user.put_in_hands(electronics)
	electronics = null
	balloon_alert(user, "removed.")
	update_appearance(UPDATE_OVERLAYS)
	return ATTACK_CHAIN_SUCCESS

/obj/structure/door_frame/screwdriver_act(mob/living/user, obj/item/tool)
	if(!(construction_stage in list(DOOR_CONSTRUCTION_STAGE_BOARD_SECURED, DOOR_CONSTRUCTION_STAGE_BOARD_PLACED)))
		balloon_alert(user, "nothing to secure!")
		return ATTACK_CHAIN_SUCCESS

	if(!tool.use_tool(src, user, 2 SECONDS, volume = 50))
		balloon_alert(user, "failed!")
		return ATTACK_CHAIN_SUCCESS

	switch(construction_stage)
		if(DOOR_CONSTRUCTION_STAGE_BOARD_PLACED)
			construction_stage = DOOR_CONSTRUCTION_STAGE_BOARD_SECURED
			balloon_alert(user, "secured.")

		if(DOOR_CONSTRUCTION_STAGE_BOARD_SECURED)
			construction_stage = DOOR_CONSTRUCTION_STAGE_BOARD_PLACED
			balloon_alert(user, "unsecured.")

	update_appearance(UPDATE_OVERLAYS)
	return ATTACK_CHAIN_SUCCESS

/obj/structure/door_frame/wirecutter_act(mob/living/user, obj/item/tool)
	if(construction_stage != DOOR_CONSTRUCTION_STAGE_WIRED)
		balloon_alert(user, "nothing to cut!")
		return ATTACK_CHAIN_SUCCESS

	if(!tool.use_tool(src, user, 2 SECONDS))
		balloon_alert(user, "failed!")
		return

	var/obj/item/stack/cable_coil/cable_coil = new(src, 5)
	var/obj/item/stack/cable_coil/holding = locate() in user.held_items
	holding ||= locate() in user.loc
	if(holding)
		cable_coil.merge(holding)
	if(!QDELETED(cable_coil))
		user.put_in_hands(cable_coil)

	construction_stage = DOOR_CONSTRUCTION_STAGE_SECURED
	update_appearance(UPDATE_OVERLAYS)
	return ATTACK_CHAIN_SUCCESS

/atom/movable/var/blocks_door = FALSE

/obj/structure/door_frame/proc/finalize_door_checks(mob/user, silent = FALSE)
	if(!isturf(loc) || loc.density)
		balloon_alert(user, "no room!")
		return FALSE

	for(var/atom/movable/am in loc)
		if(am.density)
			balloon_alert(user, "no room!")
			return FALSE
		if(am.blocks_door)
			balloon_alert(user, "can't build here!")
			return FALSE

	return TRUE

/obj/structure/door_frame/proc/attempt_finalize_door(mob/user, obj/item/weldingtool/welder)
	if(!welder.use_tool(src, user, 2 SECONDS, extra_checks = CALLBACK(src, PROC_REF(finalize_door_checks), user)))
		balloon_alert(user, "failed!")
		return

	var/obj/machinery/airlock/airlock = new /obj/machinery/airlock(loc, plating_material, electronics)
	airlock.cover_open = TRUE
	qdel(src)

/obj/structure/door_frame/examine(mob/user)
	. = ..()
	switch(construction_stage)
		if(DOOR_CONSTRUCTION_STAGE_FRAME)
			. += "It needs [/datum/material/steel::name] plating <i>welded</i> into place."
			. += "It can be <i>welded</i> apart."
		if(DOOR_CONSTRUCTION_STAGE_PLATED)
			. += "It needs to be <i>bolted</i> into place."
			. += "It's plating can be <i>welded</i> off."
		if(DOOR_CONSTRUCTION_STAGE_SECURED)
			. += "It needs wiring."
			. += "It can be <i>unbolted</i> from \the [loc?.name || "contact your local admin at 1-800-HELP-PLS"]."
		if(DOOR_CONSTRUCTION_STAGE_WIRED)
			. += "It is missing \a [/obj/item/electronics/airlock::name]."
			. += "\The [/obj/item/electronics/airlock::name] can be <i>pried</i> out."
		if(DOOR_CONSTRUCTION_STAGE_BOARD_PLACED)
			. += "\The [/obj/item/electronics/airlock::name] need to be <i>screwed</i> into place."
			. += "The wiring can be <i>cut</i> out."
		if(DOOR_CONSTRUCTION_STAGE_BOARD_SECURED)
			. += "It is ready to <i>welded</i> together."
			. += "\The [/obj/item/electronics/airlock::name] can be <i>unscrewed</i>."
