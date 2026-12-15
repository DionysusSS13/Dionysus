////////////////////////////////
/proc/message_admins(msg)
	msg = "<span class=\"admin\"><span class=\"prefix\">ADMIN LOG:</span> <span class=\"message\">[msg]</span></span>"
	to_chat(GLOB.admins,
		type = MESSAGE_TYPE_ADMINLOG,
		html = msg,
		confidential = TRUE)

/proc/relay_msg_admins(msg)
	msg = "<span class=\"admin\"><span class=\"prefix\">RELAY:</span> <span class=\"message\">[msg]</span></span>"
	to_chat(GLOB.admins,
		type = MESSAGE_TYPE_ADMINLOG,
		html = msg,
		confidential = TRUE)

////////////////////////////////////////////////////////////////////////////////////////////////ADMIN HELPER PROCS

/datum/admins/proc/spawn_atom(object as text)
	set category = "Debug"
	set desc = "(atom path) Spawn an atom"
	set name = "Spawn"

	if(!check_rights(R_SPAWN) || !object)
		return

	var/list/preparsed = splittext(object,":")
	var/path = preparsed[1]
	var/amount = 1
	if(preparsed.len > 1)
		amount = clamp(text2num(preparsed[2]),1,ADMIN_SPAWN_CAP)

	var/chosen = pick_closest_path(path)
	if(!chosen)
		return
	var/turf/T = get_turf(usr)

	if(ispath(chosen, /turf))
		T.ChangeTurf(chosen)
	else
		for(var/i in 1 to amount)
			var/atom/A = new chosen(T)
			A.flags_1 |= ADMIN_SPAWNED_1

	log_admin("[key_name(usr)] spawned [amount] x [chosen] at [AREACOORD(usr)]")
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Spawn Atom") //If you are copy-pasting this, ensure the 2nd parameter is unique to the new proc!

/datum/admins/proc/podspawn_atom(object as text)
	set category = "Debug"
	set desc = "(atom path) Spawn an atom via supply drop"
	set name = "Podspawn"

	if(!check_rights(R_SPAWN))
		return

	var/chosen = pick_closest_path(object)
	if(!chosen)
		return
	var/turf/target_turf = get_turf(usr)

	if(ispath(chosen, /turf))
		target_turf.ChangeTurf(chosen)
	else
		var/obj/structure/closet/supplypod/pod = podspawn(list(
			"target" = target_turf,
			"path" = /obj/structure/closet/supplypod/centcompod,
		))
		//we need to set the admin spawn flag for the spawned items so we do it outside of the podspawn proc
		var/atom/A = new chosen(pod)
		A.flags_1 |= ADMIN_SPAWNED_1

	log_admin("[key_name(usr)] pod-spawned [chosen] at [AREACOORD(usr)]")
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Podspawn Atom") //If you are copy-pasting this, ensure the 2nd parameter is unique to the new proc!

/datum/admins/proc/spawn_cargo(object as text)
	set category = "Debug"
	set desc = "(atom path) Spawn a cargo crate"
	set name = "Spawn Cargo"

	if(!check_rights(R_SPAWN))
		return

	var/chosen = pick_closest_path(object, make_types_fancy(subtypesof(/datum/supply_pack)))
	if(!chosen)
		return
	var/datum/supply_pack/S = new chosen
	S.admin_spawned = TRUE
	S.generate(get_turf(usr))

	log_admin("[key_name(usr)] spawned cargo pack [chosen] at [AREACOORD(usr)]")
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Spawn Cargo") //If you are copy-pasting this, ensure the 2nd parameter is unique to the new proc!

/datum/admins/proc/toggletintedweldhelmets()
	set category = "Debug"
	set desc="Reduces view range when wearing welding helmets"
	set name="Toggle tinted welding helmes"
	GLOB.tinted_weldhelh = !( GLOB.tinted_weldhelh )
	if (GLOB.tinted_weldhelh)
		to_chat(world, "<B>The tinted_weldhelh has been enabled!</B>", confidential = TRUE)
	else
		to_chat(world, "<B>The tinted_weldhelh has been disabled!</B>", confidential = TRUE)
	log_admin("[key_name(usr)] toggled tinted_weldhelh.")
	message_admins("[key_name_admin(usr)] toggled tinted_weldhelh.")
	SSblackbox.record_feedback("nested tally", "admin_toggle", 1, list("Toggle Tinted Welding Helmets", "[GLOB.tinted_weldhelh ? "Enabled" : "Disabled"]")) //If you are copy-pasting this, ensure the 2nd parameter is unique to the new proc!

/datum/admins/proc/output_ai_laws()
	var/ai_number = 0
	for(var/i in GLOB.silicon_mobs)
		var/mob/living/silicon/S = i
		ai_number++

		var/message = ""

		if(isAI(S))
			message += "<b>AI [key_name(S, usr)]'s laws:</b>"
		else if(iscyborg(S))
			var/mob/living/silicon/robot/R = S
			message += "<b>CYBORG [key_name(S, usr)] [R.connected_ai?"(Slaved to: [key_name(R.connected_ai)])":"(Independent)"]: laws:</b>"
		else if (ispAI(S))
			message += "<b>pAI [key_name(S, usr)]'s laws:</b>"
		else
			message += "<b>SOMETHING SILICON [key_name(S, usr)]'s laws:</b>"

		message += "<br>"

		if (S.laws == null)
			message += "[key_name(S, usr)]'s laws are null?? Contact a coder."
		else
			message += jointext(S.laws.get_law_list(include_zeroth = TRUE), "<br>")

		to_chat(usr, message, confidential = TRUE)

	if(!ai_number)
		to_chat(usr, "<b>No AIs located</b>" , confidential = TRUE)

/datum/admins/proc/create_or_modify_area()
	set category = "Debug"
	set name = "Create or modify area"
	create_area(usr)

//Kicks all the clients currently in the lobby. The second parameter (kick_only_afk) determins if an is_afk() check is ran, or if all clients are kicked
//defaults to kicking everyone (afk + non afk clients in the lobby)
//returns a list of ckeys of the kicked clients
/proc/kick_clients_in_lobby(message, kick_only_afk = 0)
	var/list/kicked_client_names = list()
	for(var/client/C in GLOB.clients)
		if(isnewplayer(C.mob))
			if(kick_only_afk && !C.is_afk()) //Ignore clients who are not afk
				continue
			if(message)
				to_chat(C, message, confidential = TRUE)
			kicked_client_names.Add("[C.key]")
			qdel(C)
	return kicked_client_names

//returns TRUE to let the dragdrop code know we are trapping this event
//returns FALSE if we don't plan to trap the event
/datum/admins/proc/cmd_ghost_drag(mob/dead/observer/frommob, mob/tomob)

	//this is the exact two check rights checks required to edit a ckey with vv.
	if (!check_rights(R_VAREDIT,0) || !check_rights(R_SPAWN|R_DEBUG,0))
		return FALSE

	if (!frommob.ckey)
		return FALSE

	var/question = ""
	if (tomob.ckey)
		question = "This mob already has a user ([tomob.key]) in control of it! "
	question += "Are you sure you want to place [frommob.name]([frommob.key]) in control of [tomob.name]?"

	var/ask = tgui_alert(usr, question, "Place ghost in control of mob?", list("Yes", "No"))
	if (ask != "Yes")
		return TRUE

	if (!frommob || !tomob) //make sure the mobs don't go away while we waited for a response
		return TRUE

	// Disassociates observer mind from the body mind
	if(tomob.client)
		tomob.ghostize(FALSE)
	else
		for(var/mob/dead/observer/ghost in GLOB.dead_mob_list)
			if(tomob.mind == ghost.mind)
				ghost.mind = null

	message_admins(span_adminnotice("[key_name_admin(usr)] has put [frommob.key] in control of [tomob.name]."))
	log_admin("[key_name(usr)] stuffed [frommob.key] into [tomob.name].")
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Ghost Drag Control")

	tomob.PossessByPlayer(frommob.key)
	tomob.client?.init_verbs()
	qdel(frommob)

	return TRUE

/client/proc/adminGreet(logout)
	if(SSticker.HasRoundStarted())
		var/string
		if(logout && CONFIG_GET(flag/announce_admin_logout))
			string = pick(
				"Admin logout: [key_name(src)]")
		else if(!logout && CONFIG_GET(flag/announce_admin_login) && (prefs.toggles & ANNOUNCE_LOGIN))
			string = pick(
				"Admin login: [key_name(src)]")
		if(string)
			message_admins("[string]")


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
