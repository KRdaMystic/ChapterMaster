#macro PLANET_SLOT_COUNT PLANET_ARRAY_SIZE
#macro STAR_INSTANCE_INDEX PLANET_SLOT_COUNT
#macro VEHICLE_MAINTENANCE_SMALL 0.2
#macro VEHICLE_MAINTENANCE_BIG 1
#macro VEHICLE_REPAIR_SMALL 0.2
#macro VEHICLE_REPAIR_BIG 3
#macro VEHICLE_REPAIR_LIMIT 10
#macro UNIT_HEAL_SMALL 1

enum eSYSTEM_LOC {
    ORBIT,
    PLANET1,
    PLANET2,
    PLANET3,
    PLANET4,
}

/// @self Struct.SpecialistPointHandler
function calculate_full_chapter_spread() {
    tally_marines();
    var veh_location, array_slot;
    var _tech_spread = {};
    var _apoth_spread = {};
    var _unit_spread = {};
    for (var company = 0; company < 11; company++) {
        var _marine_len = array_length(obj_ini.TTRPG[company]);
        var _veh_len = array_length(obj_ini.veh_hp[company]);
        var _company_length = max(_marine_len, _veh_len);

        for (var v = 0; v < _company_length; v++) {
            var key_val = "";
            if (v < _marine_len) {
                var _unit = fetch_unit([company, v]);
                var _mar_loc = _unit.marine_location();
                forge_equipment_maintenance += _unit.equipment_maintenance_burden();
                var _is_tech = _unit.IsSpecialist(SPECIALISTS_TECHS) && !_unit.in_jail() && _unit.hp() > 0;
                if (_is_tech) {
                    add_forge_points_to_stack(_unit);
                }
                var is_healer = ((_unit.IsSpecialist(SPECIALISTS_APOTHECARIES, true) && _unit.gear() == "Narthecium") || (_unit.role() == "Sister Hospitaler")) && _unit.hp() >= 10 && !_unit.in_jail();
                if (is_healer) {
                    add_apoth_points_to_stack(_unit);
                }
                if (_mar_loc[2] != "Warp" && _mar_loc[2] != "Lost") {
                    if (_mar_loc[0] == eLOCATION_TYPES.PLANET) {
                        array_slot = _mar_loc[1];
                    } else if (_mar_loc[0] == eLOCATION_TYPES.SHIP) {
                        array_slot = eSYSTEM_LOC.ORBIT;
                    }
                    key_val = _mar_loc[2];
                } else if (_mar_loc[0] == eLOCATION_TYPES.SHIP) {
                    if (instance_exists(obj_p_fleet)) {
                        with (obj_p_fleet) {
                            if (array_contains(capital_num, _mar_loc[1]) || array_contains(frigate_num, _mar_loc[1]) || array_contains(escort_num, _mar_loc[1])) {
                                key_val = $"{id}";
                                array_slot = eSYSTEM_LOC.ORBIT;
                                break;
                            }
                        }
                    }
                }
                if (key_val != "") {
                    if (!struct_exists(_unit_spread, key_val)) {
                        _unit_spread[$ key_val] = array_create_advanced(PLANET_SLOT_COUNT, []);
                        _tech_spread[$ key_val] = array_create_advanced(PLANET_SLOT_COUNT, []);
                        _apoth_spread[$ key_val] = array_create_advanced(PLANET_SLOT_COUNT, []);
                    }
                    array_push(_unit_spread[$ key_val][array_slot], _unit);
                    if (_is_tech) {
                        array_push(_tech_spread[$ key_val][array_slot], _unit);
                    }
                    if (is_healer) {
                        array_push(_apoth_spread[$ key_val][array_slot], _unit);
                    }
                }
            }

            key_val = "";
            if (company > 0 && v < _veh_len) {
                if (obj_ini.veh_race[company][v] != 0) {
                    if (obj_ini.veh_lid[company][v] > -1) {
                        veh_location = obj_ini.veh_lid[company][v];
                        var _ship_loc = obj_ini.ship_location[veh_location];
                        if (_ship_loc == "Warp" || _ship_loc == "Lost") {
                            if (instance_exists(obj_p_fleet)) {
                                with (obj_p_fleet) {
                                    if (array_contains(capital_num, veh_location) || array_contains(frigate_num, veh_location) || array_contains(escort_num, veh_location)) {
                                        key_val = string(id);
                                        array_slot = eSYSTEM_LOC.ORBIT;
                                        break;
                                    }
                                }
                            }
                        } else if (obj_ini.ship_location[veh_location] != "") {
                            array_slot = eSYSTEM_LOC.ORBIT;
                            key_val = obj_ini.ship_location[veh_location];
                        }
                    }
                    if (obj_ini.veh_wid[company][v] > 0) {
                        key_val = obj_ini.veh_loc[company][v];
                        if (key_val != "") {
                            array_slot = obj_ini.veh_wid[company][v];
                        }
                    }
                    if (key_val != "") {
                        if (!struct_exists(_unit_spread, key_val)) {
                            _unit_spread[$ key_val] = array_create_advanced(PLANET_SLOT_COUNT, []);
                            _tech_spread[$ key_val] = array_create_advanced(PLANET_SLOT_COUNT, []);
                            _apoth_spread[$ key_val] = array_create_advanced(PLANET_SLOT_COUNT, []);
                        }
                        array_push(_unit_spread[$ key_val][array_slot], [company, v]);
                    }
                }
            }
        }
    }
    return [
        _tech_spread,
        _apoth_spread,
        _unit_spread,
    ];
}

function single_loc_point_data() {
    return {
        heal_points_use: 0,
        heal_points: 0,
        forge_points_use: 0,
        forge_points: 0,
    };
}

function system_point_data_spawn() {
    return array_create_advanced(PLANET_SLOT_COUNT, single_loc_point_data());
}

/// @self Struct.SpecialistPointHandler
function process_specialist_points() {
    var _spreads = calculate_full_chapter_spread();
    var _tech_spread = _spreads[0];
    var _apoth_spread = _spreads[1];
    var _unit_spread = _spreads[2];

    var _locations = struct_get_names(_unit_spread);
    var _loc_count = array_length(_locations);

    // --- Step 1: Map Stars to Locations ---
    var _gene_seed_empty = obj_controller.gene_seed <= 0 && obj_controller.recruiting > 0;

    with (obj_star) {
        var _in_spread = variable_struct_exists(_unit_spread, name);

        if (_gene_seed_empty && has_feature(eP_FEATURES.RECRUITING_WORLD)) {
            obj_controller.recruiting = 0;
            scr_alert("red", "recruiting", "The Chapter has run out of gene-seed!", 0, 0);
            _gene_seed_empty = false;
        }

        if (!_in_spread) {
            continue;
        }

        array_push(_unit_spread[$ name], self);
    }

    var _orders = obj_ini.specialist_orders;
    var _implants = scr_item_count("Bionics");
    var _watch_slots = _orders.medical == 2 ? array_length(obj_ini.gene_slaves) : 0;

    static _handle_instance_point_recording = function(_loc_str, _stats) {
        try {
            var _inst_id = real(string_digits(_loc_str));
            if (instance_exists(_inst_id)) {
                _inst_id.point_breakdown = _stats;
            }
        } catch (_ex) {
            LOGGER.error($"Failed to parse instance ID from location string: {_loc_str} | Error: {_ex.message}");
        }
    };

    // --- Step 2: Process Locations ---
    for (var i = 0; i < _loc_count; i++) {
        var _cur_loc = _locations[i];
        var _loc_slots = _unit_spread[$ _cur_loc];
        var _star_inst = (array_length(_loc_slots) > STAR_INSTANCE_INDEX) ? _loc_slots[STAR_INSTANCE_INDEX] : pointer_null;

        if (_star_inst != pointer_null) {
            point_breakdown.systems[$ _star_inst.name] = system_point_data_spawn();
        }

        for (var _p = 0; _p < PLANET_SLOT_COUNT; _p++) {
            var _cur_units = _loc_slots[_p];
            var _unit_count = array_length(_cur_units);
            if (_unit_count == 0) {
                continue;
            }

            var _cur_apoths = _apoth_spread[$ _cur_loc][_p];
            var _cur_techs = _tech_spread[$ _cur_loc][_p];

            var _pool = {
                heal: 0,
                forge: 0,
            };

            // Calculate Generation
            for (var a = 0, _al = array_length(_cur_apoths); a < _al; a++) {
                _pool.heal += _cur_apoths[a].apothecary_point_generation(turn_end)[0];
            }
            for (var t = 0, _tl = array_length(_cur_techs); t < _tl; t++) {
                var _tech = _cur_techs[t];
                _pool.forge += _tech.forge_point_generation(turn_end)[0] + _tech.equipment_maintenance_burden();
            }

            var _initial_heal = _pool.heal;
            var _initial_forge = _pool.forge;

            // Reserve upkeep before allocating scarce local repair capacity.
            var _patients = [];
            var _vehicles = [];
            for (var u = 0; u < _unit_count; u++) {
                var _unit = _cur_units[u];
                if (is_array(_unit)) {
                    var _co = _unit[0];
                    var _slot = _unit[1];
                    var _hp = obj_ini.veh_hp[_co][_slot];
                    if (_hp <= 0) continue;
                    var _role = obj_ini.veh_role[_co][_slot];
                    if (_role == "Land Raider") {
                        forge_veh_maintenance.land_raider += VEHICLE_MAINTENANCE_BIG;
                        _pool.forge -= VEHICLE_MAINTENANCE_BIG;
                    } else if (array_contains(["Rhino", "Predator", "Whirlwind"], _role)) {
                        forge_veh_maintenance.small_vehicles += VEHICLE_MAINTENANCE_SMALL;
                        _pool.forge -= VEHICLE_MAINTENANCE_SMALL;
                    }
                    if (_hp < 100) array_push(_vehicles, {co:_co, idx:_slot, rank:_hp, slot:u});
                } else if (is_struct(_unit)) {
                    _pool.forge -= _unit.equipment_maintenance_burden();
                    if (_unit.hp() <= 0) {
                        // Preserve the game's emergency bionics for incapacitated survivors.
                        if (turn_end && !_unit.is_dreadnought()) {
                            while (_unit.hp() <= 0 && _unit.bionics < 10) {
                                if (!_unit.add_bionics()) break;
                                _implants = max(0, _implants - 1);
                            }
                        }
                    } else if (_unit.hp() < _unit.max_health() || _unit.recovery_sessions > 0) {
                        array_push(_patients, specialist_patient(_unit, u, _orders.medical));
                    }
                }
            }
            _pool.implants = _implants;
            var _before_repairs = _pool.forge;
            _patients = specialist_triage(_patients);
            for (var j = 0; j < array_length(_patients); j++) {
                specialist_treat(_patients[j].unit, _pool, service_report, turn_end);
            }
            _implants = _pool.implants;
            apothecary_points_used += _initial_heal - _pool.heal;
            // One spare AP covers one existing batch. Screening uses the remainder.
            var _cover = min(_watch_slots, floor(_pool.heal));
            _pool.heal -= _cover;
            _watch_slots -= _cover;
            service_report.watched += _cover;
            _vehicles = specialist_triage(_vehicles);
            for (var j = 0; j < array_length(_vehicles); j++) {
                specialist_repair(_vehicles[j], _pool, service_report, _orders.workshop, turn_end);
            }
            forge_veh_maintenance.repairs += _before_repairs - _pool.forge;

            // Record Stats
            var _stats = {
                heal_points: _initial_heal,
                forge_points: _initial_forge,
                heal_points_use: _initial_heal - _pool.heal,
                forge_points_use: _initial_forge - _pool.forge,
            };

            if (_star_inst != pointer_null) {
                point_breakdown.systems[$ _star_inst.name][_p] = _stats;

                // Planet specific logic (Orbit is 0, planets are one-based)
                if (turn_end && _p > 0 && array_length(_star_inst.p_feature[_p]) > 0) {
                    var _planet_data = _star_inst.get_planet_data(_p);
                    _planet_data.recover_starship(_cur_techs);
                    _planet_data.planet_training(_pool.heal);
                }
            } else if (_p == 0 && string_pos("ref instance", _cur_loc) > 0) {
                _handle_instance_point_recording(_cur_loc, _stats);
            }
        }
    }
}
