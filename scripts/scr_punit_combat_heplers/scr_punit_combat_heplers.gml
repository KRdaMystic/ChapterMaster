function squeeze_map_forces() {
    try {
        var _player_front_row = get_rightmost();
        var _enemy_front = get_leftmost(obj_enunit, false);
        if (_player_front_row != noone && _enemy_front != noone) {
            if (!collision_point(_player_front_row.x + 10, _player_front_row.y, obj_enunit, 0, 1)) {
                var _move_distance = calculate_block_distances(_player_front_row, _enemy_front) - 2;
                with (obj_pnunit) {
                    move_unit_block("east", _move_distance, true);
                }
            }
        }

        var _player_rear = get_leftmost();
        if (_player_rear != noone) {
            var _enemy_flank = get_rightmost(obj_enunit, true, false);
            if (_enemy_flank != noone) {
                if (_enemy_flank.flank) {
                    var _move_distance = calculate_block_distances(_player_rear, _enemy_flank) - 1;
                    with (obj_enunit) {
                        if (flank && _player_rear.x > x) {
                            move_unit_block("east", _move_distance, true);
                        }
                    }
                }
            }
        }
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

function target_block_is_valid(target, desired_type) {
    try {
        var _is_valid = false;
        if (target == noone) {
            return _is_valid;
        }
        if (instance_exists(target)) {
            if (target.x > -100 && target.object_index == desired_type) {
                if (target.men + target.veh + target.dreads > 0) {
                    _is_valid = true;
                } else {
                    target.x = -5000;
                    instance_deactivate_object(target);
                }
            }
        }
        return _is_valid;
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

function get_rightmost(block_type = obj_pnunit, include_flanking = true, include_main_force = true) {
    try {
        var rightmost = noone;
        if (instance_exists(block_type)) {
            with (block_type) {
                if (!include_flanking && flank) {
                    continue;
                }
                if (!include_main_force && !flank) {
                    continue;
                }
                if (x < -100) {
                    continue;
                }
                if (block_type == obj_pnunit) {
                    if (men + veh + dreads <= 0) {
                        x = -5000;
                        instance_deactivate_object(id);
                        continue;
                    }
                }
                if (rightmost == noone && x > -100) {
                    rightmost = id;
                } else {
                    if (x > rightmost.x) {
                        rightmost = id;
                    }
                }
            }
        }
        return rightmost;
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

function block_has_armour(target) {
    try {
        return target.veh + target.dreads;
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

function get_leftmost(block_type = obj_pnunit, include_flanking = true) {
    try {
        var left_most = noone;
        if (instance_exists(block_type)) {
            with (block_type) {
                if (!include_flanking && flank) {
                    continue;
                }
                if (x < -100) {
                    continue;
                }
                if (block_type == obj_pnunit) {
                    if (men + veh + dreads <= 0) {
                        x = -5000;
                        instance_deactivate_object(id);
                        continue;
                    }
                }
                if (left_most == noone && x > -100) {
                    left_most = id;
                } else {
                    if (x < left_most.x && x > -100) {
                        left_most = id;
                    }
                }
            }
        }
        return left_most;
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

function get_block_distance(block) {
    try {
        return point_distance(x, y, block.x, block.y) / 10;
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

function calculate_block_distances(first_block, second_block) {
    try {
        if (first_block.x == second_block.x) {
            return 0;
        } else {
            if (first_block.x < second_block.x) {
                var _temp_holder = second_block;
                second_block = first_block;
                first_block = _temp_holder;
            }
        }
        return floor(floor((first_block.x - second_block.x) / 10));
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

/// @description Check if the current position of the unit block collides with the other.
/// @param {real} position_x X position of the unit block
/// @param {real} position_y Y position of the unit block
/// @return {bool}
function block_position_collision(position_x, position_y) {
    try {
        return collision_point(position_x, position_y, obj_enunit, 0, 1) || collision_point(position_x, position_y, obj_pnunit, 0, 1);
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

/// @description Attempts to move an unit block and returns whenever the move succeeded or not.
/// @param {string} direction In what direction to move ("east" or "west")
/// @param {real} blocks How far to move (in unit blocks)
/// @param {bool} allow_collision Are unit blocks allowed to passthrough other unit blocks
/// @return {bool}
/// @self Asset.GMObject.obj_pnunit
function move_unit_block(direction, blocks = 1, allow_collision = false) {
    try {
        var distance = 10 * blocks;
        var _new_pos = x;

        if (direction == "east") {
            _new_pos = x + distance;
        } else if (direction == "west") {
            _new_pos = x - distance;
        }

        if (allow_collision == true || !block_position_collision(_new_pos, y)) {
            x = _new_pos;
            return true;
        } else {
            return false;
        }
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
    }
}

/// @description Attempts to move an enemy unit block, choosing direction based on whenever they are flanking or not, only if `obj_nfort` doesn't exists.
/// @self Asset.GMObject.obj_enunit
function move_enemy_block() {
    if (instance_exists(obj_nfort)) {
        exit;
    }

    var _direction = flank ? "east" : "west";
    move_unit_block(_direction);
}

/// @description Creates a priority queue of enemy units based on their x-position and then moves each with `move_enemy_block()`.
function move_enemy_blocks() {
    var _enemy_movement_queue = ds_priority_create();
    with (obj_enunit) {
        ds_priority_add(_enemy_movement_queue, id, x);
    }
    while (!ds_priority_empty(_enemy_movement_queue)) {
        var _enemy_block = ds_priority_delete_min(_enemy_movement_queue);
        with (_enemy_block) {
            move_enemy_block();
        }
    }
    ds_priority_destroy(_enemy_movement_queue);
}

/// @self Asset.GMObject.obj_enunit|Asset.GMObject.obj_pnunit
function block_composition_string() {
    var _composition_string = $"{unit_count}x Total; ";
    if (men > 0) {
        _composition_string += $"{string_plural_count("Normal Unit", men)}; ";
    }
    if (medi > 0) {
        _composition_string += $"{string_plural_count("Big Unit", medi)}; ";
    }
    if (dreads > 0) {
        _composition_string += $"{string_plural_count("Walker", dreads)}; ";
    }
    if (veh > 0) {
        _composition_string += $"{string_plural_count("Vehicle", veh)}; ";
    }
    _composition_string += $"\n";

    _composition_string += arrays_to_string_with_counts(dudes, dudes_num, true, false);

    return _composition_string;
}

function draw_block_composition(_x1, _composition_string) {
    draw_set_alpha(1);
    draw_set_color(CM_GREEN_COLOR);
    draw_line_width(_x1 + 5, 450, 817, 685, 2);
    draw_set_font(fnt_40k_14b);
    draw_text(817, 688, "Row Composition:");
    draw_set_font(fnt_40k_14);
    draw_text_ext(817, 710, _composition_string, -1, 758);
}

function draw_block_fadein() {
    if (obj_ncombat.fadein > 0) {
        draw_set_color(c_black);
        draw_set_alpha(obj_ncombat.fadein / 30);
        draw_rectangle(822, 239, 1574, 662, 0);
        draw_set_alpha(1);
    }
}

/// @self Asset.GMObject.obj_enunit|Asset.GMObject.obj_pnunit
function update_block_size() {
    column_size = men + (medi * 3) + (dreads * 6) + (veh * 8);
}

/// @self Asset.GMObject.obj_enunit|Asset.GMObject.obj_pnunit
function update_block_unit_count() {
    unit_count = men + medi + dreads + veh;
}

/// @description Check if a column has the given target type.
/// @param {Id.Instance.obj_enunit} column  Enemy battle block to check
/// @param {string} target_type  "veh", "medi", or "men"
/// @param {string} mode  "ranged" or "melee"
/// @returns {bool}  true if the column has units matching the target type
function has_target_type(column, target_type, mode = "ranged") {
    try {
        switch (target_type) {
            case "veh":
                return column.veh > 0;
            case "medi":
                return column.medi > 0;
            case "men":
                return mode == "ranged" ? column.men + column.medi > 0 : column.men > 0;
        }

        return false;
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
        return false;
    }
}

/// @description Find an enemy column that has the given target type. Checks the current enemy column first, then cycles through other columns in ranged mode.
/// @param {string} target_type  "veh", "medi", or "men"
/// @param {string} mode  "ranged" or "melee"
/// @returns {Id.Instance|undefined}  The column instance, or undefined if none found
/// @self Asset.GMObject.obj_pnunit
function pick_target_column(target_type, mode) {
    try {
        if (has_target_type(enemy, target_type, mode)) {
            return enemy;
        }

        if (mode == "ranged" && instance_number(obj_enunit) > 1) {
            var _x2 = enemy.x;
            repeat (instance_number(obj_enunit) - 1) {
                _x2 += 10;
                var _enemy2 = instance_nearest(_x2, y, obj_enunit);

                if (has_target_type(_enemy2, target_type, mode) && !check_column_obstruction(enemy.column_size, _enemy2.column_size)) {
                    return _enemy2;
                }
            }
        }

        return undefined;
    } catch (_exception) {
        ERROR_HANDLER.handle_exception(_exception);
        return undefined;
    }
}

/// @description Returns true if the rear column is blocked by the front column.
/// @param {real} front_size  Width/size of the front column.
/// @param {real} back_size  Width/size of the rear column.
/// @returns {bool}  true when the rear column is obstructed.
function check_column_obstruction(front_size, back_size) {
    if (back_size < front_size) {
        return true;
    }

    var _pass_chance = ((back_size / front_size) - 1) * 100;
    return irandom_range(1, 100) > min(_pass_chance, 80);
}

/// @description Returns a human-readable label for a unit block instance.
/// @param {Id.Instance.obj_pnunit|Id.Instance.obj_enunit} _inst
/// @returns {String}
function resolve_block_label(_inst) {
    if (!instance_exists(_inst)) {
        return string(_inst);
    }

    var _object_index = _inst.object_index;

    if (_object_index == obj_nfort) {
        return "Fort";
    }

    if (_object_index != obj_pnunit && _object_index != obj_enunit) {
        return $"inst({_inst.id})";
    }

    var _desc = arrays_to_string_with_counts(_inst.dudes, _inst.dudes_num, true, false);
    return $"<{_desc}>";
}

// Planetary command. Cell numbers run west to east, then north to south.
// All positions, movement and HP projections live on this battle only.
function field_distance(_a, _b) {
    return abs((_a mod 12) - (_b mod 12)) + abs(floor(_a / 12) - floor(_b / 12));
}

function field_team(_t, _n) {
    _t.litany = 1;
    _t.chanted = -1;
    _t.cell = (_n mod 8) * 12 + (floor(_n / 8) mod 3);
    _t.rider = -1;
    _t.aboard = -1;
    _t.moved = false;
    _t.fired = false;
    _t.seats = 0;
    _t.spent = 0;
    _t.travelled = 0;
    _t.tag = "S" + string(_n + 1);
    if (_t.vehicle) {
        _t.tag = "V" + string(_n + 1);
        if (_t.title == "Rhino") _t.seats = 10;
        if (_t.title == "Land Raider") _t.seats = 12;
        _t.speed = _t.title == "Land Speeder" ? 6 : 4;
        _t.reach = _t.title == "Whirlwind" ? 7 : (_t.seats == 10 ? 2 : 4);
        _t.alive = 1;
        _t.shock = 0;
    } else {
        ground_refresh(_t);
        _t.speed = _t.scouts > 0 || _t.entry == "Deep strike" ? 3 : 2;
        if (_t.entry == "Bike") {
            _t.speed = 5;
            _t.tag = (_t.bike_squad ? "B" : "M") + string(_n + 1);
        }
    }
    _t.initial = _t.hp;
}

function field_support(_location) {
    var _bays = 0;
    var _orbital = false;
    for (var i = 0; i < array_length(obj_ini.ship_location); i++) {
        if (obj_ini.ship_location[i] != _location || obj_ini.ship_hp[i] <= 0) continue;
        _orbital = true;
        var _weapons = obj_ini.ship_wep[i];
        if (!is_array(_weapons)) continue;
        for (var j = 0; j < array_length(_weapons); j++) {
            if (_weapons[j] == "Thunderhawk Launch Bays" && obj_ini.ship_wep_condition[i][j] == "") _bays++;
        }
    }
    return {flights: _bays, orbit: _orbital};
}

/// @self Asset.GMObject.obj_ncombat
function field_open() {
    if (on_ship || battle_special != "" || battle_id < 1 || leader || ethereal || threat < 1 || threat > 6
        || is_struct(special_feature) || (!end_turn_battle_queue && !field_assault)) return undefined;
    var _line = [];
    for (var i = 0; i < instance_number(obj_pnunit); i++) {
        var _col = instance_find(obj_pnunit, i);
        for (var j = 0; j < array_length(_col.unit_struct); j++) {
            var _u = _col.unit_struct[j];
            if (!is_struct(_u) || _col.marine_dead[j] || _u.hp() <= 0) continue;
            if (_col.ally[j] || _u.base_group != "astartes") return undefined;
            _line = ground_assign(_line, _u, _col, j);
        }
        for (var j = 1; j < array_length(_col.veh_type); j++) {
            var _type = _col.veh_type[j];
            if (_type == "" || _type == "Defenses" || _col.veh_dead[j] || _col.veh_hp[j] <= 0) continue;
            if (_col.veh_ally[j]) return undefined;
            var _guns = _type == "Rhino" ? 2 : (_type == "Land Raider" ? 12 : 7);
            array_push(_line, {title: _type, vehicle: true, hp: _col.veh_hp[j], power: _guns,
                column: _col, slot: j, entry: "Armour", fought: false});
        }
    }
    if (!array_length(_line)) return undefined;
    for (var i = 0; i < array_length(_line); i++) field_team(_line[i], i);
    // Keep the generated enemy order of battle, including its armour mix.
    var _foes = [];
    var _weight = 0;
    for (var i = 0; i < instance_number(obj_enunit); i++) {
        var _col = instance_find(obj_enunit, i);
        var _mass = 0;
        var _count = 0;
        var _armour = false;
        var _title = "";
        for (var j = 1; j < array_length(_col.dudes_num); j++) {
            var _num = _col.dudes_num[j];
            if (_num <= 0 || _col.dudes[j] == "") continue;
            if (_title == "") _title = _col.dudes[j];
            _count += _num;
            _mass += _num * clamp(_col.dudes_hp[j] / 55, 0.5, 6);
            if (_col.dudes_vehicle[j]) _armour = true;
        }
        if (_mass <= 0) continue;
        var _idx = array_length(_foes);
        var _cell = 11 - (floor(_idx / 8) mod 3) + ((_idx * 3 + 3) mod 8) * 12;
        if (variable_instance_exists(_col, "flank") && _col.flank) {
            // Reuse the original encounter's flankers on the north/south approach.
            var _entry = 4 + (_idx mod 4) + (floor(_idx / 4) mod 2) * 84;
            var _free = true;
            for (var k = 0; k < _idx; k++) if (_foes[k].cell == _entry) _free = false;
            if (_free) _cell = _entry;
        }
        array_push(_foes, {cell: _cell, title: _title, count: _count, armour: _armour,
            mass: _mass, reach: _armour || enemy == eFACTION.TAU ? 4 : (enemy == eFACTION.TYRANIDS ? 1 : 3)});
        _weight += _mass;
    }
    if (!array_length(_foes)) return undefined;
    var _scale = (gate_support ? 1.25 : 1) * (4 * threat + 2 * sqr(threat)) * (1 + 0.045 * max(0, field_fort));
    for (var i = 0; i < array_length(_foes); i++) {
        var _e = _foes[i];
        _e.power = _scale * _e.mass / _weight;
        _e.hp = ceil(17 * _e.power);
        _e.initial = _e.hp;
    }
    var _seed = battle_id * 127 + 31;
    for (var i = 1; i <= string_length(battle_loc); i++) _seed = (_seed * 31 + string_ord_at(battle_loc, i)) mod 65521;
    var _cover_rate = array_contains(["Hive", "Forge", "Death"], battle_climate) ? 36 : 23;
    var _rough_rate = array_contains(["Lava", "Ice", "Dead"], battle_climate) ? 31 : 18;
    var _cells = [];
    for (var i = 0; i < 96; i++) {
        _seed = (_seed * 251 + 197) mod 65521;
        var _tile = (_seed mod 100) < _cover_rate ? 1 : ((_seed mod 100) < _cover_rate + _rough_rate ? 2 : 0);
        if ((i mod 12) < 3 && ((fortified > 0 && defending && field_fort == 0) || (end_turn_battle_queue && formation_set == 2))) _tile = 1;
        if ((i mod 12) >= 9 && field_fort > 0) _tile = 1;
        if (i == 29 || i == 66) _tile = 3;
        array_push(_cells, _tile);
    }
    var _support = field_support(battle_loc);
    var _board = {line: _line, foes: _foes, cells: _cells, active: 0, cycle: 1, mode: 0, flights: _support.flights, orbit: _support.orbit,
        advance: end_turn_battle_queue && formation_set == 1, locked: false, victory: false, over: false, feed: [], climate: battle_climate, strength: global_attack,
        resistance: global_defense, title: battle_loc + " " + scr_roman(battle_id), routes: [], focus: -1};
    field_select(_board, 0);
    field_note(_board, "Destroy all red formations. Hold relays for +10% firepower each.");
    return _board;
}

function field_note(_b, _text) {
    array_push(_b.feed, _text);
    if (array_length(_b.feed) > 4) array_delete(_b.feed, 0, 1);
}

function field_foe(_b, _cell) {
    for (var i = 0; i < array_length(_b.foes); i++) {
        var _e = _b.foes[i];
        if (_e.hp > 0 && _e.cell == _cell) return i;
    }
    return -1;
}

function field_friend(_b, _cell, _after = -1) {
    var _n = array_length(_b.line);
    for (var j = 1; j <= _n; j++) {
        var _i = (_after + j) mod _n;
        var _t = _b.line[_i];
        if (_t.hp > 0 && _t.aboard < 0 && _t.cell == _cell) return _i;
    }
    return -1;
}

function field_speed(_b, _t) {
    if (_t.entry == "Bike" && _b.mode == 1) return 8;
    return max(0, _t.speed + (_b.advance && _b.cycle == 1 ? 1 : 0) - _t.spent);
}

// Bounded flood fill. Crossing rubble costs two steps. Hostiles block transit.
function field_routes(_b, _t) {
    var _cost = array_create(96, 99);
    _cost[_t.cell] = 0;
    var _steps = [-12, -1, 1, 12];
    // Compute boost destinations too. Normal movement still pays the route cost.
    var _allowance = _t.entry == "Bike" ? 8 : field_speed(_b, _t);
    for (var _d = 0; _d < _allowance; _d++) {
        for (var i = 0; i < 96; i++) {
            if (_cost[i] != _d) continue;
            for (var k = 0; k < 4; k++) {
                var _j = i + _steps[k];
                if (_j < 0 || _j >= 96 || field_distance(i, _j) != 1 || field_foe(_b, _j) >= 0) continue;
                var _rough = _b.cells[_j] == 2 && _t.entry != "Deep strike" && _t.title != "Land Speeder";
                _cost[_j] = min(_cost[_j], _d + (_rough ? (_t.entry == "Bike" ? 3 : 2) : 1));
            }
        }
    }
    return _cost;
}

function field_select(_b, _i) {
    _b.active = _i;
    _b.mode = 0;
    _b.routes = field_routes(_b, _b.line[_i]);
}

function field_next(_b, _ready) {
    var _n = array_length(_b.line);
    for (var i = 1; i <= _n; i++) {
        var _j = (_b.active + i) mod _n;
        var _t = _b.line[_j];
        if (_t.hp <= 0 || _t.aboard >= 0 || (_ready && _t.fired)) continue;
        field_select(_b, _j);
        return;
    }
    _b.mode = 0;
}

// 0 normal, 1 board or turbo boost, 2 unload, 3 armour / jump insertion, 4 airlift.
function field_action(_b, _mode) {
    var _t = _b.line[_b.active];
    if (_t.fired || _t.aboard >= 0 || _t.hp <= 0) return false;
    if (_t.entry == "Bike") return _mode == 1 && !_t.moved;
    if (_mode == 2) return _t.rider >= 0;
    if (_t.moved || _t.vehicle || _t.entry == "Walker") return false;
    if (_mode == 1) {
        for (var i = 0; i < array_length(_b.line); i++) {
            var _v = _b.line[i];
            if (_v.seats > 0 && field_carrier(_b, _t, _v.cell) >= 0) return true;
        }
        return false;
    }
    if (_mode == 3) return _b.cycle == 1 && ((_t.entry == "Teleport" && _b.orbit) || _t.entry == "Deep strike");
    return _mode == 4 && _b.flights > 0 && _t.bulk <= 10;
}

function field_carrier(_b, _t, _cell) {
    if (field_distance(_t.cell, _cell) > 1) return -1;
    for (var i = 0; i < array_length(_b.line); i++) {
        var _v = _b.line[i];
        if (_v.hp <= 0 || _v.cell != _cell || _v.seats < _t.bulk || _v.rider >= 0 || _v.fired || _v.moved) continue;
        if (_v.title == "Rhino" && _t.entry == "Teleport") continue;
        return i;
    }
    return -1;
}

function field_legal(_b, _cell) {
    var _t = _b.line[_b.active];
    if (_t.aboard >= 0 || _t.hp <= 0) return false;
    if (_t.fired && (_t.entry != "Bike" || _t.moved || _b.mode != 0)) return false;
    var _d = field_distance(_t.cell, _cell);
    if (_b.mode == 1 && _t.entry != "Bike") return field_carrier(_b, _t, _cell) >= 0;
    if (field_foe(_b, _cell) >= 0) return !_t.fired && _b.mode == 0 && _d <= _t.reach;
    if (field_friend(_b, _cell) >= 0) return false;
    if (_b.mode == 2) return _d == 1;
    if (_b.mode == 3) return _t.entry == "Teleport" || _d <= 7;
    if (_b.mode == 4) return _b.cells[_cell] != 2;
    return !_t.moved && _b.routes[_cell] <= field_speed(_b, _t);
}

function field_flank(_b, _t, _e) {
    if ((_t.cell mod 12) > (_e.cell mod 12)) return true;
    for (var i = 0; i < array_length(_b.line); i++) {
        var _a = _b.line[i];
        if (_a.hp <= 0 || _a.aboard >= 0 || _a == _t || field_distance(_a.cell, _e.cell) > _a.reach) continue;
        if (((_a.cell mod 12) - (_e.cell mod 12)) * ((_t.cell mod 12) - (_e.cell mod 12)) < 0
            || (floor(_a.cell / 12) - floor(_e.cell / 12)) * (floor(_t.cell / 12) - floor(_e.cell / 12)) < 0) return true;
    }
    return false;
}

function field_cover(_b, _cell) {
    return _b.cells[_cell] == 1 || _b.cells[_cell] == 3;
}

function field_attack(_b, _t, _e) {
    var _flank = field_flank(_b, _t, _e);
    var _close = field_distance(_t.cell, _e.cell) == 1;
    var _mod = _flank ? 1.5 : (field_cover(_b, _e.cell) && !_close ? 0.65 : 1);
    var _charge = _close && _t.entry == "Bike" && _t.travelled >= 3;
    if (_charge) _mod *= 1.25;
    var _prayer = field_prayer(_b, _t, true);
    if (_prayer == 1 && _close) _mod *= 1.18;
    if (_prayer == 2 && _close && _t.moved) _mod *= 1.28;
    if (_prayer == 5 && field_mourns(_b, _t)) _mod *= 1.22;
    if (_prayer == 6) _mod *= is_struct(_t.preacher) ? 1.20 : 1.08;
    if (_close && _t.shock > 0) _mod *= 1 + 0.6 * _t.shock / max(1, _t.alive);
    if (field_friend(_b, 29) >= 0) _mod += 0.1;
    if (field_friend(_b, 66) >= 0) _mod += 0.1;
    var _power = _t.power;
    if (!_t.vehicle) {
        var _distance = field_distance(_t.cell, _e.cell);
        for (var i = 0; i < array_length(_t.members); i++) {
            var _m = _t.members[i];
            if (_m.hp > 0 && _m.reach < _distance) _power -= _m.power;
        }
    }
    var _hit = max(1, round(_power * 9 * _mod * _b.strength * random_range(0.8, 1.2)));
    _e.hp = max(0, _e.hp - _hit);
    _t.fired = true;
    _t.fought = true;
    field_note(_b, _t.tag + (_charge ? " charged " : (_flank ? " flanked " : " hit ")) + _e.title + " for " + string(_hit) + (_e.hp <= 0 ? "  /  Destroyed" : ""));
    _b.focus = _e.cell;
    for (var i = 0; i < array_length(_b.foes); i++) if (_b.foes[i].hp > 0) return;
    _b.over = true;
    _b.victory = true;
}

function field_order(_b, _cell) {
    var _t = _b.line[_b.active];
    if (_b.mode == 0 && field_friend(_b, _cell) >= 0) {
        field_select(_b, field_friend(_b, _cell, _b.active));
        return;
    }
    if (!field_legal(_b, _cell)) {
        field_note(_b, "Invalid target. Use a highlighted sector or right-click to cancel.");
        return;
    }
    _b.locked = true;
    if (_b.mode == 1 && _t.entry != "Bike") {
        var _v = field_carrier(_b, _t, _cell);
        _t.aboard = _v;
        _b.line[_v].rider = _b.active;
        _t.moved = true;
        field_select(_b, _v);
        field_note(_b, _t.tag + " embarked. Move the transport, then unload.");
        return;
    }
    if (_b.mode == 2) {
        var _passenger = _t.rider;
        var _r = _b.line[_passenger];
        _r.aboard = -1;
        _r.cell = _cell;
        _r.moved = true;
        _t.rider = -1;
        _t.moved = true;
        field_select(_b, _passenger);
        field_note(_b, _r.tag + " disembarked and can fire.");
        return;
    }
    var _foe = field_foe(_b, _cell);
    if (_foe >= 0) {
        field_attack(_b, _t, _b.foes[_foe]);
        if (!_b.over && _t.entry == "Bike" && field_speed(_b, _t) > 0) {
            _t.moved = false;
            field_select(_b, _b.active);
        } else if (!_b.over) field_next(_b, true);
        return;
    }
    if (_t.entry == "Bike") {
        _t.spent += _b.routes[_cell];
        _t.travelled += field_distance(_t.cell, _cell);
        if (_b.mode == 1) {
            _t.fired = true;
            field_note(_b, _t.tag + " turbo boosted. Fire forfeited.");
        }
    }
    if (_b.mode == 4) _b.flights--;
    if (_b.mode >= 3) field_note(_b, _t.tag + (_b.mode == 4 ? " inserted by Thunderhawk." : " arrived by deep strike."));
    _t.cell = _cell;
    if (_t.rider >= 0) _b.line[_t.rider].cell = _cell;
    _t.moved = true;
    _b.mode = 0;
}

function field_injury(_t, _damage) {
    var _pool = [];
    for (var j = 0; j < array_length(_t.members); j++) {
        if (_t.members[j].hp > 0) array_push(_pool, _t.members[j]);
    }
    while (_damage > 0 && array_length(_pool)) {
        var _i = irandom(array_length(_pool) - 1);
        var _m = _pool[_i];
        var _part = min(40, _damage);
        var _ac = _m.column.marine_ac[_m.slot];
        _m.hp -= max(1, round(_part * clamp(1 - _ac / 100, 0.4, 1)));
        if (_m.hp <= 0) array_delete(_pool, _i, 1);
        _damage -= _part;
    }
    ground_refresh(_t);
}

function field_return_fire(_b, _e, _t) {
    var _close = field_distance(_e.cell, _t.cell) <= 1;
    var _cover = !_close && field_cover(_b, _t.cell) ? 0.65 : 1;
    var _hit = max(1, round(12 * _e.power * (_e.hp / _e.initial) * _cover * random_range(0.75, 1.25)
        * clamp(_b.resistance, 0.5, 1.5) * (_e.reach == 1 ? 1.4 : 1)));
    _t.fought = true;
    if (_t.entry == "Bike" && _t.travelled >= 3 && !_close) _hit = max(1, round(_hit * 0.75));
    var _before = _t.hp;
    if (_t.vehicle) {
        _hit = max(1, round(_hit * (1 - _t.column.veh_ac[_t.slot] / 100)));
        _t.hp = max(0, _t.hp - _hit);
        if (_t.hp <= 0 && _t.rider >= 0) {
            var _r = _b.line[_t.rider];
            _r.aboard = -1;
            _r.cell = _t.cell;
            _r.fought = true;
            field_injury(_r, 15 * _r.alive);
            _t.rider = -1;
            field_note(_b, _r.tag + " caught in the wreck. Survivors: " + string(_r.alive));
        }
    } else {
        var _prayer = field_prayer(_b, _t, false);
        if (_prayer == 3) {
            var _kind = string_lower(_e.title);
            _hit *= (enemy == eFACTION.CHAOS || string_count("daemon", _kind) || string_count("psyk", _kind)) ? 0.65 : 0.92;
        }
        if (_prayer == 4 && (_t.crippled || _t.fallen)) _hit *= 0.70;
        field_injury(_t, max(1, round(_hit * _t.exposure)));
    }
    field_note(_b, _e.title + " hit " + _t.tag + " for " + string(_before - _t.hp) + (_t.hp <= 0 ? "  /  Lost" : ""));
}

function field_enemy_turn(_b) {
    _b.locked = true;
    _b.focus = -1;
    var _dirs = [-1, 12, -12, 1];
    for (var i = 0; i < array_length(_b.foes); i++) {
        var _e = _b.foes[i];
        if (_e.hp <= 0) continue;
        var _target = -1;
        var _best = 999;
        for (var j = 0; j < array_length(_b.line); j++) {
            var _t = _b.line[j];
            if (_t.hp <= 0 || _t.aboard >= 0) continue;
            var _cost = field_distance(_t.cell, _e.cell) + 0.4 * _t.hp / _t.initial;
            if (_b.cells[_t.cell] == 3) _cost -= 0.5;
            if (_cost < _best) {
                _best = _cost;
                _target = j;
            }
        }
        if (_target < 0) break;
        var _t = _b.line[_target];
        var _steps = _e.reach == 1 ? 3 : 2;
        while (_steps > 0 && field_distance(_e.cell, _t.cell) > _e.reach) {
            var _next = _e.cell;
            for (var k = 0; k < 4; k++) {
                var _cell = _e.cell + _dirs[k];
                if (_cell < 0 || _cell >= 96 || field_distance(_cell, _e.cell) != 1) continue;
                if (field_foe(_b, _cell) >= 0 || field_friend(_b, _cell) >= 0) continue;
                if (_b.cells[_cell] == 2 && _steps < 2) continue;
                if (field_distance(_cell, _t.cell) < field_distance(_next, _t.cell)) _next = _cell;
            }
            if (_next == _e.cell) break;
            _e.cell = _next;
            _steps -= _b.cells[_next] == 2 ? 2 : 1;
        }
        if (field_distance(_e.cell, _t.cell) <= _e.reach) field_return_fire(_b, _e, _t);
    }
    var _first = -1;
    for (var i = 0; i < array_length(_b.line); i++) {
        var _t = _b.line[i];
        _t.moved = false;
        _t.fired = false;
        _t.spent = 0;
        _t.travelled = 0;
        if (_first < 0 && _t.hp > 0 && _t.aboard < 0) _first = i;
    }
    if (_first < 0) {
        _b.over = true;
        return;
    }
    _b.cycle++;
    field_select(_b, _first);
}

/// @self Asset.GMObject.obj_ncombat
function field_resolve(_b) {
    // The original result alarms handle recovery, equipment, kills, experience,
    // strategic planet strength and the battle queue, exactly once.
    ground_bonds(_b.line, _b.victory);
    for (var i = 0; i < array_length(_b.line); i++) {
        var _t = _b.line[i];
        if (_t.vehicle) {
            var _col = _t.column;
            _col.veh_hp[_t.slot] = _t.hp;
            if (_t.hp <= 0) {
                _col.veh_dead[_t.slot] = 1;
                player_forces--;
            }
        } else {
            for (var j = 0; j < array_length(_t.members); j++) {
                var _m = _t.members[j];
                if (_m.hp >= _m.start) continue;
                _m.unit.add_or_sub_health(_m.hp - _m.start);
                with (_m.column) {
                    check_dead_marines(_m.unit, _m.slot);
                }
            }
        }
    }
    turn_count = min(49, _b.cycle);
    defeat = _b.victory ? 0 : 1;
    if (_b.victory) {
        enemy_forces = 0;
        with (obj_enunit) instance_destroy();
    }
    started = _b.victory ? 2 : 4;
    defeat_message = 1;
    timer_stage = 0;
    fadein = -500;
    cd = 0;
    click_stall_timer = 0;
    combat_log.push("Planetary action | " + string(_b.cycle) + " rounds | " + (_b.victory ? "Victory" : "Defeat"), eMSG_COLOR.YELLOW);
    field_board = undefined;
}

function field_button_at(_mx, _my) {
    if (_mx < 1180 || _mx >= 1576) return -1;
    if (_my >= 282 && _my < 447) {
        var _row = floor((_my - 282) / 55);
        if ((_my - 282) mod 55 >= 46 || (_mx - 1180) mod 200 >= 196) return -1;
        return 1 + _row * 2 + floor((_mx - 1180) / 200);
    }
    if (_my >= 800 && _my < 866) return 7;
    return -1;
}

function field_mouse_cell(_mx, _my) {
    if (_mx < 24 || _mx >= 1152 || _my < 94 || _my >= 774) return -1;
    return floor((_mx - 24) / 94) + 12 * floor((_my - 94) / 85);
}

/// @self Asset.GMObject.obj_ncombat
function field_input(_b) {
    if (_b.over || instance_exists(obj_popup)) return;
    if (mouse_check_button_pressed(mb_right) || keyboard_check_pressed(vk_escape)) _b.mode = 0;
    if (keyboard_check_pressed(ord("L"))) {
        var _t = _b.line[_b.active];
        if (!_t.vehicle && is_struct(_t.preacher) && _t.aboard < 0 && _t.chanted != _b.cycle && !_t.fired) {
            _t.litany = 1 + (_t.litany % 6);
            field_note(_b, _t.tag + " / " + chapel_litanies()[_t.litany]);
        }
    }
    if (keyboard_check_pressed(vk_tab)) field_next(_b, false);
    if (keyboard_check_pressed(vk_space)) {
        field_enemy_turn(_b);
        return;
    }
    if (!mouse_check_button_pressed(mb_left)) return;
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _cell = field_mouse_cell(_mx, _my);
    if (_cell >= 0) {
        field_order(_b, _cell);
        return;
    }
    var _key = field_button_at(_mx, _my);
    if (_key >= 1 && _key <= 4 && field_action(_b, _key)) _b.mode = _b.mode == _key ? 0 : _key;
    if (_key == 5) field_next(_b, false);
    if (_key == 6 && !_b.locked) {
        field_board = undefined;
        fadein = -1;
    }
    if (_key == 7) field_enemy_turn(_b);
}

function field_box(_x, _y, _w, _h, _colour, _edge = false) {
    draw_set_color(_colour);
    draw_rectangle(_x, _y, _x + _w, _y + _h, _edge);
}

function field_text(_x, _y, _text, _maxw, _colour, _scale = 1) {
    draw_set_color(_colour);
    var _fit = min(_scale, _maxw / max(1, string_width(_text)));
    draw_text_transformed(_x, _y, _text, _fit, _fit, 0);
}

function field_terrain(_x, _y, _tile, _seed, _land) {
    var _shade = merge_color(_land, c_black, 0.08 * (_seed mod 4));
    if (_tile == 3) _shade = make_color_rgb(83, 67, 39);
    field_box(_x, _y, 92, 83, _shade);
    draw_set_color(merge_color(_shade, c_white, 0.12));
    for (var j = 1; j <= 10; j++) {
        var _dx = _x + 6 + ((_seed * 13 + j * 47) mod 77);
        var _dy = _y + 6 + ((_seed * 23 + j * 29) mod 70);
        draw_line(_dx, _dy, _dx + 3, _dy - 1);
    }
    if (_tile == 1) {
        for (var j = 0; j < 4; j++) {
            var _cx = _x + 22 + (j mod 2) * 26;
            var _cy = _y + 18 + floor(j / 2) * 22;
            field_box(_cx, _cy, 18, 14, merge_color(_shade, c_black, 0.32));
            field_box(_cx, _cy, 18, 3, merge_color(_shade, c_white, 0.24));
        }
    }
    if (_tile == 2) {
        for (var j = 0; j < 3; j++) {
            var _cx = _x + 24 + j * 21;
            var _cy = _y + 41 + (j mod 2) * 11;
            draw_triangle(_cx - 13, _cy, _cx, _cy - 24, _cx + 14, _cy, true);
        }
    }
    if (_tile == 3) {
        draw_set_color(make_color_rgb(232, 193, 105));
        draw_circle(_x + 46, _y + 33, 17, true);
        draw_circle(_x + 46, _y + 33, 9, true);
        draw_line(_x + 46, _y + 9, _x + 46, _y + 57);
    }
}

function field_counter(_x, _y, _tag, _label, _hp, _ink, _tank) {
    field_box(_x + 4, _y + 5, 84, 60, make_color_rgb(12, 19, 23));
    field_box(_x + 4, _y + 5, 84, 60, _ink, true);
    draw_set_color(_ink);
    if (_tank) {
        draw_ellipse(_x + 11, _y + 16, _x + 30, _y + 26, true);
    } else {
        draw_line(_x + 12, _y + 14, _x + 27, _y + 28);
        draw_line(_x + 27, _y + 14, _x + 12, _y + 28);
    }
    field_text(_x + 35, _y + 9, _tag, 49, _ink);
    field_text(_x + 9, _y + 32, _label, 74, c_white, 0.84);
    field_box(_x + 9, _y + 56, 74, 4, c_dkgray);
    field_box(_x + 9, _y + 56, 74 * clamp(_hp, 0, 1), 4, _ink);
}

/// @self Asset.GMObject.obj_ncombat
function field_draw(_b) {
    var _oldfont = draw_get_font();
    var _oldh = draw_get_halign();
    var _oldv = draw_get_valign();
    var _oldalpha = draw_get_alpha();
    var _oldcol = draw_get_color();
    draw_set_font(fnt_40k_14b);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(1);
    var _bg = make_color_rgb(9, 17, 20);
    var _panel = make_color_rgb(19, 32, 36);
    var _low = make_color_rgb(54, 73, 76);
    var _sub = make_color_rgb(166, 190, 187);
    var _gold = make_color_rgb(241, 202, 122);
    var _blue = make_color_rgb(105, 218, 226);
    var _red = make_color_rgb(248, 113, 92);
    var _land = make_color_rgb(47, 65, 56);
    if (_b.climate == "Ice") _land = make_color_rgb(57, 78, 93);
    if (_b.climate == "Lava" || _b.climate == "Dead") _land = make_color_rgb(84, 57, 47);
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _hover = field_mouse_cell(_mx, _my);
    var _key = field_button_at(_mx, _my);
    var _t = _b.line[_b.active];
    field_box(0, 0, 1600, 900, _bg);
    field_box(1164, 0, 436, 900, _panel);
    field_text(24, 15, "PLANETARY COMMAND   /   " + string_upper(_b.title), 780, _gold, 1.35);
    field_text(24, 56, "Eliminate all enemy formations    /    " + string(_b.climate) + "    /    " + string(enem), 720, _sub);
    field_text(890, 18, "ROUND   " + string(_b.cycle), 245, c_white, 1.2);
    field_text(890, 55, "THUNDERHAWKS   " + string(_b.flights), 245, _blue);
    var _counts = array_create(96, 0);
    var _top = array_create(96, -1);
    for (var i = 0; i < array_length(_b.line); i++) {
        var _a = _b.line[i];
        if (_a.hp <= 0 || _a.aboard >= 0) continue;
        _counts[_a.cell]++;
        if (_top[_a.cell] < 0 || _b.active == i) _top[_a.cell] = i;
    }
    var _names = ["", "COVER", "ROUGH", "RELAY"];
    for (var i = 0; i < 96; i++) {
        var _x = 24 + (i mod 12) * 94;
        var _y = 94 + floor(i / 12) * 85;
        var _tile = _b.cells[i];
        field_terrain(_x, _y, _tile, i * 31 + _tile, _land);
        var _foe = field_foe(_b, i);
        var _legal = !_b.over && field_legal(_b, i);
        if (_legal) {
            var _tint = _foe >= 0 ? _red : _blue;
            draw_set_alpha(0.14);
            field_box(_x, _y, 92, 83, _tint);
            draw_set_alpha(1);
            field_box(_x + 1, _y + 1, 90, 81, _tint, true);
        }
        if (_foe >= 0) {
            var _e = _b.foes[_foe];
            field_counter(_x, _y, "E" + string(_foe + 1), string(ceil(_e.count * _e.hp / _e.initial)) + " units", _e.hp / _e.initial, _red, _e.armour);
        } else if (_top[i] >= 0) {
            var _a = _b.line[_top[i]];
            var _label = _a.vehicle ? _a.title : string(_a.alive) + " troops";
            if (_a.entry == "Bike") _label = string(_a.alive) + " bikes";
            if (_a.rider >= 0) _label = "+" + _b.line[_a.rider].tag + " aboard";
            if (_counts[i] > 1) _label = string(_counts[i]) + " stacked";
            field_counter(_x, _y, _a.tag, _label, _a.hp / _a.initial, _a.fired ? _sub : _blue, _a.vehicle);
        }
        var _caption = _names[_tile];
        if (_foe >= 0 && _legal && field_flank(_b, _t, _b.foes[_foe])) _caption = "FLANK";
        field_text(_x + 10, _y + 65, _caption, 74, _tile == 3 || _caption == "FLANK" ? _gold : _sub, 0.68);
        if (i == _t.cell || i == _hover) {
            field_box(_x, _y, 92, 83, i == _t.cell ? _gold : c_white, true);
            field_box(_x + 2, _y + 2, 88, 79, i == _t.cell ? _gold : c_white, true);
        }
    }
    field_text(24, 790, "COVER   -35% ranged damage       ROUGH   2 steps       RELAY   +10% firepower       FLANK   +50% and ignores cover", 1120, _sub);
    var _inspect = "Click a formation to select. Click again to cycle a stack. Right-click cancels an order.";
    if (_hover >= 0) {
        var _foe = field_foe(_b, _hover);
        if (_foe >= 0) {
            var _e = _b.foes[_foe];
            _inspect = _e.title + "   /   Strength " + string(_e.hp) + "   /   Range " + string(_e.reach)
                + "   /   Distance " + string(field_distance(_t.cell, _hover));
        } else if (_top[_hover] >= 0) {
            var _a = _b.line[_top[_hover]];
            _inspect = _a.title + "   /   " + string(_a.hp) + " HP   /   " + _a.entry;
        }
    }
    field_text(24, 838, _inspect, 1120, _gold);
    var _prayer = field_prayer(_b, _t, false);
    if (_prayer) {
        var _effects = ["", "+18% melee", "+28% moving into melee", "Reduced damage, strongest against Chaos and psykers",
            "-30% damage to wounded formations", "+22% attack near fallen brothers", "Leader +20% attack, others +8%"];
        var _keyhint = is_struct(_t.preacher) ? (_t.chanted == _b.cycle || _t.fired ? "Locked this round" : "L to cycle") : "In range";
        field_text(24, 868, _keyhint + "   /   " + chapel_litanies()[_prayer] + "   /   " + _effects[_prayer] + "   /   3 sectors", 1120, _blue);
    }
    field_text(1180, 18, "ACTIVE FORMATION   /   " + _t.tag, 390, _blue);
    field_text(1180, 56, _t.title, 390, c_white, 1.24);
    var _detail = _t.vehicle ? "Seats " + string(_t.seats) : string(_t.alive) + " troops   /   Load " + string(_t.bulk);
    if (_t.entry == "Bike") _detail = string(_t.alive) + " bikes   /   Twin Linked Bolters";
    if (_t.rider >= 0) _detail = _b.line[_t.rider].tag + " aboard";
    field_text(1180, 100, _detail + "   /   " + string(_t.hp) + " HP", 390, _sub);
    field_text(1180, 129, "Move " + string(field_speed(_b, _t)) + "    Range " + string(_t.reach) + "    Power " + string(round(_t.power)), 390, _sub);
    field_box(1180, 168, 392, 1, _low);
    var _help = ["Click a lit sector to move or a red target in range to attack. Firing ends this unit's turn.",
        "Pick an adjacent unused transport. Rhinos cannot carry Terminator armour.",
        "Choose an empty adjacent sector. The passengers can still attack.",
        "Choose a landing sector. Jump packs reach 7 steps. Terminators can teleport anywhere.",
        "Choose a clear landing zone. One sortie per working launch bay per battle."];
    var _hint = _t.fired ? "Action spent. Select another unit or end the round." : _help[_b.mode];
    if (_key >= 1 && _key <= 4 && _b.mode == 0) {
        _hint = _help[_key];
        if (_key == 3) _hint = "Round 1 only. Jump packs reach 7 steps. Terminators need a ship in orbit.";
        if (_key == 1) _hint = "Start next to a fresh Rhino or Land Raider. Terminators need a Land Raider.";
    }
    if (_t.entry == "Bike") {
        if (!_t.fired) _hint = "Ride 3 sectors for evasion and charge. Rough costs 3. Fire then move with spare points.";
        if (_b.mode == 1 || _key == 1) _hint = "Turbo boost up to 8 points. No shooting this round.";
        if (_t.fired && !_t.moved) _hint = "Hit and run. Move once with your remaining points or select another unit.";
    }
    draw_set_color(_gold);
    draw_text_ext(1180, 182, _hint, 23, 389);
    var _buttons = ["", _t.entry == "Bike" ? "Turbo boost" : "Embark", "Unload", _t.entry == "Teleport" ? "Teleport" : "Deep strike", "Thunderhawk", "Next  /  Tab", "Classic battle"];
    for (var i = 1; i <= 6; i++) {
        var _x = 1180 + ((i - 1) mod 2) * 200;
        var _y = 282 + floor((i - 1) / 2) * 55;
        var _enabled = i <= 4 ? field_action(_b, i) : (i == 5 || !_b.locked);
        var _ink = _enabled ? (_b.mode == i || _key == i ? _gold : _blue) : _low;
        field_box(_x, _y, 195, 45, _ink, true);
        field_text(_x + 12, _y + 10, _buttons[i], 171, _ink);
    }
    field_text(1180, 463, "BATTLE LOG", 390, _sub);
    for (var i = 0; i < array_length(_b.feed); i++) {
        draw_set_color(i == array_length(_b.feed) - 1 ? c_white : _sub);
        draw_text_ext(1180, 498 + i * 70, _b.feed[i], 21, 390);
    }
    field_box(1180, 800, 395, 65, _key == 7 ? _gold : _blue);
    field_text(1220, 819, "END ROUND   /   SPACE", 320, _bg, 1.12);
    if (_b.over) {
        draw_set_alpha(0.85);
        field_box(0, 330, 1600, 195, _bg);
        draw_set_alpha(1);
        draw_set_halign(fa_center);
        field_text(800, 371, _b.victory ? "SECTOR SECURED" : "FORCE DEFEATED", 900, _b.victory ? _gold : _red, 1.85);
        field_text(800, 449, "Press Enter for casualty recovery and the battle report", 1050, c_white);
    }
    draw_set_halign(_oldh);
    draw_set_valign(_oldv);
    draw_set_alpha(_oldalpha);
    draw_set_color(_oldcol);
    draw_set_font(_oldfont);
}

function field_prayer(_b, _t, _commit) {
    if (_t.vehicle || _t.aboard >= 0 || _t.hp <= 0) return 0;
    var _nearest = 4;
    var _source = undefined;
    for (var i = 0; i < array_length(_b.line); i++) {
        var _a = _b.line[i];
        if (_a.vehicle || _a.hp <= 0 || _a.aboard >= 0 || !is_struct(_a.preacher)) continue;
        var _d = field_distance(_a.cell, _t.cell);
        if (_d < _nearest || _a == _t) {
            _source = _a;
            _nearest = _d;
            if (_a == _t) break;
        }
    }
    if (!is_struct(_source)) return 0;
    if (_commit) _source.chanted = _b.cycle;
    return _source.litany;
}

function field_mourns(_b, _t) {
    for (var i = 0; i < array_length(_b.line); i++) {
        var _a = _b.line[i];
        if (!_a.vehicle && _a.fallen && field_distance(_t.cell, _a.cell) <= 3) return true;
    }
    return false;
}
