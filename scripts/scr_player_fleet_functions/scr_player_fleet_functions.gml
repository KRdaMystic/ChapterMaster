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
    fleet_revoke(main_fleet, "Fleets merged");
    fleet_revoke(merge_fleet, "Fleets merged");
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
    if (_fleet.command_uid != "") {
        scr_event_log("", _fleet.command_title + " relinquishes command. " + _reason + ". Direct control restored.");
    }
    _fleet.command_uid = "";
    _fleet.command_title = "";
    _fleet.command_backup = false;
    _fleet.command_patrol = false;
    _fleet.command_start = "";
    _fleet.command_end = "";
}

function fleet_command_tick(_fleet) {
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
    // Never replace a course or divert a fleet already in transit.
    if (!_fleet.command_patrol || _fleet.command_end == "" || _fleet.action != "" || array_length(_fleet.complex_route)) return;
    if (!instance_exists(_fleet.orbiting)) return;
    var _from = _fleet.orbiting;
    if (_from.name != _fleet.command_start && _from.name != _fleet.command_end) {
        fleet_revoke(_fleet, "Off patrol route");
        return;
    }
    var _to = find_star_by_name(_from.name == _fleet.command_start ? _fleet.command_end : _fleet.command_start);
    if (!instance_exists(_to) || _from.storm > 0 || _to.storm > 0 || !_fleet.warp_able || _fleet.acted || array_length(_fleet.problems)) {
        fleet_revoke(_fleet, "Patrol requires review");
        return;
    }
    var _ships = _fleet.full_ship_array();
    var _threshold = _captain.has_trait("guardian") ? 70 : 50;
    for (var j = 0; j < array_length(_ships); j++) {
        var _ship = _ships[j];
        if (_ship < 0 || obj_ini.ship_hp[_ship] * 100 <= obj_ini.ship_maxhp[_ship] * _threshold
            || (obj_controller.fest_scheduled > 0 && obj_controller.fest_sid > 0 && obj_controller.fest_sid == _ship)) {
            fleet_revoke(_fleet, "Ship damaged or reserved");
            return;
        }
    }
    var _path = new FastestRouteAlgorithm(_from.x, _from.y, _to.x, _to.y, _fleet);
    if (_path.final_route_info[1] < 0) {
        fleet_revoke(_fleet, "No viable course");
        return;
    }
    var _route = _path.final_array_path();
    if (!array_length(_route) || _route[array_length(_route) - 1] != _to.name) {
        fleet_revoke(_fleet, "Route unavailable");
        return;
    }
    for (var k = 0; k < array_length(_route); k++) {
        var _stop = find_star_by_name(_route[k]);
        if (!instance_exists(_stop) || _stop.storm > 0) {
            fleet_revoke(_fleet, "Waypoint unavailable");
            return;
        }
        if (_stop.vision > 0 && (_stop.present_fleet[eFACTION.ORK] > 0 || _stop.present_fleet[eFACTION.CHAOS] > 0
            || _stop.present_fleet[eFACTION.TYRANIDS] > 0 || _stop.present_fleet[eFACTION.NECRONS] > 0)) {
            fleet_revoke(_fleet, "Enemy fleet reported at " + _stop.name);
            return;
        }
    }
    with (_fleet) {
        set_new_player_fleet_course(_route);
    }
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
            var _line = "Company " + string(_sq.base_company) + " | " + _sq.display_name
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
        var _mode = _fleet.command_patrol ? "Orders: Patrol" : "Orders: Await orders";
        if (point_and_click(draw_unit_buttons([_left, _y + 250], _mode, [1, 1], c_blue))) {
            _fleet.command_patrol = !_fleet.command_patrol;
            _fleet.command_start = "";
            _fleet.command_end = "";
        }
        var _backup = _fleet.command_backup ? "Backup: Senior Captain" : "Backup: None";
        if (point_and_click(draw_unit_buttons([_left, _y + 290], _backup, [1, 1], c_blue))) {
            _fleet.command_backup = !_fleet.command_backup;
        }
        if (point_and_click(draw_unit_buttons([_left, _y + 330], "Resume direct control", [1, 1], c_red))) {
            fleet_revoke(_fleet, "Relieved by Chapter Master");
        }
        draw_set_color(c_gray);
        var _info = "Click Orders to toggle patrol. Current travel continues.";
        if (_fleet.command_patrol) {
            _info = _fleet.command_end == "" ? "Back to ships, then send the entire fleet to a star to set a patrol." : "Patrolling " + _fleet.command_start + " / " + _fleet.command_end;
        }
        draw_text_ext(_left, _y + 375, _info, 20, _span);
    }
    var _master = voyage_master_aboard(_fleet);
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
