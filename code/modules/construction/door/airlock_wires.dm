/datum/wires/airlock
	holder_type = /obj/machinery/airlock
	wires = list(
		WIRE_POWER, WIRE_BACKUP1
	)

/datum/wires/airlock/interactable(mob/user)
	. = ..()
	if(!.)
		return .
	var/obj/machinery/airlock/airlock = holder
	if(!user.Adjacent(airlock))
		return FALSE
	return airlock.cover_open && airlock.cover_state == AIRLOCK_COVER_NONE
