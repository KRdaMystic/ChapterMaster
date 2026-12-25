/// Initialize only absent fleet state. Never share mutable arrays between fleets.
/// Called before reading orders as well as after loading a save.
function fleet_ensure_command_state(_fleet) {
    if (!variable_instance_exists(_fleet, "command_uid")) _fleet.command_uid = "";
    if (!variable_instance_exists(_fleet, "command_title")) _fleet.command_title = "";
    if (!variable_instance_exists(_fleet, "command_patrol")) _fleet.command_patrol = false;
    if (!variable_instance_exists(_fleet, "op_order")) _fleet.op_order = "";
    if (!variable_instance_exists(_fleet, "op_system")) _fleet.op_system = "";
    if (!variable_instance_exists(_fleet, "op_search_from")) _fleet.op_search_from = "";
    if (!variable_instance_exists(_fleet, "op_party")) _fleet.op_party = [];
    if (!variable_instance_exists(_fleet, "op_request")) _fleet.op_request = "";
    if (!variable_instance_exists(_fleet, "op_result")) _fleet.op_result = "";
    if (!variable_instance_exists(_fleet, "op_planet")) _fleet.op_planet = 0;
    if (!variable_instance_exists(_fleet, "command_start")) _fleet.command_start = "";
    if (!variable_instance_exists(_fleet, "command_end")) _fleet.command_end = "";
    if (!variable_instance_exists(_fleet, "command_backup")) _fleet.command_backup = false;
    if (!variable_instance_exists(_fleet,"strike_policy") || !array_contains([0,1,2],_fleet.strike_policy)) _fleet.strike_policy = 2;
    if (!variable_instance_exists(_fleet, "auto_battle_mode")) _fleet.auto_battle_mode = 0;
    if (!variable_instance_exists(_fleet, "deployment")) _fleet.deployment = 0;
    if (!variable_instance_exists(_fleet, "recall_order")) _fleet.recall_order = "";
    // 0 = reserve damaged ships, 1 = press on, 2 = first damaged ship.
    if (!variable_instance_exists(_fleet, "hull_policy")) _fleet.hull_policy = 0;
    // Simulated naval battles only. 0 captain, 1 marked Marines only, 2 off.
    if (!variable_instance_exists(_fleet, "boarding_policy")) _fleet.boarding_policy = 0;
    if (!is_real(_fleet.boarding_policy) || !array_contains([0, 1, 2], _fleet.boarding_policy)) _fleet.boarding_policy = 0;
    if (!variable_instance_exists(_fleet, "tour_limit")) _fleet.tour_limit = 0;
    if (!variable_instance_exists(_fleet, "command_notice")) _fleet.command_notice = "";
    if (!variable_instance_exists(_fleet, "voyage_turns")) _fleet.voyage_turns = 0;
    if (!variable_instance_exists(_fleet, "voyage_actions")) _fleet.voyage_actions = 0;
    if (!variable_instance_exists(_fleet, "voyage_master")) _fleet.voyage_master = "";
    if (!variable_instance_exists(_fleet, "voyage_training")) _fleet.voyage_training = 0;
    if (!variable_instance_exists(_fleet, "voyage_xp")) _fleet.voyage_xp = 0;
    if (!variable_instance_exists(_fleet, "voyage_strength")) _fleet.voyage_strength = 0;
    if (!variable_instance_exists(_fleet, "voyage_squads")) _fleet.voyage_squads = [];
    if (!variable_instance_exists(_fleet, "voyage_scores")) _fleet.voyage_scores = [];
    if (!variable_instance_exists(_fleet, "voyage_notes")) _fleet.voyage_notes = [];
    // A partially imported save can also contain undefined values.
    if (!is_string(_fleet.op_system)) _fleet.op_system = "";
    if (!is_string(_fleet.op_search_from)) _fleet.op_search_from = "";
    if (!is_string(_fleet.op_order)) _fleet.op_order = "";
    if (_fleet.op_order == "Clear system") _fleet.op_order = "Purge enemies";
    if (!is_array(_fleet.op_party)) _fleet.op_party = [];
    if (!is_string(_fleet.op_result)) _fleet.op_result = "";
    if (!is_real(_fleet.op_planet)) _fleet.op_planet = 0;
    if (is_undefined(_fleet.op_request)) _fleet.op_request = "";
}

function fleet_has_roles(fleet, roles = []) {
    var all_ships = fleet.full_ship_array();
    for (var i = 0; i <= 10; i++) {
        for (var s = 0; s < array_length(obj_ini.TTRPG[i]); s++) {
            var unit = fetch_unit([i, s]);
            if (!is_struct(unit)) {
                continue;
            }
            if (unit.planet_location < 1) {
                if (array_contains(all_ships, unit.ship_location)) {
                    if (array_contains(roles, unit.role())) {
                        return true;
                    }
                }
            }
        }
    }
}


function find_ship_fleet(_index){
    var _fleet = noone;
    with (obj_p_fleet){
        var _arrays = [capital_num,frigate_num,escort_num];
        for (var i=0;i<3;i++){
            if (array_contains(_arrays[i], _index)){
                _fleet = id;
                break;
            }
        }
        if (_fleet !=noone){
            break
        }
    }
    return _fleet;
}

/// @desc Creates a new player fleet, registering at the nearest star if within 50px.
/// @param {Real} _x
/// @param {Real} _y
/// @param {Array} _ships  Optional array of ship IDs to add to the fleet
/// @returns {Id.Instance.obj_p_fleet}
function create_player_fleet(_x, _y, _ships = []) {
    var _fleet = instance_create(_x, _y, obj_p_fleet);
    _fleet.owner = eFACTION.PLAYER;
    fleet_register_at_nearest_star(_fleet);
    for (var _i = 0; _i < array_length(_ships); _i++) {
        add_ship_to_fleet(_ships[_i], _fleet);
    }

    return _fleet;
}

function split_selected_into_new_fleet(start_fleet) {
    fleet_revoke(start_fleet, "Fleet divided");
    var new_fleet = create_player_fleet(x, y);
    with (start_fleet) {
        // Pass over ships to the new fleet, if they are selected
        var cap_number = array_length(capital);

        for (var i = 0; i < cap_number; i++) {
            if ((capital[i] != "") && capital_sel[i]) {
                move_ship_between_player_fleets(self, new_fleet, "capital", i);
                i--;
                cap_number--;
            }
        }
        var frig_number = array_length(frigate);
        for (var i = 0; i < frig_number; i++) {
            if ((frigate[i] != "") && frigate_sel[i]) {
                move_ship_between_player_fleets(self, new_fleet, "frigate", i);
                i--;
                frig_number--;
            }
        }
        var esc_number = array_length(escort);
        for (var i = 0; i < esc_number; i++) {
            if ((escort[i] != "") && escort_sel[i]) {
                move_ship_between_player_fleets(self, new_fleet, "escort", i);
                i--;
                esc_number--;
            }
        }
        set_player_fleet_image();
    }
    return new_fleet;
}

/// @self Id.Instance.obj_p_fleet
function cancel_fleet_movement() {
    fleet_revoke(id, "Course cancelled");
    voyage_reset(id);
    var nearest_star = instance_nearest(x, y, obj_star);
    action = "";
    x = nearest_star.x;
    y = nearest_star.y;
    action_x = 0;
    action_y = 0;
    complex_route = [];
    just_left = false;
    set_fleet_location(nearest_star.name);
    fleet_register_at_star(self, nearest_star);
}

/// @self Id.Instance.obj_p_fleet
function set_new_player_fleet_course(target_array) {
    if (array_length(target_array) > 0) {
        var target_planet = find_star_by_name(target_array[0]);
        var from_star = instance_exists(orbiting);
        var valid = target_planet != noone;
        if (valid) {
            valid = !(from_star && target_planet.id == orbiting.id);
        }
        if (!valid) {
            if (array_length(target_array) > 1) {
                target_planet = find_star_by_name(target_array[1]);
                array_delete(target_array, 0, 2);
            } else {
                return "complex_route_finish";
            }
        } else {
            array_delete(target_array, 0, 1);
        }

        complex_route = target_array;
        var from_x = from_star ? orbiting.x : x;
        var from_y = from_star ? orbiting.y : y;
        action_eta = calculate_fleet_eta(from_x, from_y, target_planet.x, target_planet.y, action_spd, from_star, true, warp_able);
        action_x = target_planet.x;
        action_y = target_planet.y;
        action = "move";
        just_left = true;

        if (from_star) {
            fleet_unregister_from_star(id);
        }

        x = x + lengthdir_x(48, point_direction(x, y, action_x, action_y));
        y = y + lengthdir_y(48, point_direction(x, y, action_x, action_y));
        set_fleet_location("Warp");
    }
}

function find_and_move_ship_between_fleets(out_fleet, in_fleet, index) {
    var _class = player_ships_class(index);
    var relative_index = -1;
    switch (_class) {
        case "capital":
            relative_index = array_get_index(out_fleet.capital_num, index);
            break;
        case "frigate":
            relative_index = array_get_index(out_fleet.frigate_num, index);
            break;
        case "escort":
            relative_index = array_get_index(out_fleet.escort_num, index);
            break;
    }
    if (relative_index != -1) {
        move_ship_between_player_fleets(out_fleet, in_fleet, _class, relative_index);
    }
}

function merge_player_fleets(main_fleet, merge_fleet) {
    var _reunion = is_struct(voyage_master_aboard(main_fleet)) || is_struct(voyage_master_aboard(merge_fleet));
    fleet_revoke(main_fleet, _reunion ? "Rejoined Chapter Master" : "Fleets merged");
    fleet_revoke(merge_fleet, _reunion ? "Rejoined Chapter Master" : "Fleets merged");
    var _merge_ships = merge_fleet.full_ship_array();

    for (var i = 0; i < array_length(_merge_ships); i++) {
        if (_merge_ships[i] < array_length(obj_ini.ship)) {
            find_and_move_ship_between_fleets(merge_fleet, main_fleet, _merge_ships[i]);
        }
    }

    main_fleet.alarm[7] = 1;

    if (instance_exists(obj_fleet_select)) {
        if ((obj_fleet_select.x == merge_fleet.x) && (obj_fleet_select.y == merge_fleet.y)) {
            with (obj_fleet_select) {
                instance_destroy();
            }

            main_fleet.alarm[3] = 1;
        }
    }

    if (instance_exists(obj_turn_end)) {
        for (var _bi = 0; _bi < array_length(obj_turn_end.battles); _bi++) {
            var _battle = obj_turn_end.battles[_bi];
            if (_battle.battle_type != eBATTLE_TYPES.FLEET){
                continue;
            }
            var _player_fleet = _battle.pobject;
            if (_player_fleet.id == merge_fleet.id && _battle.battle_type == eBATTLE_TYPES.FLEET) {
                _battle.pobject = main_fleet.id;
            }
        }
    }

    with (merge_fleet) {
        instance_destroy();
    }
}

function move_ship_between_player_fleets(out_fleet, in_fleet, class, index) {
    if (class == "capital") {
        array_insert(in_fleet.capital, 0, out_fleet.capital[index]);
        array_insert(in_fleet.capital_num, 0, out_fleet.capital_num[index]);
        array_insert(in_fleet.capital_uid, 0, out_fleet.capital_uid[index]);
        array_insert(in_fleet.capital_sel, 0, out_fleet.capital_sel[index]);

        in_fleet.capital_number++;
        array_delete(out_fleet.capital, index, 1);
        array_delete(out_fleet.capital_num, index, 1);
        array_delete(out_fleet.capital_uid, index, 1);
        array_delete(out_fleet.capital_sel, index, 1);

        out_fleet.capital_number--;
    } else if (class == "frigate") {
        array_insert(in_fleet.frigate, 0, out_fleet.frigate[index]);
        array_insert(in_fleet.frigate_num, 0, out_fleet.frigate_num[index]);
        array_insert(in_fleet.frigate_uid, 0, out_fleet.frigate_uid[index]);
        array_insert(in_fleet.frigate_sel, 0, out_fleet.frigate_sel[index]);
        in_fleet.frigate_number++;
        array_delete(out_fleet.frigate, index, 1);
        array_delete(out_fleet.frigate_num, index, 1);
        array_delete(out_fleet.frigate_uid, index, 1);
        array_delete(out_fleet.frigate_sel, index, 1);
        out_fleet.frigate_number--;
    } else if (class == "escort") {
        array_insert(in_fleet.escort, 0, out_fleet.escort[index]);
        array_insert(in_fleet.escort_num, 0, out_fleet.escort_num[index]);
        array_insert(in_fleet.escort_uid, 0, out_fleet.escort_uid[index]);
        array_insert(in_fleet.escort_sel, 0, out_fleet.escort_sel[index]);
        in_fleet.escort_number++;
        array_delete(out_fleet.escort, index, 1);
        array_delete(out_fleet.escort_num, index, 1);
        array_delete(out_fleet.escort_uid, index, 1);
        array_delete(out_fleet.escort_sel, index, 1);
        out_fleet.escort_number--;
    }
}

function delete_ship_from_fleet(index, fleet) {
    // Keep destroyed hull in the denominator until the deployment closes.
    if (is_struct(fleet.deployment) && obj_ini.ship_hp[index] <= 0) {
        var _tour = fleet.deployment;
        if (!struct_exists(_tour, "lost_hull")) _tour.lost_hull = 0;
        _tour.lost_hull += obj_ini.ship_maxhp[index];
    }
    var _ship_class = player_ships_class(index);
    if (_ship_class == "capital") {
        var _delete_index = array_get_index(fleet.capital_num, index);
        array_delete(fleet.capital, _delete_index, 1);
        array_delete(fleet.capital_num, _delete_index, 1);
        array_delete(fleet.capital_uid, _delete_index, 1);
        array_delete(fleet.capital_sel, _delete_index, 1);

        fleet.capital_number--;
    } else if (_ship_class == "frigate") {
        var _delete_index = array_get_index(fleet.frigate_num, index);
        array_delete(fleet.frigate, _delete_index, 1);
        array_delete(fleet.frigate_num, _delete_index, 1);
        array_delete(fleet.frigate_uid, _delete_index, 1);
        array_delete(fleet.frigate_sel, _delete_index, 1);
        fleet.frigate_number--;
    } else if (_ship_class == "escort") {
        var _delete_index = array_get_index(fleet.escort_num, index);
        array_delete(fleet.escort, _delete_index, 1);
        array_delete(fleet.escort_num, _delete_index, 1);
        array_delete(fleet.escort_uid, _delete_index, 1);
        array_delete(fleet.escort_sel, _delete_index, 1);
        fleet.escort_number--;
    }
}

function set_player_fleet_image() {
    var ii = 0;
    ii += capital_number;
    ii += round((frigate_number / 2));
    ii += round((escort_number / 4));
    if (ii <= 1) {
        ii = 1;
    }
    image_index = min(ii, 9);
}

function find_ships_fleet(index) {
    var _chosen_fleet = noone;
    with (obj_p_fleet) {
        if (array_contains(capital_num, index) || array_contains(frigate_num, index) || array_contains(escort_num, index)) {
            _chosen_fleet = self;
        }
    }
    return _chosen_fleet;
}

function add_ship_to_fleet(index, fleet = noone) {
    var _escorts = [
        "Escort",
        "Hunter",
        "Gladius",
    ];
    var _capitals = [
        "Gloriana",
        "Battle Barge",
    ];
    var _frigates = ["Strike Cruiser"];

    if (fleet == noone) {
        if (array_contains(_capitals, obj_ini.ship_class[index])) {
            array_push(capital, obj_ini.ship[index]);
            array_push(capital_num, index);
            array_push(capital_sel, 0);
            array_push(capital_uid, obj_ini.ship_uid[index]);
            capital_number++;
        } else if (array_contains(_frigates, obj_ini.ship_class[index])) {
            array_push(frigate, obj_ini.ship[index]);
            array_push(frigate_num, index);
            array_push(frigate_sel, 0);
            array_push(frigate_uid, obj_ini.ship_uid[index]);
            frigate_number++;
        } else if (array_contains(_escorts, obj_ini.ship_class[index])) {
            array_push(escort, obj_ini.ship[index]);
            array_push(escort_num, index);
            array_push(escort_sel, 0);
            array_push(escort_uid, obj_ini.ship_uid[index]);
            escort_number++;
        }
    } else {
        with (fleet) {
            add_ship_to_fleet(index);
        }
    }
}

/// @desc Handles retreat from space combat.
/// @param {Id.Instance.obj_star|noone} destination_star The star to retreat to. If noone, the fleet stays in place.
function player_retreat_from_fleet_combat(destination_star = noone) {
    try {
        var _battle = obj_turn_end.battles[obj_turn_end.current_battle];
        var _p_fleet = _battle.pobject;
        var _loc_star = _battle.object
        var _battle_opponent = _battle.opponent;

        // Fleet strength comparison
        var _p_strength = _p_fleet.escort_number + _p_fleet.frigate_number * 2 + _p_fleet.capital_number * 4;

        var _en_strength = 0;
        with (obj_en_fleet) {
            if (orbiting == _loc_star && owner == _battle_opponent) {
                _en_strength += escort_number + frigate_number * 2 + capital_number * 4;
            }
        }

        // Higher ratio = harder to escape with minimal losses
        var _ratio = (_p_strength > 0 && _en_strength > 0) ? (_en_strength / _p_strength) * 100 : 0;

        // Ship destruction, prefers losing escorts, then frigates, then capitals
        var _ship_lost = [];
        var _tiers = [
            {
                name: "escort",
                lost: 0,
                label: "Escort",
            },
            {
                name: "frigate",
                lost: 0,
                label: "Strike Cruiser",
            },
            {
                name: "capital",
                lost: 0,
                label: "Battle Barge",
            },
        ];

        var _roll_100 = roll_dice_chapter(1, 100, "low");
        if (scr_has_adv("Kings of Space")) {
            _roll_100 -= 10;
        }

        if (_roll_100 <= 80 && _p_strength <= 2) {
            _roll_100 = -5;
        }

        if (_roll_100 != -5 && _en_strength > 0) {
            repeat (50) {
                var _dice_high = roll_dice_chapter(1, 100, "high");
                if (_dice_high > _ratio) {
                    break;
                }

                _ratio -= 100;

                for (var t = 0; t < array_length(_tiers); t++) {
                    var _tier = _tiers[t];
                    var _number = variable_instance_get(_p_fleet, $"{_tier.name}_number");
                    if (_number > 0) {
                        var _num_arr = variable_instance_get(_p_fleet, $"{_tier.name}_num");
                        var _sid = array_random_element(_num_arr);
                        if (!array_contains(_ship_lost, _sid)) {
                            obj_ini.ship_hp[_sid] = 0;
                            variable_instance_set(_p_fleet, $"{_tier.name}_number", _number - 1);
                            array_push(_ship_lost, _sid);
                            _tier.lost += 1;
                        }

                        break;
                    }
                }

                if (_p_fleet.escort_number + _p_fleet.frigate_number + _p_fleet.capital_number == 0) {
                    break;
                }
            }
        }

        // Release any player_hold trade goods on nearby navy enemies
        with (obj_temp_inq) {
            instance_destroy();
        }

        instance_create(_p_fleet.x, _p_fleet.y, obj_temp_inq);
        with (obj_en_fleet) {
            if (navy == 1 && point_distance(x, y, obj_temp_inq.x, obj_temp_inq.y) < 40 && trade_goods == "player_hold") {
                trade_goods = "";
            }
        }

        with (obj_temp_inq) {
            instance_destroy();
        }

        // Move fleet to chosen destination
        if (instance_exists(destination_star)) {
            with (_p_fleet) {
                set_new_player_fleet_course([destination_star.name]);
            }
        }

        _p_fleet.selected = 0;

        with (obj_fleet_select) {
            instance_destroy();
        }

        obj_controller.popup = 0;

        // Build popup text
        var _total_lost = 0;
        for (var i = 0; i < array_length(_tiers); i++) {
            _total_lost += _tiers[i].lost;
        }

        var _total_remaining = _p_fleet.escort_number + _p_fleet.frigate_number + _p_fleet.capital_number;

        var _text = $"Your fleet is given the command to fall back to {destination_star.name ?? "outer space"}. The vessels turn and prepare to enter the Warp, constantly under a hail of enemy fire.";
        if (_total_lost > 0 && _total_remaining > 0) {
            _text += "\n\nSome of your ships remain behind to draw off the attack and give the rest of your fleet a chance to escape.";
            for (var t = 0; t < array_length(_tiers); t++) {
                var _casualties = _tiers[t].lost;
                if (_casualties > 0) {
                    _text += $" {_casualties} {string_plural(_tiers[t].label, _casualties)} {smart_verb("was", _casualties)} destroyed.";
                }
            }
        } else if (_total_lost == 0) {
            _text += "\n\nThe entire fleet manages to escape with minimal damage.";
        } else if (_total_remaining == 0) {
            _text += "\n\nAll of your ships are destroyed attempting to flee.";
        }

        // Show retreat narrative popup
        obj_popup.type = ePOPUP_TYPE.BATTLE_OPTIONS;
        obj_popup.title = "Fleet Retreating";
        obj_popup.text = _text;
        obj_popup.cooldown = 15;
        obj_controller.menu = 0;

        // Cleanup destroyed ships and empty fleets
        with (_p_fleet) {
            scr_ini_ship_cleanup();
            if (player_fleet_ship_count() == 0) {
                instance_destroy();
            }
        }
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

function set_fleet_location(location) {
    var fleet_ships = full_ship_array();
    for (var i = 0; i < array_length(fleet_ships); i++) {
        var temp = fleet_ships[i];
        if (temp >= 0 && temp < array_length(obj_ini.ship_location)) {
            obj_ini.ship_location[temp] = location;
        }
    }
    for (var co = 0; co <= obj_ini.companies; co++) {
        for (var i = 0; i < array_length(obj_ini.TTRPG[co]); i++) {
            var unit = fetch_unit([co, i]);
            if (!is_struct(unit)) {
                continue;
            }
            if (array_contains(fleet_ships, unit.ship_location)) {
                unit.location_string = location;
            }
        }
    }
}

function selected_ship_types() {
    var capitals = false;
    var frigates = false;
    var escorts = false;
    for (var i = 0; i < array_length(capital); i++) {
        if (capital[i] != "" && capital_sel[i]) {
            capitals = true;
            break;
        }
    }
    for (var i = 0; i < array_length(frigate); i++) {
        if (frigate[i] != "" && frigate_sel[i]) {
            frigates = true;
            break;
        }
    }
    for (var i = 0; i < array_length(escort); i++) {
        if (escort[i] != "" && escort_sel[i]) {
            escorts = true;
            break;
        }
    }
    return [
        capitals,
        frigates,
        escorts,
    ];
}

function player_fleet_ship_count(fleet = noone) {
    var ship_count = 0;
    if (fleet == noone) {
        capital_number = 0;
        frigate_number = 0;
        escort_number = 0;

        for (var i = 0; i < array_length(capital); i++) {
            if (capital[i] != "") {
                ship_count++;
                capital_number++;
            }
        }
        for (var i = 0; i < array_length(frigate); i++) {
            if (frigate[i] != "") {
                ship_count++;
                frigate_number++;
            }
        }
        for (var i = 0; i < array_length(escort); i++) {
            if (escort[i] != "") {
                ship_count++;
                escort_number++;
            }
        }
    } else {
        with (fleet) {
            ship_count = player_fleet_ship_count();
        }
    }
    return ship_count;
}

function player_fleet_selected_count(fleet = noone) {
    var ship_count = 0;
    if (fleet == noone) {
        for (var i = 0; i < array_length(capital); i++) {
            if (capital[i] != "" && capital_sel[i]) {
                ship_count++;
            }
        }
        for (var i = 0; i < array_length(frigate); i++) {
            if (frigate[i] != "" && frigate_sel[i]) {
                ship_count++;
            }
        }
        for (var i = 0; i < array_length(escort); i++) {
            if (escort[i] != "" && escort_sel[i]) {
                ship_count++;
            }
        }
    } else {
        with (fleet) {
            ship_count = player_fleet_selected_count();
        }
    }
    return ship_count;
}

/// @returns {Id.Instance.obj_p_fleet}
function get_nearest_player_fleet(nearest_x, nearest_y, is_static = false, is_moving = false, stop_complex_actions = true) {
    var chosen_fleet = noone;
    if (instance_exists(obj_p_fleet)) {
        with (obj_p_fleet) {
            var viable = !(is_static && action != "");
            if (viable && is_moving) {
                if (action != "move") {
                    viable = false;
                }
            }
            if (stop_complex_actions) {
                viable = !beyond_engagement;
            }
            if (!viable) {
                continue;
            }
            if (point_in_rectangle(x, y, 0, 0, room_width, room_height)) {
                if (chosen_fleet == noone) {
                    chosen_fleet = self;
                }
                if (point_distance(nearest_x, nearest_y, x, y) < point_distance(nearest_x, nearest_y, chosen_fleet.x, chosen_fleet.y)) {
                    chosen_fleet = self;
                }
            }
        }
    }
    return chosen_fleet;
}

function calculate_fleet_content_size(ship_array) {
    var total_content = 0;
    for (var i = 0; i < array_length(ship_array); i++) {
        var _ship_id = ship_array[i];
        if (_ship_id < array_length(obj_ini.ship)) {
            total_content += obj_ini.ship_carrying[_ship_id];
        }
    }
    return total_content;
}

function calculate_fleet_bombard_score(ship_array) {
    var bomb_score = 0;
    for (var i = 0; i < array_length(ship_array); i++) {
        var _ship_id = ship_array[i];
        if (_ship_id < array_length(obj_ini.ship)) {
            bomb_score += ship_bombard_score(_ship_id);
        }
    }
    return bomb_score;
}

function player_fleet_end_turn() {
    try {
        run_problem_sequence("basic_turn_end");
        if (command_uid != "") fleet_command_tick(id);
        var _master = voyage_master_aboard(id);
        if (action == "move" && is_struct(_master)) {
            voyage_prepare(id, _master);
            voyage_turns++;
        } else if (voyage_master != "" || voyage_actions > 0 || voyage_turns > 0) {
            voyage_reset(id);
        }
        acted = 0;
        if (action == "Lost") {
            set_fleet_location("Lost");
            exit;
        } else if (action == "") {
            var spid = instance_nearest(x, y, obj_star);
            fleet_register_at_star(self, spid);

            if (instance_exists(orbiting)) {
                if (orbiting.visited == 0) {
                    for (var planet_num = 1; planet_num <= orbiting.planets; planet_num += 1) {
                        if (array_length(orbiting.p_feature[planet_num]) != 0) {
                            with (orbiting) {
                                scr_planetary_feature(planet_num);
                            }
                        }
                    }
                    orbiting.visited = 1;
                }

                meet_system_governors(orbiting);
            }
        } else if (action == "move") {
            set_fleet_location("Warp");

            if (instance_nearest(action_x, action_y, obj_star).storm > 0) {
                exit;
            }

            var spid = point_distance(x, y, action_x, action_y);
            spid = spid / action_eta;
            var dir = point_direction(x, y, action_x, action_y);

            x = x + lengthdir_x(spid, dir);
            y = y + lengthdir_y(spid, dir);

            action_eta -= 1;
            just_left = false;

            if (action_eta == 0) {
                action = "";
                x = action_x;
                y = action_y;
                fleet_is_orbiting();
                if (orbiting != noone) {
                    arrived_at_star();
                    if (is_struct(deployment)) detachment_arrive(id);
                } else {
                    set_fleet_location("Near " + instance_nearest(x, y, obj_star).name);
                }

                if (array_length(complex_route) > 0) {
                    arrive_at_waypoint();
                } else {
                    fleet_finish_voyage(id);
                    run_problem_sequence("on_arrival");
                }
            }
        }
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

function fleet_captains(_fleet) {
    var _ships = _fleet.full_ship_array();
    var _list = [];
    for (var _co = 0; _co <= obj_ini.companies; _co++) {
        for (var _m = 0; _m < company_length(_co); _m++) {
            var _u = fetch_unit([_co, _m]);
            if (!is_struct(_u) || _u.base_group != "astartes" || _u.allegiance != global.chapter_name) continue;
            if (_u.planet_location > 0 || _u.ship_location < 0 || !array_contains(_ships, _u.ship_location)) continue;
            if (!_u.has_role(eROLE.CAPTAIN) || _u.hp() <= 0 || _u.in_jail() || !_u.controllable() || _u.job != "none") continue;
            if (_u.assignment() == "none") array_push(_list, _u);
        }
    }
    return _list;
}

function fleet_revoke(_fleet, _reason) {
    detachment_close(_fleet, _reason);
    _fleet.recall_order = "";
    _fleet.command_notice = "";
    _fleet.tour_limit = 0;
    if (_fleet.command_uid != "") {
        scr_event_log("", _fleet.command_title + " relinquishes command. " + _reason + ". Direct control restored.");
    }
    _fleet.command_uid = "";
    _fleet.command_title = "";
    _fleet.command_backup = false;
    _fleet.auto_battle_mode = 0;
    detachment_reset_objective(_fleet);
    _fleet.command_patrol = false;
    _fleet.command_start = "";
    _fleet.command_end = "";
}

// Calculate with unrounded hull totals. Reserve flags follow the supplied ship order.
function detachment_hull_state(_fleet, _captain, _ships) {
    var _limit = _captain.has_trait("guardian") ? 70 : 50;
    var _total = 0;
    var _remaining = 0;
    var _low = 0;
    var _alive = 0;
    var _reserve = [];
    if (is_struct(_fleet.deployment) && struct_exists(_fleet.deployment, "lost_hull")) {
        _total = _fleet.deployment.lost_hull;
    }
    for (var i = 0; i < array_length(_ships); i++) {
        var _ship = _ships[i];
        array_push(_reserve, false);
        if (_ship < 0 || _ship >= array_length(obj_ini.ship_maxhp)) continue;
        var _capacity = obj_ini.ship_maxhp[_ship];
        if (_capacity <= 0) continue;
        var _hp = clamp(obj_ini.ship_hp[_ship], 0, _capacity);
        _total += _capacity;
        _remaining += _hp;
        if (_hp <= 0) continue;
        _alive++;
        if (_hp * 100 <= _capacity * _limit) {
            _low++;
            _reserve[i] = true;
        }
    }
    // If intercepted without a healthy screen, all survivors must defend themselves.
    var _screen = _fleet.hull_policy == 0 && _alive > _low;
    return {
        percent: 100 * _remaining / max(1, _total),
        threshold: _limit,
        withdraw: _fleet.hull_policy == 2 ? _low > 0 : _remaining * 100 <= _total * _limit,
        held: _screen ? _low : 0,
        reserve: _reserve
    };
}

function detachment_check_hull(_fleet, _captain, _ships) {
    if (_fleet.recall_order != "") return;
    var _health = detachment_hull_state(_fleet, _captain, _ships);
    if (_health.withdraw) detachment_recall(_fleet, "Home", "Hull damage");
}

function detachment_check_return(_fleet, _captain, _ships) {
    detachment_check_hull(_fleet, _captain, _ships);
    if (_fleet.recall_order == "" && is_struct(_fleet.deployment) && _fleet.tour_limit > 0
        && _fleet.deployment.turns > _fleet.tour_limit) {
        detachment_recall(_fleet, "Home", "Tour complete");
    }
}

function fleet_command_tick(_fleet) {
    fleet_ensure_command_state(_fleet);
    if (_fleet.action == "Lost") {
        fleet_revoke(_fleet, "Fleet lost");
        return;
    }
    var _list = fleet_captains(_fleet);
    var _captain = undefined;
    var _best = undefined;
    for (var i = 0; i < array_length(_list); i++) {
        var _candidate = _list[i];
        if (_candidate.uid == _fleet.command_uid) _captain = _candidate;
        if (!is_struct(_best) || _candidate.experience > _best.experience) _best = _candidate;
    }
    if (!is_struct(_captain)) {
        if (!_fleet.command_backup || !is_struct(_best)) {
            fleet_revoke(_fleet, "Captain unavailable");
            return;
        }
        _captain = _best;
        _fleet.command_uid = _captain.uid;
        _fleet.command_title = _captain.name_role();
        scr_event_log("", _fleet.command_title + " assumes command under succession orders.");
    }
    var _seek = false;
    if (_fleet.op_system != "" && _fleet.action == "" && instance_exists(_fleet.orbiting)) {
        detachment_check_return(_fleet, _captain, _fleet.full_ship_array());
        if (array_length(_fleet.op_party) || _fleet.op_request != "") return;
        if (_fleet.recall_order != "") {
            detachment_finish_order(_fleet, "Recalled");
        } else {
            if (!detachment_standing_order(_fleet) || _fleet.op_search_from != _fleet.orbiting.name
                || _fleet.op_system != _fleet.orbiting.name || is_struct(voyage_master_aboard(_fleet))) return;
            _seek = true;
        }
    }
    // An objective owns only op_party (checked above). Historical ship IDs
    // belong to patrols and must never veto a recall or a new objective.
    if (!_seek && _fleet.recall_order == "" && _fleet.command_patrol && (_fleet.auto_battle_mode & 2) != 0 && _fleet.action == "" && instance_exists(_fleet.orbiting)
        && detachment_has_landing_party(_fleet)) {
        detachment_hold(_fleet, "Recover ground forces before departure");
        return;
    }
    // Existing travel always completes before a Captain plots another course.
    if (_fleet.action != "" || array_length(_fleet.complex_route) || !instance_exists(_fleet.orbiting)) return;
    if (_fleet.command_notice == "Recover ground forces before departure") _fleet.command_notice = "";
    if (!_seek && _fleet.recall_order == "" && (!_fleet.command_patrol || _fleet.command_end == "")) return;
    var _from = _fleet.orbiting;
    var _ships = _fleet.full_ship_array();
    for (var j = 0; j < array_length(_ships); j++) {
        var _ship = _ships[j];
        if (_ship < 0 || _ship >= array_length(obj_ini.ship) || obj_ini.ship_hp[_ship] <= 0
            || (obj_controller.fest_scheduled > 0 && obj_controller.fest_sid > 0 && obj_controller.fest_sid == _ship)) {
            fleet_revoke(_fleet, "Ship unavailable");
            return;
        }
    }
    if (_seek) {
        detachment_seek_target(_fleet, _from);
        return;
    }
    detachment_check_return(_fleet, _captain, _ships);
    var _to = noone;
    if (_fleet.recall_order == "Home") {
        _to = find_star_by_name(obj_ini.home_name);
    } else if (_fleet.recall_order == "Chapter Master") {
        _to = detachment_rendezvous();
        if (!instance_exists(_to)) {
            detachment_hold(_fleet, "Waiting for Chapter Master to reach orbit");
            return;
        }
    } else {
        if (_from.name != _fleet.command_start && _from.name != _fleet.command_end) {
            fleet_revoke(_fleet, "Off patrol route");
            return;
        }
        _to = find_star_by_name(_from.name == _fleet.command_start ? _fleet.command_end : _fleet.command_start);
    }
    if (instance_exists(_to) && _to.name == _from.name) {
        fleet_revoke(_fleet, "Returned to " + _from.name);
        return;
    }
    if (!instance_exists(_to) || _from.storm > 0 || _to.storm > 0 || !_fleet.warp_able || _fleet.acted || array_length(_fleet.problems)) {
        detachment_hold(_fleet, "Awaiting a clear route or orders");
        return;
    }
    var _course = detachment_course(_fleet, _from, _to, false);
    if (_course.error != "") {
        detachment_hold(_fleet, _course.error);
        return;
    }
    _fleet.command_notice = "";
    with (_fleet) {
        set_new_player_fleet_course(_course.route);
    }
}

// Offensive orders may enter a contested destination, but avoid hostile waypoints.
function detachment_course(_fleet, _from, _to, _attack) {
    var _path = new FastestRouteAlgorithm(_from.x, _from.y, _to.x, _to.y, _fleet);
    if (_path.final_route_info[1] < 0) {
        return {error: "No viable course"};
    }
    var _route = _path.final_array_path();
    if (!array_length(_route) || _route[array_length(_route) - 1] != _to.name) {
        return {error: "Route unavailable"};
    }
    for (var k = 0; k < array_length(_route); k++) {
        var _stop = find_star_by_name(_route[k]);
        if (!instance_exists(_stop) || _stop.storm > 0) {
            return {error: "Waypoint unavailable"};
        }
        if (_attack && _stop.name == _to.name) continue;
        if (_stop.name != _from.name && _stop.vision > 0 && (_stop.present_fleet[eFACTION.ORK] > 0 || _stop.present_fleet[eFACTION.CHAOS] > 0
            || _stop.present_fleet[eFACTION.TYRANIDS] > 0 || _stop.present_fleet[eFACTION.NECRONS] > 0)) {
            return {error: "Enemy fleet reported at " + _stop.name};
        }
    }
    return {error: "", route: _route};
}

function voyage_master_aboard(_fleet) {
    if (company_length(0) < 1) return undefined;
    var _cm = cm_obj().get_struct();
    if (!is_struct(_cm) || !_cm.has_role(eROLE.CHAPTERMASTER) || _cm.hp() <= 0) return undefined;
    if (_cm.planet_location > 0 || _cm.ship_location < 0 || _cm.ship_location >= array_length(obj_ini.ship)) return undefined;
    if (!array_contains(_fleet.full_ship_array(), _cm.ship_location)) return undefined;
    return _cm;
}

function voyage_reset(_fleet) {
    _fleet.voyage_master = "";
    _fleet.voyage_turns = 0;
    _fleet.voyage_actions = 0;
    _fleet.voyage_training = 0;
    _fleet.voyage_xp = 0;
    _fleet.voyage_strength = 0;
    _fleet.voyage_squads = [];
    _fleet.voyage_scores = [];
    _fleet.voyage_notes = [];
}

function voyage_prepare(_fleet, _cm) {
    if (_fleet.voyage_master == _cm.uid) return;
    voyage_reset(_fleet);
    _fleet.voyage_master = _cm.uid;
    var _ships = _fleet.full_ship_array();
    for (var _co = 0; _co <= obj_ini.companies; _co++) {
        for (var _i = 0; _i < company_length(_co); _i++) {
            var _u = fetch_unit([_co, _i]);
            if (!is_struct(_u) || _u.base_group != "astartes" || _u.allegiance != global.chapter_name) continue;
            if (_u.planet_location > 0 || _u.ship_location < 0 || !array_contains(_ships, _u.ship_location)) continue;
            _fleet.voyage_strength++;
            if (_u.squad == "none" || array_contains(_fleet.voyage_squads, _u.squad)) continue;
            var _sq = fetch_squad(_u.squad);
            if (!is_struct(_sq)) continue;
            array_push(_fleet.voyage_squads, _u.squad);
            array_push(_fleet.voyage_scores, _sq.cohesion);
        }
    }
}

function fleet_finish_voyage(_fleet) {
    var _cm = voyage_master_aboard(_fleet);
    if (_fleet.voyage_turns >= 3 && is_struct(_cm) && _fleet.voyage_master == _cm.uid) {
        var _where = instance_exists(_fleet.orbiting) ? _fleet.orbiting.name : "deep space";
        var _heading = _where + " | " + string(_fleet.voyage_turns) + " turns";
        var _summary = _heading + "\nMarines at departure: " + string(_fleet.voyage_strength)
            + "\nTraining sessions: " + string(_fleet.voyage_training)
            + "\nOther activities: " + string(_fleet.voyage_actions - _fleet.voyage_training)
            + "\nTraining XP earned: " + string(_fleet.voyage_xp);
        var _pages = [_summary];
        for (var i = 0; i < array_length(_fleet.voyage_squads); i++) {
            var _sq = fetch_squad(_fleet.voyage_squads[i]);
            if (!is_struct(_sq)) continue;
            var _start = _fleet.voyage_scores[i];
            var _change = _sq.cohesion - _start;
            if (_change == 0 && _sq.cohesion >= 40) continue;
            var _line = "Company " + string(_sq.base_company) + " | " + squad_identity(_sq)
                + "\nCohesion " + string(_start) + " to " + string(_sq.cohesion)
                + " (" + (_change > 0 ? "+" : "") + string(_change) + ")";
            if (_sq.cohesion < 40) _line += "\nLow cohesion";
            array_push(_pages, _line);
        }
        for (var j = array_length(_fleet.voyage_notes) - 1; j >= 0; j--) {
            array_push(_pages, _fleet.voyage_notes[j]);
        }
        // Keep the report with the Chapter Master through automatic fleet mergers.
        _cm.last_voyage_pages = _pages;
        scr_alert("green", "crusade", "Voyage report ready in Fleet Command: " + _heading);
        scr_event_log("", "Chapter Master's voyage: " + _heading + ". " + string(_fleet.voyage_actions)
            + " activities, " + string(_fleet.voyage_xp) + " training XP. See Fleet Command.");
    }
    voyage_reset(_fleet);
}

/// @self Id.Instance.obj_fleet_select
function fleet_command_panel(_fleet, _x, _y, _width) {
    draw_set_halign(fa_left);
    draw_set_color(c_gray);
    var _left = _x + 24;
    var _span = _width - 48;
    fleet_ensure_command_state(_fleet);
    // Older fleet selectors may predate the Orders and Dispatches panels.
    if (!variable_instance_exists(id, "orders_open")) orders_open = false;
    if (!variable_instance_exists(id, "detachment_open")) detachment_open = false;
    if (!variable_instance_exists(id, "archive_index")) archive_index = 0;
    if (!variable_instance_exists(id, "archive_page")) archive_page = 0;
    if (!variable_instance_exists(id, "voyage_page")) voyage_page = 0;
    if (orders_open) {
        detachment_order_menu(_fleet, _left, _y, _span);
        return;
    }
    if (detachment_open) {
        detachment_panel(_fleet, _left, _y, _span);
        return;
    }
    if (point_and_click(draw_unit_buttons([_left + 105, _y + 208], "Dispatches", [1, 1], c_blue))) {
        detachment_open = true;
        archive_index = 0;
        archive_page = 0;
        return;
    }
    var _officer = _fleet.command_uid != "";
    var _title = _officer ? _fleet.command_title : "Direct control";
    draw_text_ext(_left, _y + 85, _title, 20, _span);
    var _count = array_length(command_candidates);
    if (_count > 0) {
        var _pick = command_candidates[command_choice];
        var _name = _pick.name_role();
        var _scale = min(1, _span / max(1, string_width(_name)));
        draw_text_transformed(_left, _y + 140, _name, _scale, _scale, 0);
        if (point_and_click(draw_unit_buttons([_left, _y + 170], "Next Captain", [1, 1], c_blue))) {
            command_choice = (command_choice + 1) mod _count;
        }
        if (point_and_click(draw_unit_buttons([_left, _y + 208], "Appoint", [1, 1], c_green))) {
            var _available = fleet_captains(_fleet);
            for (var i = 0; i < array_length(_available); i++) {
                if (_available[i].uid != _pick.uid) continue;
                if (_fleet.command_uid != _pick.uid) _fleet.auto_battle_mode = 0;
                _fleet.command_uid = _pick.uid;
                _fleet.command_title = _name;
                _officer = true;
                break;
            }
        }
    } else {
        draw_text_ext(_left, _y + 145, "Embark an available Captain to delegate command.", 20, _span);
    }
    if (_officer) {
        var _mode = _fleet.command_patrol ? "Patrol" : "Await orders";
        if (_fleet.op_order != "") _mode = _fleet.op_order;
        if (point_and_click(draw_unit_buttons([_left, _y + 250], "Orders: " + _mode, [1, 1], c_blue))) {
            orders_open = true;
            return;
        }
        var _backup = _fleet.command_backup ? "Backup: Senior Captain" : "Backup: None";
        if (point_and_click(draw_unit_buttons([_left, _y + 290], _backup, [1, 1], c_blue))) {
            _fleet.command_backup = !_fleet.command_backup;
        }
        if (point_and_click(draw_unit_buttons([_left, _y + 330], "Resume direct control", [1, 1], c_red))) {
            fleet_revoke(_fleet, "Relieved by Chapter Master");
        }
        draw_set_color(c_gray);
        var _info = "Choose Orders to assign a mission.";
        if (_fleet.command_patrol) {
            _info = _fleet.command_end == "" ? "Back to ships, then send the entire fleet to a star to set a patrol." : "Patrolling " + _fleet.command_start + " / " + _fleet.command_end;
        }
        if (_fleet.op_order != "") {
            _info = _fleet.op_system == "" ? "Send the whole fleet to a system or choose Here in Orders." : _fleet.op_order + " | " + _fleet.op_system;
        }
        if (_fleet.recall_order != "") _info = "Returning to " + _fleet.recall_order;
        if (_fleet.command_notice != "") _info = _fleet.command_notice;
        draw_text_ext(_left, _y + 375, _info, 20, _span);
    }
    var _master = voyage_master_aboard(_fleet);
    if (_officer && !is_struct(_master)) {
        var _policies = ["Reserve damaged", "Press on", "First ship"];
        var _label_policy = "Hull: " + _policies[_fleet.hull_policy];
        if (point_and_click(draw_unit_buttons([_left, _y + 455], _label_policy, [1, 1], c_blue))) {
            _fleet.hull_policy = (_fleet.hull_policy + 1) mod 3;
        }
        for (var _ci = 0; _ci < _count; _ci++) {
            var _off = command_candidates[_ci];
            if (_off.uid != _fleet.command_uid) continue;
            var _h = detachment_hull_state(_fleet, _off, _fleet.full_ship_array());
            var _readout = "Fleet hull " + string_format(_h.percent, 0, 1) + "%";
            var _cutoff = string(_h.threshold) + "%";
            if (_fleet.hull_policy == 2) {
                _readout += "\nRecall at " + _cutoff + " on any ship.";
            } else {
                _readout += "\nRecall at " + _cutoff + " fleet hull.";
                if (_fleet.hull_policy == 0) _readout += "\nNaval auto-battle reserves: " + string(_h.held);
                else _readout += "\nAll ships fight.";
            }
            draw_set_color(c_gray);
            draw_text_ext(_left, _y + 495, _readout, 19, _span);
            break;
        }
    }
    if (is_struct(_master) && array_length(_master.last_voyage_pages) > 0) {
        var _pages = _master.last_voyage_pages;
        var _total = array_length(_pages);
        voyage_page = clamp(voyage_page, 0, _total - 1);
        var _label = "Voyage report " + string(voyage_page + 1) + "/" + string(_total);
        if (_total > 1) _label += "  >";
        if (point_and_click(draw_unit_buttons([_left, _y + 455], _label, [1, 1], c_blue))) {
            voyage_page = (voyage_page + 1) mod _total;
        }
        draw_set_color(c_gray);
        draw_text_ext(_left, _y + 495, _pages[voyage_page], 19, _span);
    }
}

function detachment_turn(_fleet, _end) {
    var _ships = _fleet.full_ship_array();
    if (!is_struct(_fleet.deployment)) {
        var _new = {
            commander: _fleet.command_title, turns: 0, systems: [], circuits: 0, outbound: false,
            training: 0, xp: 0, lessons: 0, disputes: 0, losses: 0, fallen: "",
            squads: [], initial: [], cause: "", delays: 0
        };
        for (var _co = 0; _co <= obj_ini.companies; _co++) {
            for (var _m = 0; _m < company_length(_co); _m++) {
                var _u = fetch_unit([_co, _m]);
                if (!is_struct(_u) || _u.planet_location > 0 || _u.ship_location < 0 || !array_contains(_ships, _u.ship_location)) continue;
                if (_u.squad == "none" || array_contains(_new.squads, _u.squad)) continue;
                var _sq = fetch_squad(_u.squad);
                if (!is_struct(_sq)) continue;
                array_push(_new.squads, _u.squad);
                array_push(_new.initial, _sq.cohesion);
            }
        }
        _fleet.deployment = _new;
    }
    _fleet.deployment.turns++;
    for (var i = 0; i < array_length(_ships); i++) {
        if (_ships[i] >= 0 && _ships[i] < array_length(_end.deployment_by_ship)) {
            _end.deployment_by_ship[_ships[i]] = _fleet.deployment;
        }
    }
}

function detachment_rendezvous() {
    if (company_length(0) == 0) return noone;
    var _cm = cm_obj().get_struct();
    if (!is_struct(_cm) || _cm.ship_location < 0 || _cm.planet_location > 0) return noone;
    var _flagship = find_ship_fleet(_cm.ship_location);
    if (!instance_exists(_flagship) || _flagship.action != "" || !is_struct(voyage_master_aboard(_flagship))) return noone;
    return _flagship.orbiting;
}

function detachment_recall(_fleet, _destination, _cause) {
    _fleet.recall_order = _destination;
    _fleet.command_notice = "";
    if (is_struct(_fleet.deployment)) _fleet.deployment.cause = _cause;
    scr_event_log("", _fleet.command_title + " returning to " + _destination + ". " + _cause + ".");
}

function detachment_hold(_fleet, _why) {
    if (_fleet.command_notice == _why) return;
    _fleet.command_notice = _why;
    if (is_struct(_fleet.deployment)) _fleet.deployment.delays++;
    scr_event_log("", _fleet.command_title + " holding position. " + _why + ".");
    scr_alert("yellow", "crusade", _fleet.command_title + " holding. " + _why);
}

function detachment_arrive(_fleet) {
    var _tour = _fleet.deployment;
    var _here = _fleet.orbiting.name;
    if (!array_contains(_tour.systems, _here)) array_push(_tour.systems, _here);
    if (array_length(_fleet.complex_route)) return;
    if (_here == _fleet.command_end) _tour.outbound = true;
    if (_here == _fleet.command_start && _tour.outbound) {
        _tour.circuits++;
        _tour.outbound = false;
    }
    if (_here == obj_ini.home_name && _fleet.recall_order != "Chapter Master"
        && ((_tour.turns >= max(6, _fleet.tour_limit) && _fleet.command_patrol) || _fleet.recall_order == "Home")) {
        if (_fleet.recall_order == "" && _fleet.command_patrol && _fleet.tour_limit == 0) {
            // An open patrol can call at home without cancelling its standing orders.
            detachment_close(_fleet, "Home port call");
        } else {
            fleet_revoke(_fleet, "Returned home");
        }
    }
}

function detachment_close(_fleet, _reason) {
    var _tour = _fleet.deployment;
    if (!is_struct(_tour)) return;
    _fleet.deployment = 0;
    var _engaged = struct_exists(_tour, "engagements") && array_length(_tour.engagements) > 0;
    if (!struct_exists(_tour, "objective") && !_engaged && _tour.turns < 6 && _tour.fallen == "" && _tour.losses == 0 && _tour.cause != "Hull damage") return;
    var _ships = _fleet.full_ship_array();
    var _damaged = 0;
    for (var i = 0; i < array_length(_ships); i++) {
        var _s = _ships[i];
        if (_s >= 0 && _s < array_length(obj_ini.ship) && obj_ini.ship_hp[_s] < obj_ini.ship_maxhp[_s]) _damaged++;
    }
    var _title = _fleet.command_title + " | Turn " + string(obj_controller.turn);
    var _pages = [_title + "\n" + _reason + "\n" + string(_tour.turns) + " turns away"
        + "\nSystems visited: " + string(array_length(_tour.systems)) + "\nPatrol circuits: " + string(_tour.circuits)];
    var _status = "Damaged ships: " + string(_damaged) + "\nDeaths aboard: " + string(_tour.losses)
        + "\nHolds: " + string(_tour.delays);
    if (_tour.cause != "") _status += "\n" + _tour.cause;
    if (_tour.fallen != "") _status += "\nFallen: " + _tour.fallen;
    if (_tour.commander != _fleet.command_title) _status += "\nDeparted under " + _tour.commander;
    array_push(_pages, _status);
    if (struct_exists(_tour, "ministry")) {
        array_push(_pages, "Chaplain services " + string(_tour.services) + "\n" + _tour.ministry);
        if (struct_exists(_tour, "counsel") && _tour.counsel != _tour.ministry) array_push(_pages, _tour.counsel);
    }
    if (struct_exists(_tour, "objective")) array_push(_pages, _tour.objective);
    array_push(_pages, "Training sessions: " + string(_tour.training) + "\nTraining XP: " + string(_tour.xp)
        + "\nMentoring sessions: " + string(_tour.lessons) + "\nDisputes: " + string(_tour.disputes));
    if (_engaged) {
        for (var _b = 0; _b < array_length(_tour.engagements); _b++) {
            array_push(_pages, _tour.engagements[_b]);
        }
    }
    for (var j = 0; j < array_length(_tour.squads); j++) {
        var _sq = fetch_squad(_tour.squads[j]);
        if (!is_struct(_sq)) continue;
        var _line = "Company " + string(_sq.base_company) + " | " + squad_identity(_sq)
            + "\nCohesion " + string(_tour.initial[j]) + " to " + string(_sq.cohesion);
        if (_sq.cohesion < 40) _line += "\nRecommend a Chaplain's review.";
        array_push(_pages, _line);
    }
    array_insert(obj_ini.detachment_archive, 0, _pages);
    if (array_length(obj_ini.detachment_archive) > 12) array_delete(obj_ini.detachment_archive, 12, 1);
    var _msg = "Detachment debrief: " + _title + ". " + _reason + ". Open Fleet Command > Dispatches.";
    scr_event_log("", _msg);
    scr_alert("green", "crusade", _msg);
}

/// @self Id.Instance.obj_fleet_select
function detachment_panel(_fleet, _left, _y, _span) {
    if (point_and_click(draw_unit_buttons([_left, _y + 90], "Back to command", [1, 1], c_blue))) {
        detachment_open = false;
        return;
    }
    if (_fleet.command_uid != "" && !is_struct(voyage_master_aboard(_fleet))) {
        var _duration = _fleet.tour_limit == 0 ? "Open" : string(_fleet.tour_limit) + " turns";
        if (point_and_click(draw_unit_buttons([_left, _y + 132], "Tour: " + _duration, [1, 1], c_blue))) {
            _fleet.tour_limit = (_fleet.tour_limit + 6) mod 18;
        }
        if (point_and_click(draw_unit_buttons([_left, _y + 172], "Recall home", [1, 1], c_green))) {
            detachment_recall(_fleet, "Home", "Recalled");
        }
        if (point_and_click(draw_unit_buttons([_left, _y + 212], "Recall to Chapter Master", [1, 1], c_green))) {
            detachment_recall(_fleet, "Chapter Master", "Recalled");
        }
        draw_set_color(c_gray);
        var _state = _fleet.auto_battle_mode ? "Auto-battle risks losses." : "Orders apply at the next stop.";
        if (_fleet.recall_order != "") _state = "Returning to " + _fleet.recall_order;
        if (_fleet.command_notice != "") _state = _fleet.command_notice;
        if (is_struct(_fleet.deployment)) _state += "\nTurns away: " + string(_fleet.deployment.turns);
        var _modes = ["Manual", "Naval", "Ground", "Both"];
        var _label_mode = "Auto-battle: " + _modes[_fleet.auto_battle_mode];
        if (point_and_click(draw_unit_buttons([_left, _y + 252], _label_mode, [1, 1], c_blue))) {
            _fleet.auto_battle_mode = (_fleet.auto_battle_mode + 1) mod 4;
        }
        var _boarding = ["Captain", "Marked only", "Off"];
        if (point_and_click(draw_unit_buttons([_left, _y + 292], "Sim boarders: " + _boarding[_fleet.boarding_policy], [1, 1], c_blue))) {
            _fleet.boarding_policy = (_fleet.boarding_policy + 1) mod 3;
        }
        draw_set_color(c_gray);
        draw_text_ext(_left, _y + 330, _state, 16, _span);
    }
    draw_set_color(c_gray);
    var _archive = obj_ini.detachment_archive;
    var _count = array_length(_archive);
    if (_count == 0) {
        draw_text_ext(_left, _y + 385, "No debriefs yet. Returning detachments report after six turns away.", 19, _span);
        return;
    }
    archive_index = clamp(archive_index, 0, _count - 1);
    var _label = "Debrief " + string(archive_index + 1) + "/" + string(_count) + "  >";
    if (point_and_click(draw_unit_buttons([_left, _y + 385], _label, [1, 1], c_blue))) {
        archive_index = (archive_index + 1) mod _count;
        archive_page = 0;
    }
    var _pages = _archive[archive_index];
    var _total = array_length(_pages);
    archive_page = clamp(archive_page, 0, _total - 1);
    var _next = "Page " + string(archive_page + 1) + "/" + string(_total) + "  >";
    if (point_and_click(draw_unit_buttons([_left, _y + 425], _next, [1, 1], c_blue))) {
        archive_page = (archive_page + 1) mod _total;
    }
    draw_set_color(c_gray);
    draw_text_ext(_left, _y + 470, _pages[archive_page], 19, _span);
}

function detachment_reset_objective(_fleet) {
    _fleet.op_order = "";
    _fleet.op_system = "";
    _fleet.op_search_from = "";
    _fleet.op_party = [];
    _fleet.op_request = "";
    _fleet.op_result = "";
    _fleet.op_planet = 0;
}

/// @self Id.Instance.obj_fleet_select
function detachment_order_menu(_fleet, _left, _y, _span) {
    if (point_and_click(draw_unit_buttons([_left, _y + 90], "Back to command", [1, 1], c_blue))) {
        orders_open = false;
        return;
    }
    if (array_length(_fleet.op_party) || _fleet.op_request != "") {
        draw_text_ext(_left, _y + 150, "Personnel deployed. Use Dispatches to recall the detachment after recovery.", 20, _span);
        return;
    }
    var _options = ["Await orders", "Patrol", "Purge enemies", "Relieve siege", "Governor mission"];
    var _count = is_struct(voyage_master_aboard(_fleet)) ? 2 : array_length(_options);
    for (var i = 0; i < _count; i++) {
        if (point_and_click(draw_unit_buttons([_left, _y + 135 + 39 * i], _options[i], [1, 1], c_blue))) {
            detachment_close(_fleet, "Orders changed");
            detachment_reset_objective(_fleet);
            _fleet.recall_order = "";
            _fleet.command_notice = "";
            _fleet.command_patrol = i == 1;
            _fleet.command_start = "";
            _fleet.command_end = "";
            if (i >= 2) _fleet.op_order = _options[i];
            else orders_open = false;
            return;
        }
    }
    if (_count == 2) {
        draw_text_ext(_left, _y + 250, "Independent missions require a detachment without the Chapter Master.", 20, _span);
        return;
    }
    if (_fleet.op_order != "" && instance_exists(_fleet.orbiting) && _fleet.action == "") {
        if (point_and_click(draw_unit_buttons([_left, _y + 340], "Here: " + _fleet.op_order, [1, 1], c_green))) {
            _fleet.op_system = _fleet.orbiting.name;
            orders_open = false;
            return;
        }
    }
    var _doctrines = ["Ask me", "Cautious", "Delegate"];
    if (point_and_click(draw_unit_buttons([_left,_y+478], "Strikes: " + _doctrines[_fleet.strike_policy], [1,1], c_blue))) {
        _fleet.strike_policy = (_fleet.strike_policy + 1) mod 3;
    }
    var _help = "Clear hostile fleets and worlds, defend Imperial worlds, or answer a Beast Hunt or training request.";
    if (detachment_standing_order(_fleet)) {
        _help = "Choose Here or send the fleet to a system. Captains recover artifacts and STCs on cleared worlds. STCs need a landed Techmarine.";
    } else if (_fleet.op_order == "Governor mission") {
        _help = "Choose Here or send the whole fleet to a star for one governor assignment.";
    }
    draw_set_color(c_gray);
    draw_text_ext(_left, _y + 390, _help, 20, _span);
}

function detachment_finish_order(_fleet, _result) {
    var _msg = _fleet.op_order + " | " + _fleet.op_system + " | " + _result;
    if (is_struct(_fleet.deployment)) _fleet.deployment.objective = _msg;
    scr_event_log("", _fleet.command_title + " | " + _msg);
    scr_alert("green", "crusade", _msg);
    detachment_reset_objective(_fleet);
    _fleet.command_notice = "";
    if (_fleet.recall_order == "") detachment_close(_fleet, _result);
}

// Only Marines who actually embarked can bring finds back from this landing.
function detachment_secure_finds(_fleet, _party) {
    var _star = _fleet.orbiting;
    var _p = _fleet.op_planet;
    if (!detachment_standing_order(_fleet) || !array_length(_party) || _p <= 0
        || !instance_exists(_star) || _star.name != _fleet.op_system) return;
    var _sites = _star.p_feature[_p];
    var _found = false;
    for (var i = 0; i < array_length(_sites); i++) {
        var _site = _sites[i];
        if (!is_struct(_site)) continue;
        if (struct_exists(_site,"strike_due") && _site.strike_due >= 0) return;
        if (_site.f_type == eP_FEATURES.ARTIFACT || _site.f_type == eP_FEATURES.STC_FRAGMENT) _found = true;
    }
    if (!_found || _star.p_demons[_p] > 0) return;
    var _world = _star.get_planet_data(_p);
    var _enemies = [eFACTION.ORK,eFACTION.TYRANIDS,eFACTION.NECRONS,eFACTION.CHAOS,eFACTION.HERETICS,eFACTION.TAU,eFACTION.ELDAR];
    for (var i = 0; i < array_length(_enemies); i++) {
        var _fac = _enemies[i];
        if (detachment_hostile(_fac) && _world.planet_forces[_fac] > 0) return;
    }
    var _tech = false;
    for (var i = 0; i < array_length(_party); i++) {
        if (_party[i].IsSpecialist(SPECIALISTS_TECHMARINES)) _tech = true;
    }
    var _ship = _party[0].ship_location;
    var _owner = _world.current_owner;
    var _vault = _owner == eFACTION.MECHANICUS || (_world.origional_owner == eFACTION.MECHANICUS && _world.planet_type == "Forge");
    var _report = "Recovery | " + _star.name + " " + scr_roman(_p);
    for (var i = array_length(_sites)-1; i >= 0; i--) {
        var _site = _sites[i];
        if (!is_struct(_site)) continue;
        if (_site.f_type == eP_FEATURES.STC_FRAGMENT) {
            _site.player_hidden = 0;
            if (_vault) {
                _report += " | STC left in Mechanicus vault for your decision";
                continue;
            }
            if (!_tech) {
                _report += " | STC located, landing party needs a Techmarine";
                continue;
            }
            if (!scr_add_stc_fragment(true)) {
                _report += " | STC left on site, research inventory full";
                continue;
            }
            _report += " | STC fragment secured for decryption";
        } else if (_site.f_type == eP_FEATURES.ARTIFACT) {
            _site.player_hidden = 0;
            // Leave contested diplomatic claims for a player-led negotiation.
            if (_owner == eFACTION.MECHANICUS || _owner == eFACTION.INQUISITION
                || _owner == eFACTION.ECCLESIARCHY || _owner == eFACTION.ELDAR) {
                _report += " | Artifact located, local claim requires your decision";
                continue;
            }
            var _id = scr_add_artifact("random","random",4,obj_ini.ship[_ship],_ship);
            var _item = fetch_artifact(_id);
            _report += " | Artifact secured aboard " + obj_ini.ship[_ship] + " (" + _item.get_type_name() + ")";
            if (_item.is_heretical()) {
                for (var j = 0; j < array_length(_party); j++) _party[j].edit_corruption(choose(0,2,4,6,8));
            }
        } else continue;
        array_delete(_sites,i,1);
    }
    detachment_log_battle(_fleet,_report);
}

// Recover only the Marines this order dispatched. Use live ship capacity after losses.
function detachment_recover(_fleet) {
    var _embarked = [];
    var _ships = _fleet.full_ship_array();
    for (var i = array_length(_fleet.op_party) - 1; i >= 0; i--) {
        var _u = fetch_unit_uid(_fleet.op_party[i]);
        if (is_struct(_u) && _u.hp() > 0 && _u.planet_location == _fleet.op_planet && _u.planet_location > 0
            && (_u.location_string == _fleet.op_system || (_u.location_string == "home" && obj_ini.home_name == _fleet.op_system))) {
            if (_u.job != "none" || _u.assignment() != "none") continue;
            for (var j = 0; j < array_length(_ships); j++) {
                var _s = _ships[j];
                if (_s < 0 || obj_ini.ship_hp[_s] <= 0) continue;
                var _loc = obj_ini.ship_location[_s];
                if (_loc != _fleet.op_system && !(_loc == "home" && obj_ini.home_name == _fleet.op_system)) continue;
                if (obj_ini.ship_carrying[_s] + _u.get_unit_size() > obj_ini.ship_capacity[_s]) continue;
                _u.load_marine(_s, _fleet.orbiting);
                if (_u.planet_location < 1) {
                    if (_u.ship_location == _s && _u.base_group == "astartes" && _u.allegiance == global.chapter_name) array_push(_embarked,_u);
                    break;
                }
            }
            if (_u.planet_location > 0) continue;
        }
        array_delete(_fleet.op_party, i, 1);
    }
    detachment_secure_finds(_fleet,_embarked);
    if (array_length(_fleet.op_party)) {
        detachment_hold(_fleet, "Waiting for recovery or transport space");
        return false;
    }
    _fleet.op_planet = 0;
    return true;
}

function detachment_volunteers(_fleet, _training) {
    var _ships = _fleet.full_ship_array();
    var _list = [];
    for (var _co = 0; _co <= obj_ini.companies; _co++) {
        for (var i = 0; i < company_length(_co); i++) {
            var _u = fetch_unit([_co, i]);
            if (!is_struct(_u) || _u.base_group != "astartes" || _u.allegiance != global.chapter_name) continue;
            if (_u.ship_location < 0 || _u.planet_location > 0 || !array_contains(_ships, _u.ship_location)) continue;
            if (_u.uid == _fleet.command_uid || _u.has_role(eROLE.CHAPTERMASTER) || _u.has_role(eROLE.CAPTAIN)
                || _u.in_jail() || !_u.controllable() || _u.hp_portion() < 0.6 || _u.job != "none" || _u.assignment() != "none") continue;
            if (_training && !_u.IsSpecialist(SPECIALISTS_CAPTAIN_CANDIDATES)) continue;
            array_push(_list, _u);
        }
    }
    if (_training) array_sort(_list, function(_a, _b) { return _b.wisdom - _a.wisdom; });
    return _list;
}

function detachment_governor(_fleet) {
    var _star = _fleet.orbiting;
    var _short = false;
    for (var p = 1; p <= _star.planets; p++) {
        if (_star.p_owner[p] != eFACTION.IMPERIUM) continue;
        var _requests = _star.p_problem[p];
        for (var j = 0; j < array_length(_requests); j++) {
            var _req = _requests[j];
            if (_req.delete_mission || _req.stage_id != "preliminary" || _req.timer <= 0) continue;
            var _training = _req.p_id == "train_forces";
            if (!_training && _req.p_id != "hunt_beast") continue;
            var _pool = detachment_volunteers(_fleet, _training);
            var _need = _training ? 1 : 3;
            if (array_length(_pool) < _need) {
                _short = true;
                continue;
            }
            _req.members = [];
            for (var i = 0; i < _need; i++) {
                array_push(_req.members, _pool[i]);
                array_push(_fleet.op_party, _pool[i].uid);
            }
            _fleet.op_request = _req.uid;
            _fleet.op_planet = p;
            _req.__set_members_job_to_mission();
            _req.stage_id = "active";
            _req.timer = _training ? irandom_range(3, 12) : irandom_range(2, 5);
            if (_training) _req.data.assigned_unit = _pool[0].uid;
            _fleet.command_notice = (_training ? "Training PDF" : "Beast hunt") + " | " + _req.p_data.name();
            scr_event_log("", _fleet.command_title + " | " + _fleet.command_notice);
            return;
        }
    }
    detachment_finish_order(_fleet, _short ? "Insufficient eligible Marines" : "No supported request");
}

// Only engage belligerents already at war or inherently hostile in the battle queue.
function detachment_hostile(_fac) {
    return _fac == eFACTION.NECRONS || _fac == eFACTION.TYRANIDS || obj_controller.faction_status[_fac] == "War";
}

function detachment_ground_target(_star, _relief) {
    var _factions = [eFACTION.ORK, eFACTION.TYRANIDS, eFACTION.NECRONS, eFACTION.CHAOS, eFACTION.HERETICS, eFACTION.TAU];
    var _best = {planet: 0, enemy: 0, priority: 0, blocked: false};
    for (var p = 1; p <= _star.planets; p++) {
        var _imperial = _star.p_owner[p] >= eFACTION.PLAYER && _star.p_owner[p] <= eFACTION.ECCLESIARCHY;
        if (_relief && !_imperial) continue;
        var _world = _star.get_planet_data(p);
        if (_world.has_problem("chaos_lord_meeting") || (_star.p_demons[p] > 0 && !strike_host(_star,p))) {
            _best.blocked = true;
            continue;
        }
        for (var j = 0; j < array_length(_factions); j++) {
            var _enemy = _factions[j];
            if (!detachment_hostile(_enemy)) continue;
            var _power = _world.planet_forces[_enemy];
            if (_power <= 0) continue;
            var _priority = _power + (_star.p_halp[p] > 0 ? 20 : 0);
            if (_priority > _best.priority) {
                _best.planet = p;
                _best.enemy = _enemy;
                _best.priority = _priority;
            }
        }
    }
    return _best;
}

function detachment_standing_order(_fleet) {
    return _fleet.op_order == "Purge enemies" || _fleet.op_order == "Relieve siege";
}

function detachment_enemy_ready(_enemy) {
    if (_enemy.action != "" || !detachment_hostile(_enemy.owner)) return false;
    if (_enemy.owner < eFACTION.IMPERIUM || (_enemy.owner > eFACTION.CHAOS && _enemy.owner != eFACTION.NECRONS)) return false;
    return _enemy.capital_number + _enemy.frigate_number + _enemy.escort_number > 0;
}

function detachment_orbital_enemy(_star) {
    for (var i = 0; i < instance_number(obj_en_fleet); i++) {
        var _enemy = instance_find(obj_en_fleet, i);
        if (_enemy.orbiting == _star.id && detachment_enemy_ready(_enemy)) return _enemy;
    }
    return noone;
}

// Search only after the battle queue has confirmed the system is clear and
// the last landing party is aboard. Keep the same deployment and tour clock.
function detachment_seek_target(_fleet, _from) {
    if (_from.storm > 0 || !_fleet.warp_able || _fleet.acted || array_length(_fleet.problems)) return;
    var _relief = _fleet.op_order == "Relieve siege";
    var _local = detachment_ground_target(_from, _relief);
    if (_local.planet > 0 || _local.blocked || instance_exists(detachment_orbital_enemy(_from))) return;
    var _claimed = [];
    for (var i = 0; i < instance_number(obj_p_fleet); i++) {
        var _other = instance_find(obj_p_fleet, i);
        if (_other.id == _fleet.id) continue;
        fleet_ensure_command_state(_other);
        if (detachment_standing_order(_other) && _other.recall_order == "" && _other.command_uid != ""
            && _other.op_search_from != _other.op_system) {
            array_push(_claimed, _other.op_system);
        }
    }
    // Index orbiting enemies once instead of scanning all fleets for each star.
    var _hostiles = {};
    for (var i = 0; i < instance_number(obj_en_fleet); i++) {
        var _enemy = instance_find(obj_en_fleet, i);
        if (!instance_exists(_enemy.orbiting) || !detachment_enemy_ready(_enemy)) continue;
        var _key = _enemy.orbiting.name;
        if (!struct_exists(_hostiles, _key)) _hostiles[$ _key] = _enemy;
    }
    var _land = array_length(detachment_volunteers(_fleet, false)) > 0;
    var _targets = [];
    for (var i = 0; i < instance_number(obj_star); i++) {
        var _star = instance_find(obj_star, i);
        if (_star.id == _from.id || _star.vision <= 0 || _star.storm > 0 || array_contains(_claimed, _star.name)) continue;
        var _urgent = false;
        if (_relief) {
            var _imperial = false;
            for (var p = 1; p <= _star.planets; p++) {
                if (_star.p_owner[p] < eFACTION.PLAYER || _star.p_owner[p] > eFACTION.ECCLESIARCHY) continue;
                _imperial = true;
                if (_star.p_halp[p] > 0) _urgent = true;
            }
            if (!_imperial) continue;
        }
        array_push(_targets, {system: _star, urgent: _urgent, dist: point_distance(_from.x, _from.y, _star.x, _star.y)});
    }
    array_sort(_targets, function(_a, _b) {
        if (_a.urgent != _b.urgent) return _a.urgent ? -1 : 1;
        return sign(_a.dist - _b.dist);
    });
    for (var i = 0; i < array_length(_targets); i++) {
        var _to = _targets[i].system;
        if (struct_exists(_hostiles, _to.name)) {
            if (_hostiles[$ _to.name].owner == eFACTION.CHAOS && _to.has_problem_planet("chaos_lord_meeting")) continue;
        } else if (!_land || detachment_ground_target(_to, _relief).planet == 0) continue;
        var _course = detachment_course(_fleet, _from, _to, true);
        if (_course.error != "") continue;
        _fleet.op_system = _to.name;
        _fleet.op_search_from = "";
        _fleet.command_notice = "";
        scr_event_log("", _fleet.command_title + " | " + _fleet.op_order + " | Proceeding to " + _to.name);
        with (_fleet) {
            set_new_player_fleet_course(_course.route);
        }
        return;
    }
}

// Called after sector AI and before the turn's battle queue is sorted.
function detachment_objective(_fleet, _end) {
    var _star = _fleet.orbiting;
    if (is_struct(_fleet.deployment)) _fleet.deployment.objective = _fleet.op_order + " | " + _fleet.op_system;
    var _officers = fleet_captains(_fleet);
    var _ready = false;
    for (var i = 0; i < array_length(_officers); i++) {
        if (_officers[i].uid != _fleet.command_uid) continue;
        _ready = true;
        // A tour may expire in warp, after the last command tick in orbit.
        if (detachment_standing_order(_fleet)) detachment_check_return(_fleet, _officers[i], _fleet.full_ship_array());
        break;
    }
    if (!_ready) return;
    if (_fleet.op_request != "") {
        var _requests = _star.p_problem[_fleet.op_planet];
        for (var i = 0; i < array_length(_requests); i++) {
            if (_requests[i].uid == _fleet.op_request && !_requests[i].delete_mission) return;
        }
        if (detachment_recover(_fleet)) {
            detachment_finish_order(_fleet, _fleet.op_result == "" ? "Governor assignment ended" : _fleet.op_result);
        }
        return;
    }
    if (_fleet.recall_order != "") {
        if (detachment_recover(_fleet)) detachment_finish_order(_fleet, "Recalled");
        return;
    }
    var _naval = false;
    var _ground = false;
    for (var i = 0; i < array_length(_end.battles); i++) {
        var _battle = _end.battles[i];
        if (_battle.object != _star.id) continue;
        if (_battle.battle_type == eBATTLE_TYPES.FLEET) _naval = true;
        else if (_battle.planet == _fleet.op_planet && array_length(_fleet.op_party)) {
            _battle.pobject = _fleet.id;
            _ground = true;
        }
    }
    if (_naval || _ground) {
        _fleet.op_search_from = "";
        return;
    }
    if (_fleet.op_order == "Governor mission") {
        detachment_governor(_fleet);
        return;
    }
    var _enemy = detachment_orbital_enemy(_star);
    if (instance_exists(_enemy)) {
        _fleet.op_search_from = "";
        if (_enemy.owner == eFACTION.CHAOS && _star.has_problem_planet("chaos_lord_meeting")) {
            detachment_hold(_fleet, "Special encounter needs your orders");
            return;
        }
        _fleet.command_notice = "Contesting orbit at " + _star.name;
        _end.add_battle({battle_type: eBATTLE_TYPES.FLEET, object: _star.id, location: _star.name,
            pobject: _fleet.id, opponent: _enemy.owner});
        return;
    }
    var _target = detachment_ground_target(_star, _fleet.op_order == "Relieve siege");
    if (_fleet.op_planet != 0 && _fleet.op_planet != _target.planet && !detachment_recover(_fleet)) return;
    if (_target.planet == 0) {
        if (_target.blocked) {
            _fleet.op_search_from = "";
            detachment_hold(_fleet, "Special encounter needs your orders");
        } else if (detachment_standing_order(_fleet)) {
            if (_fleet.op_search_from != _star.name) {
                scr_event_log("", _fleet.command_title + " | " + _star.name + " | No eligible threats remain. Seeking next target.");
            }
            _fleet.op_search_from = _star.name;
            _fleet.command_notice = "On station at " + _star.name + ". Seeking targets.";
        } else detachment_finish_order(_fleet, "No eligible threats remain");
        return;
    }
    _fleet.op_search_from = "";
    var _p = _target.planet;
    if (!array_length(_fleet.op_party)) {
        var _pool = detachment_volunteers(_fleet, false);
        if (!array_length(_pool)) {
            detachment_hold(_fleet, "Awaiting eligible landing force");
            return;
        }
        _fleet.op_planet = _p;
        for (var i = 0; i < array_length(_pool); i++) {
            var _u = _pool[i];
            _u.unload(_p, _star);
            if (_u.planet_location == _p) array_push(_fleet.op_party, _u.uid);
        }
    }
    var _active = false;
    for (var j = 0; j < array_length(_fleet.op_party); j++) {
        var _survivor = fetch_unit_uid(_fleet.op_party[j]);
        if (is_struct(_survivor) && _survivor.planet_location == _p && _survivor.location_string == _star.name
            && _survivor.hp() > 0) {
            _active = true;
            break;
        }
    }
    if (!_active) {
        if (detachment_recover(_fleet)) detachment_hold(_fleet, "Landing force unavailable");
        return;
    }
    _fleet.command_notice = "Fighting on " + _star.name + " " + scr_roman(_p);
    for (var j = 0; j < array_length(_end.battles); j++) {
        var _queued = _end.battles[j];
        if (_queued.object == _star.id && _queued.planet == _p && _queued.battle_type == eBATTLE_TYPES.GROUNDFORCES) {
            _queued.pobject = _fleet.id;
            return;
        }
    }
    _end.add_battle({battle_type: eBATTLE_TYPES.GROUNDFORCES, object: _star.id, location: _star.name,
        pobject: _fleet.id, opponent: _target.enemy, planet: _p});
}

function detachment_request_result(_uid, _result) {
    with (obj_p_fleet) {
        fleet_ensure_command_state(id);
        if (op_request == _uid) op_result = _result;
    }
}
