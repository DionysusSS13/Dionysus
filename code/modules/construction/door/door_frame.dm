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

/datum/preference/toggle/admin_spawn_in_override
	explanation = "Admin Character Override"
	description = "Allows you to manually specify a name + title instead of using your current character."
	category = PREFERENCE_CATEGORY_GAME_ADMIN
	savefile_identifier = PREFERENCE_SAVEFILE_PLAYER
	savefile_key = "admin_spawn_in_override"
	default_value = FALSE

/datum/preference/text/admin_spawn_in_debug_name
	explanation = "Admin Character Name"
	description = "The name you will spawn in as when using the \"Spawn In World (Debug Outfit)\" verb."
	category = PREFERENCE_CATEGORY_GAME_ADMIN
	savefile_identifier = PREFERENCE_SAVEFILE_PLAYER
	savefile_key = "admin_spawn_in_debug_name"

/datum/preference/text/admin_spawn_in_debug_name/is_accessible(datum/preferences/preferences)
	. = ..()
	if(!.)
		return .
	return preferences.read_preference(/datum/preference/toggle/admin_spawn_in_override)

/datum/preference/text/admin_spawn_in_debug_title
	explanation = "Admin Character Title"
	description = "The title (and job) assigned to you on spawn in. If set, overrides the outfit job title."
	category = PREFERENCE_CATEGORY_GAME_ADMIN
	savefile_identifier = PREFERENCE_SAVEFILE_PLAYER
	savefile_key = "admin_spawn_in_debug_title"

/datum/preference/text/admin_spawn_in_debug_title/is_accessible(datum/preferences/preferences)
	. = ..()
	if(!.)
		return .
	return preferences.read_preference(/datum/preference/toggle/admin_spawn_in_override)

/datum/preference/choiced/brief_outfit/admin_spawn_in_debug_outfit
	explanation = "Admin Character Outfit"
	description = "The outfit to equip on admin spawn in."
	category = PREFERENCE_CATEGORY_GAME_ADMIN
	savefile_identifier = PREFERENCE_SAVEFILE_PLAYER
	savefile_key = "admin_spawn_in_debug_outfit"

/datum/preference/choiced/brief_outfit/admin_spawn_in_debug_outfit/create_default_value()
	return /datum/outfit/debug

/datum/preference/choiced/brief_outfit/admin_spawn_in_debug_outfit/is_accessible(datum/preferences/preferences)
	. = ..()
	if(!.)
		return .
	return preferences.read_preference(/datum/preference/toggle/admin_spawn_in_override)

/datum/outfit/proc/admin_spawn_in_debug_outfit_data()
	return list("name" = name, "description" = type)

/client/var/mob/admin_observer_mob //! This is tracked to not accidentally delete a mob that isnt your admin mob

/client/proc/admin_observer_debug_outfit_cease()
	set name = "Vanish From World (Debug Outfit)"
	set desc = "Remove yourself from the world. Not configurable (yet)."
	set category = "Admin.Game"
	if(!admin_observer_mob)
		return
	if(admin_observer_mob != mob)
		to_chat(src, span_warning("You are not in your admin mob!"))
		return
	admin_ghost()
	QDEL_NULL(admin_observer_mob)

/datum/job_title/admin_spawn_in
/datum/job/admin_spawn_in/var/datum/job_title/admin_spawn_in/title
/datum/job/admin_spawn_in/New(title_name)
	..()
	title = new
	title.name = title_name
/datum/job/admin_spawn_in/get_title(client/player, random)
	return title

/client/proc/admin_observer_debug_outfit()
	set name = "Spawn In World (Debug Outfit)"
	set desc = "If you can't guess you dont deserve to use this command."
	set category = "Admin.Game"
	if(!isobserver(mob))
		tgui_alert(mob, "You must be an observer to use this command! (it overrides your active mob)", "Safety Halt", list("OK"))
		return
	admin_observer_mob = mob.change_mob_type(/mob/living/carbon/human)

	var/datum/outfit/outfit
	var/datum/job/job
	var/name

	if(prefs.read_preference(/datum/preference/toggle/admin_spawn_in_override))
		outfit = new (prefs.read_preference(/datum/preference/choiced/brief_outfit/admin_spawn_in_debug_outfit))
		name = prefs.read_preference(/datum/preference/text/admin_spawn_in_debug_name)
		var/title_name = prefs.read_preference(/datum/preference/text/admin_spawn_in_debug_name)
		if(title_name)
			job = new /datum/job/admin_spawn_in(title_name)

	// if we are overriding with an empty job title, pull a default value from their prefs
	job ||= prefs.get_highest_priority_job() || /datum/job/captain
	if(!outfit)
		var/datum/job_title/j_title = prefs.get_chosen_job_title(pref_job.id)
		outfit = j_title.outfits[SPECIES_HUMAN]
	// same for override with an empty name
	name ||= prefs.read_preference(/datum/preference/name/real_name)

	ASSERT(outfit)
	outfit.equip(admin_observer_mob, visualsOnly = FALSE)
	admin_observer_mob.movement_type = PHASING
	admin_observer_mob.resistance_flags = INDESTRUCTIBLE
	var/datum/job/admin_spawn_in/asij = new
	asij.custom_title = title
	admin_observer_mob.mind.set_assigned_role(asij)
	admin_observer_mob.set_real_name(name)
