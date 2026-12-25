strike_current = undefined;
strike_queue = undefined;
instance_deactivate_object(obj_star_select);
instance_deactivate_object(obj_drop_select);
instance_deactivate_object(obj_bomb_select);
recalculate_fleet_presence();

keywords = "";
last_open = 1;

battles = 0;
fadeout = 0;
popups = 0;
popups_end = 0;

combating = 0;
cooldown = 10;
current_battle = 0;
current_popup = 0;

first_x = obj_controller.x; // Return to this position once all the battles are done
first_y = obj_controller.y;

obj_controller.menu = eMENU.TURN_END; // show nothing, click nothing

var _fleet_size = 11;
enemy_fleet = array_create(_fleet_size, 0);
allied_fleet = array_create(_fleet_size, 0);
ecap = array_create(_fleet_size, 0);
efri = array_create(_fleet_size, 0);
eesc = array_create(_fleet_size, 0);
acap = array_create(_fleet_size, 0);
afri = array_create(_fleet_size, 0);
aesc = array_create(_fleet_size, 0);

var _popup_size = 91;
// 1-indexed queue: index 0 is a dead slot; arrays grow as popups are added by scr_popup
popup = [0];
popup_type = [""];
popup_text = [""];
popup_image = [""];
popup_special = [""];

/// @type {Array<Struct.NotificationAlert>}
alerts_list = [];

battles = [];

add_battle = function(_battle){
	array_push(battles, new EndTurnBattle(_battle));
}
var _string_size = 16;
strin = array_create(_string_size, "");

audiences = 0;
audience = 0;
audience_stack = [];

handle_discovered_governor_assasinations();

alerts = 0;
fast = 0; // Playback cursor: alerts unlock (fade in + typewriter) once fast >= their position
show = -1;
// Capture the starting roster before any shared training changes cohesion.
report_fleet = noone;
report_ships = [];
deployment_by_ship = array_create(array_length(obj_ini.ship), 0);
with (obj_p_fleet) {
    fleet_ensure_command_state(id);
    var _master = voyage_master_aboard(id);
    if (!is_struct(_master) && command_uid != "" && (op_system != "" || auto_battle_mode != 0 || is_struct(deployment) || (command_patrol && command_end != "") || recall_order != "")) {
        detachment_turn(id, other.id);
    }
    if (is_struct(_master) && (action == "move" || (action == "" && command_patrol && command_end != ""))) {
        other.report_fleet = id;
        other.report_ships = full_ship_array();
        voyage_prepare(id, _master);
    } else if (voyage_turns > 0 || voyage_master != "") {
        voyage_reset(id);
    }
}
fortress_turn();
cult_watch_turn();
chapel_turn();
squad_cohesion_turn();
