// ZEPHYR TODO: DIFFERENT CONSUTRCTION STEPS FOR REINFORCED DOORS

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
	wires = /datum/wires/airlock
	flags_2 = parent_type::flags_2 & BLOCKS_DOOR_2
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

/obj/machinery/airlock/proc/update_material_stats()
	modify_max_integrity(airlock_material::door_integrity)
	var/new_icon = material_to_icon[airlock_material]
	if(!new_icon) new_icon = material_to_icon[/datum/material/steel]
	icon = new_icon
