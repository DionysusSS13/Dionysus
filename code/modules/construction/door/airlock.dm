// XXX: DIFFERENT CONSUTRCTION STEPS FOR REINFORCED DOORS

/obj/machinery/airlock
	abstract_type = /obj/machinery/airlock
	name = "door"
	desc = "A door."
	icon = 'dionysus_icons/obj/door/airlock_iron.dmi'
	icon_state = "door"
	density = TRUE
	opacity = TRUE
	anchored = TRUE
	layer = CLOSED_DOOR_LAYER
	can_atmos_pass = CANPASS_DENSITY
	max_integrity = /datum/material/steel::door_integrity
	processing_flags = NONE
	blocks_door = TRUE
	wires = /datum/wires/airlock
	var/cover_state = AIRLOCK_COVER_NONE
	var/cover_open = FALSE
	var/static/alist/material_to_icon = alist(
		/datum/material/steel = 'dionysus_icons/obj/door/airlock_iron.dmi'
	)
	var/datum/material/airlock_material
	var/obj/item/electronics/airlock/electronics

/obj/machinery/airlock/Initialize(mapload, datum/material/airlock_material, obj/item/electronics/airlock/electronics)
	. = ..()
	wires = new /datum/wires/airlock(src)
	src.airlock_material = airlock_material || /datum/material/steel
	src.electronics = electronics || new /obj/item/electronics/airlock
	src.electronics.forceMove(src)
	update_material_stats()

/obj/machinery/airlock/Destroy()
	if(wires) QDEL_NULL(wires)
	if(electronics) QDEL_NULL(electronics)
	return ..()

/obj/machinery/airlock/attack_hand(mob/living/user, list/modifiers)
	if(cover_state == AIRLOCK_COVER_NONE)
		wires.interact(user)
		return ATTACK_CHAIN_SUCCESS
	return ..()

/obj/machinery/airlock/wirecutter_act(mob/living/user, obj/item/tool)
	if(cover_state == AIRLOCK_COVER_NONE && cover_open)
		wires.interact(user)
		return ATTACK_CHAIN_SUCCESS
	if(cover_state == AIRLOCK_COVER_CAGED)
		if(!tool.use_tool(src, user, 5 SECONDS, 2, 50))
			balloon_alert(user, "failed!")
			return ATTACK_CHAIN_SUCCESS
		cover_state = AIRLOCK_COVER_NONE
		user.put_in_hands(new /obj/item/stack/rods(src, 2))
		return ATTACK_CHAIN_SUCCESS
	return ..()

/obj/machinery/airlock/multitool_act(mob/living/user, obj/item/tool)
	if(cover_state == AIRLOCK_COVER_NONE && cover_open)
		wires.interact(user)
		return ATTACK_CHAIN_SUCCESS
	return ..()

/obj/machinery/airlock/attackby(obj/item/weapon, mob/user, params)
	if(!cover_open)
		return ..()
	if(istype(weapon, /obj/item/stack/rods))
		if(cover_state == AIRLOCK_COVER_NONE)
			var/obj/item/stack/rods/rods = weapon
			if(rods.get_amount() < 2)
				balloon_alert(user, "not enough!")
				return ATTACK_CHAIN_SUCCESS
			var/obj/item/weldingtool/welder = locate() in user.held_items
			welder ||= locate() in user.loc
			if(!welder)
				balloon_alert(user, "what welder?")
				return ATTACK_CHAIN_SUCCESS
			if(!welder.use_tool(src, user, 2 SECONDS, 2, 50))
				balloon_alert(user, "failed!")
				return ATTACK_CHAIN_SUCCESS
			if(!rods.use(2))
				balloon_alert(user, "failed!")
				return ATTACK_CHAIN_SUCCESS
			cover_state = AIRLOCK_COVER_CAGED
			update_appearance(UPDATE_OVERLAYS)
			return ATTACK_CHAIN_SUCCESS
	if(istype(weapon, /obj/item/stack/sheet/steel))
		var/obj/item/stack/sheet/steel/steel = weapon
		if(cover_state == AIRLOCK_COVER_CAGED)
			if(steel.get_amount() < 2)
				balloon_alert(user, "not enough!")
				return ATTACK_CHAIN_SUCCESS
			var/obj/item/crowbar/prybar = locate() in user.held_items
			prybar ||= locate() in user.loc
			if(!prybar)
				balloon_alert(user, "what prybar?")
				return ATTACK_CHAIN_SUCCESS
			if(!prybar.use_tool(src, user, 2 SECONDS, 2, 50))
				balloon_alert(user, "failed!")
				return ATTACK_CHAIN_SUCCESS
			if(!steel.use(2))
				balloon_alert(user, "failed!")
				return ATTACK_CHAIN_SUCCESS
			cover_state = AIRLOCK_COVER_SEALED
			update_appearance(UPDATE_OVERLAYS)
			return ATTACK_CHAIN_SUCCESS
	return ..()

/obj/machinery/airlock/welder_act(mob/living/user, obj/item/tool)
	if(cover_state == AIRLOCK_COVER_SEALED)
		if(!tool.use_tool(src, user, 2 SECONDS, 2, 50))
			balloon_alert(user, "failed!")
			return ATTACK_CHAIN_SUCCESS
		cover_state = AIRLOCK_COVER_WELDED
		return ATTACK_CHAIN_SUCCESS
	if(cover_state == AIRLOCK_COVER_WELDED)
		if(!tool.use_tool(src, user, 5 SECONDS, 2, 50))
			balloon_alert(user, "failed!")
			return ATTACK_CHAIN_SUCCESS
		cover_state = AIRLOCK_COVER_SEALED
		return ATTACK_CHAIN_SUCCESS
	if(cover_state == AIRLOCK_COVER_NONE && cover_open)
		if(!tool.use_tool(src, user, 5 SECONDS, 5, 50))
			balloon_alert(user, "failed!")
			return ATTACK_CHAIN_SUCCESS
		var/obj/structure/door_frame/dframe = new(src)
		dframe.electronics = electronics
		electronics.forceMove(dframe)
		electronics = null
		dframe.plating_material = airlock_material
		dframe.construction_stage = DOOR_CONSTRUCTION_STAGE_BOARD_SECURED
		dframe.update_appearance()
		qdel(src)
		return ATTACK_CHAIN_SUCCESS

/obj/machinery/airlock/crowbar_act(mob/living/user, obj/item/tool)
	if(cover_state == AIRLOCK_COVER_SEALED)
		if(!tool.use_tool(src, user, 5 SECONDS, 2, 50))
			balloon_alert(user, "failed!")
			return ATTACK_CHAIN_SUCCESS
		cover_state = AIRLOCK_COVER_CAGED
		user.put_in_hands(new /obj/item/stack/sheet/steel(src, 2))
		return ATTACK_CHAIN_SUCCESS

/obj/machinery/airlock/welder_act_secondary(mob/living/user, obj/item/tool)
	var/to_heal = get_integrity_lost()
	if(!to_heal)
		return ATTACK_CHAIN_SUCCESS
	var/speed = 2 SECONDS
	var/speed_min = 0.5 SECONDS
	while(to_heal)
		if(!tool.use_tool(src, user, speed, 2, 50))
			balloon_alert(user, "failed!")
			return ATTACK_CHAIN_SUCCESS
		repair_damage(max_integrity * 0.1)
		to_heal = get_integrity_lost()
		speed = max(speed_min, speed - (0.2 SECONDS))
	balloon_alert(user, "fixed!")
	return ATTACK_CHAIN_SUCCESS

/obj/machinery/airlock/screwdriver_act(mob/living/user, obj/item/tool)
	if(cover_state in list(AIRLOCK_COVER_WELDED, AIRLOCK_COVER_NONE))
		if(!tool.use_tool(src, user, 1 SECONDS, 0, 50))
			return ATTACK_CHAIN_SUCCESS
		cover_open = !cover_open
		return ATTACK_CHAIN_SUCCESS
	balloon_alert(user, "no!")
	return ATTACK_CHAIN_SUCCESS

/obj/machinery/airlock/proc/update_material_stats()
	modify_max_integrity(airlock_material::door_integrity)
	var/new_icon = material_to_icon[airlock_material]
	if(!new_icon) new_icon = material_to_icon[/datum/material/steel]
	icon = new_icon
