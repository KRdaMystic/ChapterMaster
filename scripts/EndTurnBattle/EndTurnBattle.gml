enum eBATTLE_TYPES {
	FLEET,
	GROUNDFORCES
}

function EndTurnBattle(_data) constructor{
	battle_type = eBATTLE_TYPES.GROUNDFORCES;
	location = "";
	opponent = eFACTION.NONE;
	object = noone;
	pobject = noone;
	special = "";
	planet = 0;
	move_data_to_current_scope(_data);
    purge_targets = [];

	if (location == "" && instance_exists(object)){
		location = object.name;
	}

	static flee_fleet_engagement = function(){
        // Run like hell, space
        with (obj_fleet_select) {
            instance_destroy();
        }
        pobject.alarm[3] = 1;
        var _pop = instance_create(0, 0, obj_popup);
        _pop.type = ePOPUP_TYPE.FLEET_MOVE;
        obj_controller.force_scroll = 1;		
	}

	static start_fleet_engagement = function(){
        // Fight fight fight, space
        var _battle_fleet = pobject;
        if (_battle_fleet.capital_number + _battle_fleet.frigate_number + _battle_fleet.escort_number <= 0) {
            obj_turn_end.alarm[4] = 1;
            exit;
        }

        if (array_length(battle_data.enemy_fleets) + array_length(battle_data.allied_fleets) <= 0) {
            obj_turn_end.alarm[4] = 1;
            exit;
        }

        obj_controller.cooldown = 20;
        instance_activate_all();

        // Start battle here

        obj_turn_end.combating = 1;

        var _battle_instance = instance_create(0, 0, obj_fleet);

        var _map_i = 0;
        for (var i = 0; i < array_length(battle_data.enemy_fleets); i++){
        	var _fleet = battle_data.enemy_fleets[i];
        	_map_i = i + 1;
        	_battle_instance.enemy[_map_i] = _fleet.owner;
        	_battle_instance.enemy_status[_map_i] = -1;
	        _battle_instance.en_capital[_map_i] = _fleet.capitals;
	        _battle_instance.en_frigate[_map_i] = _fleet.frigates;
	        _battle_instance.en_escort[_map_i] = _fleet.escorts;
        }

        for (var i = 0; i < array_length(battle_data.allied_fleets); i++){
        	var _fleet = battle_data.allied_fleets[i];
        	_map_i++;
        	_battle_instance.enemy[_map_i] = _fleet.owner;
        	_battle_instance.enemy_status[_map_i] = 1;
	        _battle_instance.en_capital[_map_i] = _fleet.capitals;
	        _battle_instance.en_frigate[_map_i] = _fleet.frigates;
	        _battle_instance.en_escort[_map_i] = _fleet.escorts;
        }

        if (special == "CHAOS") {
            _battle_instance.chaos_exp = 1;
        }
        if (special == "BLOOD") {
            _battle_instance.chaos_exp = 2;
        }

        instance_activate_all();
        _battle_instance.star_name = location;
        _battle_instance.player_lasers = fortress_lasers(object);

        add_fleet_ships_to_combat(pobject, _battle_instance);

        instance_deactivate_all_safe();
        instance_activate_object(_battle_instance);		
	}

	static start_ground_battle = function(stance){
        obj_controller.cooldown = 8;

        // Start battle here
        obj_turn_end.combating = 1;

        instance_deactivate_all_safe();
        instance_activate_object(object);

        instance_create(0, 0, obj_ncombat);
        obj_ncombat.enemy = opponent;
        obj_ncombat.battle_object = object;
        obj_ncombat.battle_loc = location;
        obj_ncombat.battle_id = planet;
        obj_ncombat.gate_support = special == "" && strike_support(object, planet, opponent);
        obj_ncombat.end_turn_battle_queue = true;

        var _enemy = obj_ncombat.enemy;

        var _planet_data = new PlanetData(planet, object);
        if (_planet_data.current_owner == _enemy) obj_ncombat.field_fort = _planet_data.fortification_level;
        if (stance == "offensive") {
            obj_ncombat.formation_set = 1;
        } else if (stance == "defensive") {
            obj_ncombat.formation_set = 2;
        }

        var _allow_fortifications = false;
        var _fort_factions = [
            eFACTION.PLAYER,
            eFACTION.TYRANIDS,
            eFACTION.ORK,
        ];
        _allow_fortifications = array_contains(_fort_factions, _planet_data.current_owner);

        if (!_allow_fortifications) {
            var owner_fac_status;
            _allow_fortifications = _planet_data.owner_status() != "War";
        }

        if (_allow_fortifications) {
            obj_ncombat.fortified = _planet_data.fortification_level;
        }

        if (obj_ncombat.enemy == eFACTION.NECRONS) {
            obj_ncombat.fortified = 0;
        }

        if (is_struct(special)) {
            var _spec_data = special;
            obj_ncombat.battle_special = _spec_data.special_id;
            obj_ncombat.special_feature = _spec_data.special_feature;
            if (struct_exists(_spec_data, "battle_enemy_data")) {
                obj_ncombat.battle_enemy_data = _spec_data.battle_enemy_data;
            }
        } else {
            obj_ncombat.battle_special = special;
        }
        obj_ncombat.battle_climate = _planet_data.planet_type;

        if (_enemy == eFACTION.IMPERIUM) {
            obj_ncombat.threat = min(1000000, _planet_data.guardsmen);
        } else if (obj_ncombat.enemy <= eFACTION.NECRONS && _enemy >= eFACTION.ELDAR) {
            obj_ncombat.threat = _planet_data.planet_forces[_enemy];
        }

        if (special == "" && _enemy == eFACTION.CHAOS && strike_host(object,planet)) {
            obj_ncombat.gate_host = true;
            obj_ncombat.threat = object.p_demons[planet];
        }
        var _roster = new Roster();
        _roster.roster_location = location;
        _roster.roster_planet = planet;
        _roster.determine_full_roster();
        _roster.only_locals();
        _roster.update_roster();
        if (array_length(_roster.selected_units)) {
            setup_battle_formations();
            _roster.add_to_battle();
        }
        delete _roster;
        instance_deactivate_object(object);
	}
	static prep_battle = function(){
		var _battle_data = {skip_battle: false, manual_reason: ""};
		var _battle_star = object;
        if (!instance_exists(_battle_star) || (battle_type == eBATTLE_TYPES.FLEET && !instance_exists(pobject))) {
            _battle_data.skip_battle = true;
            return _battle_data;
        }

		_battle_data.star_x = _battle_star.x;
		_battle_data.star_y = _battle_star.y;
		obj_controller.x = _battle_data.star_x;
		obj_controller.y = _battle_data.star_y;

		if (battle_type == eBATTLE_TYPES.FLEET) {
			_battle_data.player_fleet_count = {
                capitals : round(pobject.capital_number),
                frigates : round(pobject.frigate_number),
                escorts : round(pobject.escort_number),			
			}
			_battle_data.player_fleet_health = {
                capitals : round(pobject.capital_health),
                frigates : round(pobject.frigate_health),
                escorts : round(pobject.escort_health),				
			}
			// Fleet battle - collect enemy fleet data
			_battle_data.enemy_fleets = [];
			_battle_data.allied_fleets = [];

			for (var _e = 2; _e <= 11; _e++) {
				if (_e == 11) {
					_e = 13;
				}
				if (_battle_star.present_fleet[_e] > 0) {
					// Store lookup values on self so they're accessible inside `with`
					var _star_id = _battle_star.id;
					var _cap_total = 0;
					var _fri_total = 0;
					var _esc_total = 0;

					with (obj_en_fleet) {
						if ((orbiting == _star_id) && (owner == _e)) {
							_cap_total += round(capital_number);
							_fri_total += round(frigate_number);
							_esc_total += round(escort_number);
						}
					}

					var _fleet_entry = {
						owner: _e,
						capitals: _cap_total,
						frigates: _fri_total,
						escorts: _esc_total,
					};
					if (obj_controller.faction_status[_e] == "War" || _e == eFACTION.TYRANIDS || _e == eFACTION.NECRONS){
						array_push(_battle_data.enemy_fleets, _fleet_entry);
					} else {
						array_push(_battle_data.allied_fleets, _fleet_entry);
					}

				}
			}
		} else if (battle_type == eBATTLE_TYPES.GROUNDFORCES && planet > 0) {
			// Ground battle - collect ground forces data
			var _forces = scr_count_forces(location, planet, true, true);
			_battle_data.marines = _forces[0];
			_battle_data.vehicles = _forces[1];

			_battle_data.skip_battle = ((_battle_data.marines + _battle_data.vehicles) <= 0);

			_battle_data.fortification = "";

			var _owner = object.p_owner[planet];
			if ((_owner == 1) || (_owner == 2) || (_owner == 3)) {
				var _array_string = [
					"",
					"Minimally",
					"Lightly",
					"Moderately",
					"Highly",
					"Extremely",
					"Maximally",
				];
				var _fort_level = object.p_fortified[planet];
				_battle_data.fortification = _array_string[clamp(_fort_level, 1, 6)];
			}

			var _enemy_forces = 0;
			if (opponent == eFACTION.ORK) {
				_enemy_forces = object.p_orks[planet];
			} else if (opponent == eFACTION.TAU) {
				_enemy_forces = object.p_tau[planet];
			} else if (opponent == eFACTION.TYRANIDS) {
				_enemy_forces = object.p_tyranids[planet];
			} else if (opponent == eFACTION.CHAOS) {
				_enemy_forces = strike_host(object,planet) ? object.p_demons[planet] : object.p_chaos[planet];
			} else if (opponent == eFACTION.HERETICS) {
				_enemy_forces = object.p_traitors[planet];
			} else if (opponent == eFACTION.NECRONS) {
				_enemy_forces = object.p_necrons[planet];
			}

			if (_enemy_forces == 0) {
				LOGGER.debug("error : enemy forces for battle 0");
			}
			_battle_data.enemy_strength = global.force_strength_descriptions[clamp(_enemy_forces, 1, 6)];
		}

        // Capture actual opponents before either combat path changes their forces.
        if (!_battle_data.skip_battle && special == "" && instance_exists(pobject)) {
            fleet_ensure_command_state(pobject);
            if (pobject.op_order == "Purge enemies" && pobject.op_system == object.name
                && pobject.command_uid != "" && pobject.recall_order == "") {
                if (battle_type == eBATTLE_TYPES.FLEET) {
                    for (var _j = 0; _j < array_length(_battle_data.enemy_fleets); _j++) {
                        var _foe = _battle_data.enemy_fleets[_j];
                        if (_foe.capitals + _foe.frigates + _foe.escorts > 0) array_push(purge_targets, _foe.owner);
                    }
                } else if (detachment_ordered_landing(pobject, self) && _enemy_forces > 0) {
                    array_push(purge_targets, opponent);
                }
            }
        }
        if (special != "") _battle_data.manual_reason = "Scripted encounter";
        // Both turn-end alarm loops consume resolved encounters via skip_battle.
        if (!_battle_data.skip_battle && special == "" && detachment_resolve_battle(self, _battle_data)) {
            _battle_data.skip_battle = true;
            return _battle_data;
        }
		battle_data = _battle_data;

		buttons = {};
		if (battle_type == eBATTLE_TYPES.FLEET){
			buttons.retreat = new UnitButtonObject({
				label : "Retreat",
				style : "pixel",
				text_scale : 1.1,
				x1 : 535 + 132,
				y1 : 200 + 354
			});
			buttons.fight = new UnitButtonObject({
				label : "Fight",
				style : "pixel",
				text_scale : 1.1,
				x1 : 535 + 272,
				y1 : 200 + 354
			});
		} else {
			buttons.offence = new UnitButtonObject({
				label : "Offensive",
				style : "pixel",
				text_scale : 1.1,
				x1 : 535 + 132,
				y1 : 200 + 354
			});
			buttons.defence = new UnitButtonObject({
				label : "Defensive",
				style : "pixel",
				text_scale : 1.1,
				x1 : 535 + 272,
				y1 : 200 + 354
			});			
		}
		return _battle_data;
	}

	static draw_fleet_selector = function(){
	    var xxx = 535;
	    var yyy = 200;	
	    draw_set_font(fnt_40k_14b);
        draw_set_halign(fa_left);

        draw_text(xxx + 12, yyy + 237, "Enemy Fleets:");
        draw_text(xxx + 332, yyy + 237, "Allied Fleets:");

        var _types = ["capitals", "frigates", "escorts"];
        var _type_names = ["Battleship", "Frigate", "Escort"];
        var _p_fleet_y = 118;
        for (var i = 0; i < array_length(_types); i++){
        	var _type = _types[i];
	        if (battle_data.player_fleet_count[$ _type] > 0) {
	        	var _count = battle_data.player_fleet_count[$ _type];
	        	var _percentage = battle_data.player_fleet_health[$ _type];
	            draw_text(xxx + 310, yyy + _p_fleet_y + (20 * i),  $"{_count} {_type_names[i]} ({_percentage}% HP)");
	        }        	
        }

        draw_set_halign(fa_center);

        var _en_fleet_x = xxx + 12;
        var _text_offset = 32;
        for (var i = 0; i < array_length(battle_data.enemy_fleets); i++){
        	var _fleet = battle_data.enemy_fleets[i];
        	var _cur_fleet_x = _en_fleet_x + (110 * i)
        	scr_image("ui/force", _fleet.owner,  _cur_fleet_x, yyy + 237, 64, 64);
        	var _ships_string = "";
        	for (var e = 0; e < array_length(_types); e++){
        		var _num = _fleet[$ _types[e]];
        		if (_num > 0){
        			_ships_string +=  $"{_num} {string_plural(_type_names[e], _num)}\n";
        		}
        	}
            draw_text_transformed(_cur_fleet_x + _text_offset, yyy + 286, _ships_string, 0.7, 1, 0);
            draw_set_halign(fa_center);
            draw_set_font(fnt_40k_14b);
        }

        var _al_fleet_x = xxx + 342;
        var _text_offset = 32;
        for (var i = 0; i < array_length(battle_data.allied_fleets); i++){
        	var _fleet = battle_data.allied_fleets[i];
        	var _cur_fleet_x = _al_fleet_x + (110 * i)
        	scr_image("ui/force", _fleet.owner,  _cur_fleet_x, yyy + 237, 64, 64);
        	var _ships_string = "";
        	for (var e = 0; e < array_length(_types); e++){
        		var _num = _fleet[$ _types[e]];
        		if (_num > 0){
        			_ships_string +=  $"{_num} {string_plural(_type_names[e], _num)}\n";
        		}
        	}
            draw_text_transformed(_cur_fleet_x + _text_offset, yyy + 286, _ships_string, 0.7, 1, 0);
            draw_set_halign(fa_center);
            draw_set_font(fnt_40k_14b);
        }

        if (buttons.retreat.draw()){
        	flee_fleet_engagement();
        }

        if (buttons.fight.draw()){
        	start_fleet_engagement();
        }
	}

	static draw_selector = function(){
	    var xxx = 535;
	    var yyy = 200;

	    draw_sprite(spr_purge_panel, 0, xxx, yyy);

	    if (battle_type == eBATTLE_TYPES.GROUNDFORCES) {
	        scr_image("attacked", 0, xxx + 12, yyy + 54, 254, 174);
	    }
	    else {
	        scr_image("attacked", 1, xxx + 12, yyy + 54, 254, 174);
	    }
	    draw_set_font(fnt_40k_14);
	    draw_set_halign(fa_left);
	    draw_set_color(c_gray);
	    draw_text(xxx + 8, yyy + 13, $"{obj_turn_end.current_battle}/{array_length(obj_turn_end.battles)}");

	    draw_set_halign(fa_center);
	    draw_set_font(fnt_40k_30b);

	    if (battle_type == eBATTLE_TYPES.GROUNDFORCES) {
	        draw_text_transformed(xxx + 265, yyy + 11, $"Forces Attacked! ({location} " + scr_roman(planet) + ")", 0.7, 0.7, 0);
	    }else {
	        draw_text_transformed(xxx + 265, yyy + 11, $"Fleet Attacked! ({location} System)", 0.7, 0.7, 0);
	    }

	    scr_image("ui/force", 1, xxx + 346, yyy + 54, 64, 64);

	    draw_set_font(fnt_40k_14);
	    draw_set_halign(fa_left);

	    if (battle_type == eBATTLE_TYPES.FLEET) {
	    	draw_fleet_selector();
	    }

	    else {
	        if (opponent <= 20) {
	            draw_text(xxx + 310, yyy + 118, $"{battle_data.marines} Marines");
	            draw_text(xxx + 310, yyy + 138, $"{battle_data.vehicles}  Vehicles");
	            if (battle_data.fortification != "") {
	                draw_text(xxx + 310, yyy + 158, $"{battle_data.fortification} Fortified");
	            } // Not / Barely / Lightly / Moderately / Highly / Maximally
	        }

	        draw_set_font(fnt_40k_14b);
	        draw_set_halign(fa_left);

	        draw_text(xxx + 12, yyy + 237, "Enemy Factions:");
	        draw_text(xxx + 332, yyy + 237, "Allies:");

	        draw_set_halign(fa_center);
	        scr_image("ui/force", opponent, xxx + 12, yyy + 257, 64, 64);
	        draw_text_transformed(xxx + 44, yyy + 316, battle_data.enemy_strength, 0.75, 1, 0);
	        draw_set_halign(fa_center);
	        draw_set_font(fnt_40k_14b);

	        if (battle_data.manual_reason != "") {
                draw_text_transformed(xxx + 265, yyy + 195, "Manual combat - " + battle_data.manual_reason, 0.8, 0.8, 0);
            }
            var _offensive = buttons.offence.draw();
        	var _defensive = buttons.defence.draw();
        	if (_defensive || _offensive){
        		if (_defensive){
        			start_ground_battle("defensive")
        		} else {
        			start_ground_battle("offensive")
        		}
        	}
	    }		
	}
}

// Use the persisted ship UID: ship array indices shift when a ship sinks.
function detachment_landed_from(_unit, _fleet) {
    if (!struct_exists(_unit, "last_ship") || !is_struct(_unit.last_ship) || _unit.last_ship.uid == "") return false;
    var _index = array_get_index(obj_ini.ship_uid, _unit.last_ship.uid);
    return _index >= 0 && array_contains(_fleet.full_ship_array(), _index);
}

function detachment_has_landing_party(_fleet) {
    for (var _co = 0; _co <= obj_ini.companies; _co++) {
        for (var i = 0; i < company_length(_co); i++) {
            var _u = fetch_unit([_co, i]);
            if (is_struct(_u) && _u.planet_location > 0 && _u.location_string == _fleet.orbiting.name
                && _u.base_group == "astartes" && detachment_landed_from(_u, _fleet)) return true;
        }
    }
    return false;
}

function detachment_ordered_landing(_fleet, _battle) {
    return instance_exists(_fleet) && _fleet.op_system == _battle.object.name
        && _fleet.op_planet == _battle.planet && array_length(_fleet.op_party) > 0;
}

function detachment_resolve_battle(_battle, _data) {
    var _naval = _battle.battle_type == eBATTLE_TYPES.FLEET;
    var _fleet = _battle.pobject;
    var _star = _battle.object;
    if (!_naval) {
        if (_battle.planet <= 0 || _data.marines <= 0 || (_data.vehicles > 0 && !detachment_ordered_landing(_fleet, _battle))) {
            _data.manual_reason = "Requires a Marine-only landing force";
            return false;
        }
        // Only unassigned sector encounters need a proximity lookup.
        if (_fleet == noone) _fleet = instance_nearest(_star.x, _star.y, obj_p_fleet);
        _data.manual_reason = "No eligible Captain in orbit";
    }
    if (instance_exists(_fleet)) fleet_ensure_command_state(_fleet);
    if (!instance_exists(_fleet) || _fleet.orbiting != _star.id || _fleet.action != ""
        || _fleet.command_uid == "") return false;
    if ((_fleet.auto_battle_mode & (_naval ? 1 : 2)) == 0) {
        _data.manual_reason = "";
        return false;
    }
    if (is_struct(voyage_master_aboard(_fleet))) {
        _data.manual_reason = "Chapter Master present";
        return false;
    }
    var _captain = undefined;
    var _officers = fleet_captains(_fleet);
    for (var i = 0; i < array_length(_officers); i++) {
        if (_officers[i].uid == _fleet.command_uid) _captain = _officers[i];
    }
    if (!is_struct(_captain)) return false;
    if (array_length(_fleet.problems)) {
        _data.manual_reason = "Active fleet event";
        return false;
    }
    if (_naval) return detachment_naval(_fleet, _captain, _star, _data);
    return detachment_ground(_fleet, _captain, _battle, _data);
}

function detachment_log_battle(_fleet, _text) {
    var _entry = "Turn " + string(obj_controller.turn) + " | " + _text;
    if (is_struct(_fleet.deployment)) {
        var _tour = _fleet.deployment;
        if (!struct_exists(_tour, "engagements")) _tour.engagements = [];
        array_push(_tour.engagements, _entry);
    }
    battle_report_add(_fleet.command_title + " | " + _text, obj_controller.turn, obj_ini.sector_handler.date());
}

function detachment_leadership(_captain) {
    return 1 + clamp(_captain.experience / 1000, 0, 0.15)
        + (_captain.has_trait(["cunning", "natural_leader"]) ? 0.08 : 0);
}

// Resolve up to four simultaneous volleys. Class weights are in escort equivalents.
function detachment_naval(_fleet, _captain, _star, _data) {
    if (array_length(_data.allied_fleets) || !array_length(_data.enemy_fleets)) return false;
    var _ships = _fleet.full_ship_array();
    if (!array_length(_ships)) return false;
    var _weights = [];
    for (var i = 0; i < array_length(_ships); i++) {
        var _sid = _ships[i];
        if (_sid < 0 || obj_ini.ship_hp[_sid] <= 0 || obj_ini.ship_maxhp[_sid] <= 0) return false;
        array_push(_weights, array_contains(_fleet.capital_num, _sid) ? 5 : (array_contains(_fleet.frigate_num, _sid) ? 2 : 1));
    }
    var _foes = [];
    var _targets = [];
    for (var i = 0; i < instance_number(obj_en_fleet); i++) {
        var _foe = instance_find(obj_en_fleet, i);
        if (_foe.orbiting != _star.id) continue;
        var _enemy = false;
        for (var j = 0; j < array_length(_data.enemy_fleets); j++) {
            if (_data.enemy_fleets[j].owner == _foe.owner) _enemy = true;
        }
        if (!_enemy || _foe.action != "" || array_length(_foe.problems) || struct_names_count(_foe.cargo_data) > 0) return false;
        array_push(_foes, _foe);
        for (var j = 0; j < _foe.capital_number; j++) array_push(_targets, {fleet: _foe, weight: 5, hull: 5, suppression: 0});
        for (var j = 0; j < _foe.frigate_number; j++) array_push(_targets, {fleet: _foe, weight: 2, hull: 2, suppression: 0});
        for (var j = 0; j < _foe.escort_number; j++) array_push(_targets, {fleet: _foe, weight: 1, hull: 1, suppression: 0});
    }
    if (!array_length(_targets)) return false;
    _targets = array_shuffle(_targets);
    var _total = array_length(_targets);
    var _lasers = fortress_lasers(_star);
    var _lead = detachment_leadership(_captain);
    var _lost = [];
    var _damage = 0;
    var _state = detachment_hull_state(_fleet, _captain, _ships);
    var _max_held = _state.held;
    var _raids = detachment_boarding_phase(_fleet, _captain, _ships, _state, _targets);
    for (var i = array_length(_targets) - 1; i >= 0; i--) {
        if (_targets[i].hull > 0) continue;
        detachment_remove_enemy_ship(_targets[i]);
        array_delete(_targets, i, 1);
    }
    var _boarded_kills = _total - array_length(_targets);
    repeat (4) {
        var _power = 0;
        var _opposition = 0;
        for (var j = 0; j < array_length(_targets); j++) _opposition += _targets[j].hull * (1 - _targets[j].suppression);
        for (var j = 0; j < array_length(_ships); j++) {
            var _s = _ships[j];
            if (_state.held > 0 && _state.reserve[j]) continue;
            _power += _weights[j] * obj_ini.ship_hp[_s] / obj_ini.ship_maxhp[_s];
        }
        if (_opposition <= 0 || _power <= 0) break;
        _max_held = max(_max_held, _state.held);
        var _outgoing = _power * _lead * random_range(0.26, 0.52);
        _outgoing += min(2, _lasers / 16);
        var _incoming = _opposition * random_range(0.18, 0.38) / _lead;
        while (_outgoing > 0 && array_length(_targets)) {
            var _target = _targets[array_length(_targets) - 1];
            var _hit = min(_outgoing, _target.hull);
            _target.hull -= _hit;
            _outgoing -= _hit;
            if (_target.hull <= 0) {
                detachment_remove_enemy_ship(_target);
                array_pop(_targets);
            }
        }
        var _start = irandom(array_length(_ships) - 1);
        for (var j = 0; j < array_length(_ships) && _incoming > 0; j++) {
            var _slot = (_start + j) % array_length(_ships);
            var _s = _ships[_slot];
            if (_state.held > 0 && _state.reserve[_slot]) continue;
            if (obj_ini.ship_hp[_s] <= 0) continue;
            var _scale = obj_ini.ship_maxhp[_s] / _weights[_slot];
            var _hit = min(obj_ini.ship_hp[_s], ceil(_incoming * _scale));
            obj_ini.ship_hp[_s] -= _hit;
            _damage += _hit;
            _incoming -= _hit / _scale;
            if (obj_ini.ship_hp[_s] <= 0) array_push(_lost, _s);
        }
        _state = detachment_hull_state(_fleet, _captain, _ships);
        if (_state.withdraw) break;
    }
    for (var i = 0; i < array_length(_foes); i++) {
        var _foe = _foes[i];
        if (_foe.capital_number + _foe.frigate_number + _foe.escort_number <= 0) instance_destroy(_foe);
    }
    var _wiped = array_length(_lost) == array_length(_ships);
    var _result = _wiped ? "Fleet lost" : (array_length(_targets) ? "Contested" : "Victory");
    detachment_log_battle(_fleet, "Naval | " + _star.name + " | " + _result
        + (_lasers > 0 ? ". Fortress lasers: " + string(_lasers) : "")
        + ". Enemy ships sunk: " + string(_total - array_length(_targets))
        + ". Ships lost: " + string(array_length(_lost)) + ". Hull damage: " + string(_damage)
        + ". Peak reserves: " + string(_max_held) + ". Fleet hull: " + string(round(_state.percent)) + "%");
    if (_raids.sent > 0) {
        var _detail = "Boarding | " + _star.name + " | Teams: " + string(_raids.parties)
            + ". Sent: " + string(_raids.sent) + " (" + string(_raids.picked) + " Captain picks). Hits: " + string(_raids.hits)
            + ". Sunk: " + string(_boarded_kills) + ". Killed: " + string(_raids.dead) + ". Wounded: " + string(_raids.wounded);
        if (struct_exists(_raids, "litany")) _detail += ". Boarding litany.";
        if (_raids.saved) _detail += ". Stabilised: " + string(_raids.saved);
        if (_raids.bombs) _detail += ". Bombs used: " + string(_raids.bombs);
        if (_raids.bridge) _detail += ". Bridge hits: " + string(_raids.bridge);
        detachment_log_battle(_fleet, _detail);
    }
    // Remove high indices first so later ship references stay valid.
    array_sort(_lost, false);
    for (var i = 0; i < array_length(_lost); i++) scr_kill_ship(_lost[i]);
    if (_wiped) {
        fleet_revoke(_fleet, "Fleet destroyed");
        instance_destroy(_fleet);
    } else if (_fleet.recall_order == "") {
        if (_state.withdraw) {
            detachment_recall(_fleet, "Home", "Hull damage");
        } else if (_fleet.hull_policy == 2 && (array_length(_targets) || array_length(_lost))) {
            detachment_recall(_fleet, "Home", "Naval losses or unresolved engagement");
        }
    }
    return true;
}

// Simulation only. Build a fresh manifest for each participating ship.
// Never toggle is_boarder, change jobs or move Marines between ships.
function detachment_boarding_party(_ship, _policy, _guardian) {
    var _pool = [];
    for (var _co = 0; _co <= obj_ini.companies; _co++) {
        for (var i = 0; i < company_length(_co); i++) {
            var _u = fetch_unit([_co, i]);
            if (!is_struct(_u) || _u.ship_location != _ship || _u.planet_location > 0
                || _u.base_group != "astartes" || _u.allegiance != global.chapter_name) continue;
            if (_policy == 1 && !_u.is_boarder) continue;
            if (_u.has_role(eROLE.CHAPTERMASTER) || _u.has_role(eROLE.CAPTAIN) || _u.has_role(eROLE.DREADNOUGHT)
                || _u.in_jail() || !_u.controllable() || _u.job != "none" || _u.assignment() != "none") continue;
            var _hp = _u.hp_portion();
            if (_hp < (_guardian ? 0.8 : 0.6)) continue;
            var _skill = clamp(_u.experience / 20, 0, 12) + clamp((_u.weapon_skill - 40) / 5, -6, 10);
            if (_u.has_role(eROLE.ASSAULT) || _u.has_role(eROLE.TERMINATOR)) _skill += 5;
            var _weapons = [_u.get_weapon_one_data(), _u.get_weapon_two_data()];
            for (var j = 0; j < 2; j++) {
                var _gun = _weapons[j];
                if (!is_struct(_gun)) continue;
                if (_gun.has_tag("boarding 3")) _skill += 6;
                else if (_gun.has_tag("boarding 2")) _skill += 4;
                else if (_gun.has_tag("boarding 1")) _skill += 2;
            }
            var _medic = _u.IsSpecialist(SPECIALISTS_APOTHECARIES) && _u.gear() == "Narthecium";
            var _priority = (_u.is_boarder ? 1000 : 0) + _skill + 12 * _hp + (_medic ? 15 : 0);
            array_push(_pool, {unit: _u, priority: _priority, skill: _skill, medic: _medic, injury: 0});
        }
    }
    array_sort(_pool, function(_a, _b) { return sign(_b.priority - _a.priority); });
    if (array_length(_pool) > 20) array_resize(_pool, 20);
    return _pool;
}

function detachment_boarding_target(_targets) {
    var _best = -1;
    var _score = -1;
    for (var i = 0; i < array_length(_targets); i++) {
        var _t = _targets[i];
        if (_t.weight == 1 || _t.hull <= 0 || _t.suppression >= 0.75) continue;
        var _orders = obj_controller.command_set;
        if (!_orders[20] && !_orders[21] && !_orders[22]) return -1;
        // The two manual target filters are optional in delegated battles.
        if ((_orders[25] || _orders[26]) && !(_t.weight == 5 ? _orders[25] : _orders[26])) continue;
        var _priority = _t.weight + (1 - _t.hull / _t.weight);
        if (_priority > _score) {
            _best = i;
            _score = _priority;
        }
    }
    return _best;
}

function detachment_boarding_raid(_team, _t, _lead, _report) {
    var _fac = _t.fleet.owner;
    var _alien = _fac == eFACTION.TYRANIDS || _fac == eFACTION.NECRONS;
    var _bridge = !_alien && obj_controller.command_set[22];
    var _plasma = obj_controller.command_set[21];
    var _resistance = _fac == eFACTION.TYRANIDS ? 30 : (_fac == eFACTION.CHAOS ? 20 : 10);
    var _base = 50 + 40 * (_lead - 1) - _resistance + 20 * (1 - _t.hull / _t.weight);
    if (scr_has_adv("Boarders")) _base += 7;
    if (scr_has_adv("Assault Doctrine")) _base += 3;
    if (scr_has_adv("Lightning Warriors")) _base += 3;
    var _medics = 0;
    var _hits = 0;
    var _damage = 0;
    var _squads = [];
    _report.parties++;
    for (var k = 0; k < array_length(_team); k++) {
        if (!chapel_priest(_team[k].unit)) continue;
        _base += 5;
        _report.litany = true;
        break;
    }
    for (var i = 0; i < array_length(_team); i++) {
        var _m = _team[i];
        var _u = _m.unit;
        _report.sent++;
        if (!_u.is_boarder) _report.picked++;
        var _faith = chapel_state(_u);
        var _odds = (_faith.resolve + _faith.discipline - 120) / 20 + _base + _m.skill - (1 - _u.hp_portion()) * 25;
        if (_u.squad != "none") {
            var _sq = fetch_squad(_u.squad);
            if (is_struct(_sq)) {
                _odds += squad_cohesion_bonus(_sq);
                if (!array_contains(_squads, _sq)) array_push(_squads, _sq);
            }
        }
        if (random(100) < clamp(_odds, 5, 95)) {
            _hits++;
            if (_bridge) {
                // A seized bridge suppresses guns for this engagement only.
                _t.suppression = min(0.75, _t.suppression + 0.16 / _t.weight);
            } else {
                _damage += 0.075;
                if (_plasma && _damage < _t.hull && _u.gear() == "Plasma Bomb" && random(1) < 0.4) {
                    _u.update_gear("", false, false);
                    _damage += 1.25;
                    _report.bombs++;
                }
            }
        } else if (random(1) < 0.16 + _resistance / 200) {
            var _armour = clamp(_u.armour_calc() / 200, 0, 0.4);
            _m.injury = ceil(_u.max_health() * random_range(0.2, 1.35) * (1 - _armour));
        }
        if (_m.medic && _m.injury < _u.hp()) _medics++;
    }
    _report.hits += _hits;
    if (_bridge) _report.bridge += _hits;
    _t.hull = max(0, _t.hull - _damage);
    var _won = _hits * 2 >= array_length(_team);
    for (var i = 0; i < array_length(_squads); i++) {
        squad_cohesion_change(_squads[i], _won ? 1 : -1, _won ? "Boarding raid succeeded." : "Boarding raid repulsed.");
    }
    // Resolve wounds before ship destruction. The normal death path compacts
    // the company and logs deaths aboard. Keep references rather than indices.
    for (var i = 0; i < array_length(_team); i++) {
        var _m = _team[i];
        var _u = _m.unit;
        if (_m.injury >= _u.hp() && _medics > 0) {
            _m.injury = _u.hp() - 1;
            _medics--;
            _report.saved++;
        }
        if (_m.injury >= _u.hp()) {
            var _s = _u.ship_location;
            obj_ini.ship_carrying[_s] = max(0, obj_ini.ship_carrying[_s] - _u.get_unit_size());
            _u.kill(false, true);
            _report.dead++;
        } else {
            if (_m.injury > 0) {
                _u.add_or_sub_health(-_m.injury);
                specialist_wound(_u);
                _report.wounded++;
            }
            chapel_change(chapel_state(_u), _won ? 3 : -4, 2, _won ? 1 : -1);
            _u.add_exp(_won ? 2 : 1);
        }
    }
}

function detachment_boarding_phase(_fleet, _captain, _ships, _state, _targets) {
    var _report = {parties: 0, sent: 0, picked: 0, hits: 0, dead: 0, wounded: 0, saved: 0, bombs: 0, bridge: 0};
    if (_fleet.boarding_policy == 2 || _state.withdraw || _fleet.recall_order != "") return _report;
    for (var i = 0; i < array_length(_ships); i++) {
        if (_state.held > 0 && _state.reserve[i]) continue;
        var _index = detachment_boarding_target(_targets);
        if (_index < 0) break;
        var _team = detachment_boarding_party(_ships[i], _fleet.boarding_policy, _captain.has_trait("guardian"));
        if (!array_length(_team)) continue;
        detachment_boarding_raid(_team, _targets[_index], detachment_leadership(_captain), _report);
    }
    return _report;
}

function detachment_remove_enemy_ship(_target) {
    if (_target.weight == 5) _target.fleet.capital_number--;
    else if (_target.weight == 2) _target.fleet.frigate_number--;
    else _target.fleet.escort_number--;
}

// Apply once on the transition from a defended Tau world to zero ground strength.
function tau_world_cleared(_world) {
    if (_world.current_owner != eFACTION.TAU) return "";
    if (obj_controller.faction_status[eFACTION.TAU] != "War") {
        scr_audience(eFACTION.TAU,"declare_war",-20,"War",3,2);
        return " | Tau declared war";
    }
    alter_disposition(eFACTION.TAU,-5);
    return " | Tau relations worsened";
}

function detachment_ground(_fleet, _captain, _battle, _data) {
    var _star = _battle.object;
    var _p = _battle.planet;
    var _enemy = _battle.opponent;
    _data.manual_reason = "Special enemy or planetary conditions";
    // Keep battles with diplomatic or special victory conditions interactive.
    if (!array_contains([eFACTION.ORK, eFACTION.TAU, eFACTION.CHAOS, eFACTION.HERETICS,
        eFACTION.TYRANIDS, eFACTION.NECRONS], _enemy)) return false;
    var _ordered = _battle.pobject != noone && detachment_ordered_landing(_fleet, _battle);
    if ((_star.p_demons[_p] > 0 && !strike_host(_star,_p))
        || (!_ordered && planet_feature_bool(_star.p_feature[_p], eP_FEATURES.GENE_STEALER_CULT))) return false;
    var _world = new PlanetData(_p, _star);
    var _host = _enemy == eFACTION.CHAOS && strike_host(_star,_p);
    var _threat = _host ? _star.p_demons[_p] : _world.planet_forces[_enemy];
    if (_threat <= 0) return true; // Already cleared by an earlier encounter.
    if (_threat > 12) return false;
    _data.manual_reason = "Mixed or unavailable landing force";

    var _party = [];
    for (var _co = 0; _co <= obj_ini.companies; _co++) {
        for (var i = 0; i < company_length(_co); i++) {
            var _u = fetch_unit([_co, i]);
            if (!is_struct(_u) || _u.planet_location != _p || _u.location_string != _star.name) continue;
            if (_u.has_role(eROLE.CHAPTERMASTER)) return false;
            // A garrison is not under this Captain's command.
            if (_ordered && !array_contains(_fleet.op_party, _u.uid)) continue;
            if (_u.base_group != "astartes" || _u.allegiance != global.chapter_name
                || _u.hp() <= 0 || _u.in_jail() || _u.job != "none") return false;
            if (!_ordered && !detachment_landed_from(_u, _fleet)) return false;
            array_push(_party, _u);
        }
    }
    if (!array_length(_party) || (!_ordered && array_length(_party) != _data.marines)) return false;
    var _line = [];
    for (var i = 0; i < array_length(_party); i++) {
        _line = ground_assign(_line, _party[i], noone, i);
    }
    var _fort = _world.current_owner <= eFACTION.ECCLESIARCHY ? _world.fortification_level : 0;
    var _contact = strike_command_contact(_star,_p,_enemy);
    var _gate = strike_support(_star,_p,_enemy);
    var _result = ground_campaign(_line, _captain, _threat * (_gate ? 1.15 : 1), _fort, _gate || _enemy == eFACTION.CHAOS);
    var _won = _result.won;
    var _dead = 0;
    var _wounded = 0;
    var _saved = 0;
    var _fallen = [];
    var _medics = 0;
    for (var i = 0; i < array_length(_line); i++) {
        var _team = _line[i];
        for (var j = 0; j < array_length(_team.members); j++) {
            var _m = _team.members[j];
            if (_m.hp > 0 && _m.medic) _medics++;
        }
    }
    ground_bonds(_line, _won);
    for (var i = 0; i < array_length(_line); i++) {
        var _team = _line[i];
        for (var j = 0; j < array_length(_team.members); j++) {
            var _m = _team.members[j];
            var _u = _m.unit;
            if (_m.hp <= 0 && _medics > 0 && _won) {
                _m.hp = 1;
                _medics--;
                _saved++;
            }
            if (_m.hp <= 0) {
                array_push(_fallen, _u);
                _dead++;
            } else {
                if (_m.hp < _u.hp()) {
                    _u.add_or_sub_health(_m.hp - _u.hp());
                    specialist_wound(_u);
                    _wounded++;
                }
                if (_team.fought) _u.add_exp(_won ? 2 : 1);
            }
        }
    }
    // Remove casualties in reverse company / roster order.
    for (var i = array_length(_party) - 1; i >= 0; i--) {
        var _u = _party[i];
        if (!array_contains(_fallen, _u)) continue;
        _star.p_player[_p] = max(0, _star.p_player[_p] - _u.get_unit_size());
        _u.kill(true, true);
    }
    var _response = "";
    var _remaining = _threat;
    if (_won) {
        _remaining = max(0, _threat - (_result.wins == 3 ? 2 : 1));
        if (_host) _star.p_demons[_p] = _remaining;
        else _remaining = _world.edit_forces(_enemy,_remaining);
        obj_controller.requisition += 6 * sqr(min(6, ceil(_threat)));
        if (_enemy == eFACTION.NECRONS && _remaining < 3 && strike_mark(_star,_p,_enemy,_ordered ? _fleet : noone)) {
            _remaining = 0;
            _contact = "Tomb breached / " + strike_command_contact(_star,_p,_enemy);
        }
        if (!_remaining) {
            _star.p_raided[_p] = 1;
            if (_enemy == eFACTION.TAU) _response = tau_world_cleared(_world);
            if (_enemy != eFACTION.NECRONS) strike_mark(_star,_p,_enemy,_ordered ? _fleet : noone);
            if (_enemy == eFACTION.TYRANIDS) {

                if (_world.current_owner == _enemy) _world.return_to_first_owner(true);
            }
        }
    }
    detachment_log_battle(_fleet, "Ground | " + _world.name() + (_won ? " | Victory" : (_result.retreat ? " | Withdrew" : " | Defeat"))
        + _response + (_contact == "" ? "" : " | " + _contact)
        + (_host ? ". Daemonic host: " : ". Enemy strength: ") + string(_threat) + " to " + string(_remaining)
        + ". Killed: " + string(_dead) + ". Wounded: " + string(_wounded) + ". Stabilised: " + string(_saved)
        + ". " + _result.report);
    if (_result.retreat && _fleet.recall_order == "") detachment_recall(_fleet, "Home", "Landing force depleted");
    return true;
}

// Shared battle roster. Keep HP local until resolution, so previewing the map
// and switching to the original battle cannot apply damage twice.
function ground_assign(_line, _u, _column, _slot) {
    var _key = _u.squad;
    var _sq = _key == "none" ? undefined : fetch_squad(_key);
    var _term = array_contains(global.list_terminator_armour, _u.armour());
    var _jump = string_count("Jump Pack", _u.mobility_item()) > 0;
    var _bulk = max(1, _u.get_unit_size());
    var _entry = _term ? "Teleport" : (_jump ? "Deep strike" : "Line");
    // Class preserves the squad identity. Equipment decides who can ride,
    // including attached officers and mixed squads with missing bikes.
    var _bike_squad = is_struct(_sq) && struct_exists(_sq, "class") && is_array(_sq.class) && array_contains(_sq.class, "bike");
    if (_u.mobility_item() == "Bike") _entry = "Bike";
    if (_bulk >= 6) _entry = "Walker";
    var _group = is_struct(_sq) ? string(_key) : "Co " + string(_u.company) + " " + _u.role();
    var _t = undefined;
    for (var i = array_length(_line) - 1; i >= 0; i--) {
        var _test = _line[i];
        if (_test.vehicle || _test.group != _group || _test.entry != _entry || _test.bulk + _bulk > 10) continue;
        _t = _test;
        break;
    }
    if (!is_struct(_t)) {
        _t = {group: _group, squad: _sq, title: is_struct(_sq) ? squad_identity(_sq) : _u.role(),
            entry: _entry, members: [], bulk: 0, vehicle: false, fought: false, reserve: false,
            bond: is_struct(_sq) ? 1 + squad_cohesion_bonus(_sq) / 100 : 1};
        if (_bike_squad && _entry == "Line") _t.title += " (on foot)";
        _t.bike_squad = _bike_squad;
        array_push(_line, _t);
    }
    var _skill = clamp((_u.weapon_skill + _u.ballistic_skill) / 100, 0.5, 1.7);
    // Convert weapon profile range to map sectors. A long gun only adds its
    // own bearer's fire past the effective range of the rest of the team.
    var _reach = clamp(ceil(max(_u.get_weapon_one_data("range"), _u.get_weapon_two_data("range")) / 3.5), 1, 6);
    var _weapon = max(_u.get_weapon_one_data("attack"), _u.get_weapon_two_data("attack"));
    if (_entry == "Bike") {
        var _mounted = gear_weapon_data("weapon", "Twin Linked Bolters");
        if (is_struct(_mounted)) {
            _reach = max(_reach, clamp(ceil(_mounted.range / 3.5), 1, 6));
            _weapon = max(_weapon, _mounted.attack);
        }
    }
    _skill *= clamp(0.75 + _weapon / 600, 0.75, 1.5);
    var _p = chapel_state(_u);
    if (struct_exists(_u, "recovery_sessions") && _u.recovery_sessions > 0) _skill *= 0.90;
    _skill *= 1 + (_p.resolve - 60) / 500 + (_p.discipline - 60) / 800 + (_p.zeal - 45) / 1000;
    var _m = {priest: chapel_priest(_u), reckless: _p.zeal >= 85 && _p.zeal > _p.discipline,
        protector: _p.calling == "Protector", reach: _reach, unit: _u, column: _column, slot: _slot, hp: _u.hp(), start: _u.hp(), maxhp: max(1, _u.max_health()),
        strength: _skill * sqrt(_bulk), scout: _u.has_role(eROLE.SCOUT), heavy: _u.has_role(eROLE.DEVASTATOR),
        shock: _u.has_role(eROLE.ASSAULT) || _term || _jump,
        medic: _u.has_role(eROLE.APOTHECARY) || _u.has_role(eROLE.MASTERAPOTHECARY)};
    array_push(_t.members, _m);
    _t.bulk += _bulk;
    return _line;
}

function ground_refresh(_t) {
    _t.power = 0;
    _t.reach = 1;
    _t.alive = 0;
    _t.hp = 0;
    _t.scouts = 0;
    _t.heavy = 0;
    _t.shock = 0;
    _t.preacher = undefined;
    _t.exposure = 1;
    _t.crippled = false;
    _t.fallen = false;
    for (var j = 0; j < array_length(_t.members); j++) {
        var _m = _t.members[j];
        if (_m.hp <= 0) {
            _t.fallen = true;
            continue;
        }
        if (_m.priest) _t.preacher = _m.unit;
        if (_m.reckless) _t.exposure += 0.20 / array_length(_t.members);
        if (_m.protector) _t.exposure -= 0.08 / array_length(_t.members);
        if (_m.hp <= _m.maxhp / 2) _t.crippled = true;
        _t.hp += _m.hp;
        _t.alive++;
        _m.power = _m.strength * clamp(_m.hp / _m.maxhp, 0.15, 1) * _t.bond;
        _t.power += _m.power;
        _t.reach = max(_t.reach, _m.reach);
        if (_m.scout) _t.scouts++;
        if (_m.heavy) _t.heavy++;
        if (_m.shock) _t.shock++;
    }
}

function ground_bonds(_line, _won) {
    var _seen = [];
    for (var i = 0; i < array_length(_line); i++) {
        var _t = _line[i];
        if (_t.vehicle || !_t.fought) continue;
        for (var j = 0; j < array_length(_t.members); j++) {
            var _m = _t.members[j];
            if (_m.hp <= 0) continue;
            var _p = chapel_state(_m.unit);
            chapel_change(_p, _won ? 3 : -6, _won ? 2 : 4, _won ? 1 : -2);
            if (_won && _m.hp < _m.start && _m.hp <= _m.maxhp / 4) {
                _p.honours++;
                if (_p.calling == "") _p.calling = "Stalwart";
                chapel_change(_p, 6, 0, 4);
                chapel_log(_m.unit.name_role() + " held the line despite grievous wounds.", true);
            }
        }
        if (!is_struct(_t.squad) || array_contains(_seen, _t.squad)) continue;
        array_push(_seen, _t.squad);
        squad_cohesion_change(_t.squad, _won ? 2 : -2, _won ? "Held the line together." : "The defence faltered.");
    }
}

function ground_campaign(_line, _captain, _threat, _fort, _warp = false) {
    var _lead = detachment_leadership(_captain);
    var _guard = _captain.has_trait("guardian");
    var _cunning = _captain.has_trait("cunning");
    var _start = 0;
    var _scouts = 0;
    var _riders = 0;
    var _reserve = -1;
    var _score = -100;
    for (var i = 0; i < array_length(_line); i++) {
        var _t = _line[i];
        ground_refresh(_t);
        _start += _t.hp;
        _scouts += _t.scouts;
        if (_t.entry == "Bike") _riders += _t.alive;
        var _rank = _t.shock - _t.heavy - _t.scouts + _t.power * 0.05;
        if (array_length(_line) >= 3 && _rank > _score) {
            _reserve = i;
            _score = _rank;
        }
    }
    if (_reserve >= 0) _line[_reserve].reserve = true;
    var _intel = random(1) < min(0.95, 0.28 + 0.07 * _scouts + min(0.2, 0.03 * _riders) + (_cunning ? 0.25 : 0));
    var _report = _intel ? "Recon found a flank." : "Enemy screened.";
    if (_riders > 0) _report += " Bike recon: " + string(_riders) + ".";
    var _wins = 0;
    var _retreat = false;
    var _phases = ["Opening fire", "Assault", "Consolidation"];
    var _opposition = 4 * _threat + 2 * sqr(_threat);
    for (var _phase = 0; _phase < 3; _phase++) {
        if (_reserve >= 0 && (_phase == 2 || (_phase == 1 && (_wins == 0 || _intel || !_guard)))) {
            _line[_reserve].reserve = false;
            _report += " " + _line[_reserve].title + " committed.";
            _reserve = -1;
        }
        var _power = 0;
        // A reserve or fallen Chaplain cannot lead the line. Only one bonus applies.
        var _prayer = 0;
        var _trust = 0;
        var _loss = false;
        var _hurt = false;
        for (var k = 0; k < array_length(_line); k++) {
            var _team = _line[k];
            if (_team.reserve) continue;
            if (_team.fallen) _loss = true;
            if (_team.crippled) _hurt = true;
            if (!is_struct(_team.preacher)) continue;
            var _sp = chapel_state(_team.preacher);
            _prayer = 1;
            if (_sp.captain != "" && _sp.captain == _captain.uid) _trust = max(_trust, _sp.trust);
        }
        if (_prayer) {
            _prayer = _warp ? 3 : (_loss ? 5 : (_hurt ? 4 : (_phase == 1 ? 2 : (_phase == 2 ? 1 : 6))));
            _report += " " + chapel_litanies()[_prayer] + (_trust ? " (trust " + string(_trust) + ")" : "") + ".";
        }
        var _screen = 0;
        for (var i = 0; i < array_length(_line); i++) {
            var _t = _line[i];
            if (_t.reserve || _t.hp <= 0) continue;
            _t.fought = true;
            var _specialists = _phase == 0 ? _t.heavy : (_phase == 1 ? _t.shock : _t.scouts);
            var _factor = 1 + 0.65 * _specialists / max(1, _t.alive);
            if (_t.entry == "Bike") {
                _screen += _t.alive;
                if (_phase == 1 && _intel) _factor += 0.25;
                if (_phase == 2 && _wins > 0) _factor += 0.3;
            }
            if (_prayer == 1 || _prayer == 5) _factor += 0.12;
            if (_prayer == 2) _factor += _t.shock > 0 || _t.entry == "Bike" ? 0.20 : 0.08;
            if (_prayer == 6) _factor += is_struct(_t.preacher) ? 0.16 : 0.06;
            _power += _t.power * _factor * (1 + 0.01 * _trust);
        }
        _power *= _lead * (1 + 0.05 * _fort) * (_intel ? 1.18 : 1);
        var _odds = _power / (_power + _opposition);
        var _success = _power > 0 && random(1) < _odds;
        if (_success) _wins++;
        _report += " " + _phases[_phase] + (_success ? " held." : " repulsed.");
        if (_screen > 0 && _phase == 1 && _intel) _report += " Bikes flanked.";
        if (_screen > 0 && _phase == 2 && _success && _wins > 1) _report += " Bikes pursued.";
        _opposition *= _success ? 0.76 : 1.12;
        var _left = 0;
        var _mobile = 0;
        for (var i = 0; i < array_length(_line); i++) {
            var _t = _line[i];
            if (!_t.reserve) {
                var _risk = (1 - _odds) * (_success ? 0.14 : 0.34) / _t.bond;
                _risk *= _t.exposure;
                if (_prayer == 3 || _prayer == 4) _risk *= 0.8;
                if (_t.entry == "Bike") _risk *= 0.8;
                else if (!_success) _risk *= 1 - min(0.2, _screen * 0.025);
                for (var j = 0; j < array_length(_t.members); j++) {
                    var _m = _t.members[j];
                    if (_m.hp <= 0 || random(1) >= _risk) continue;
                    _m.hp -= ceil(_m.maxhp * random_range(0.18, _success ? 0.72 : 1.12));
                }
                ground_refresh(_t);
            }
            _left += _t.hp;
            if (_t.entry == "Bike" && !_t.reserve) _mobile += _t.alive;
        }
        if (_left <= _start * (_guard ? 0.65 : 0.4)) {
            if (_mobile > 0) _report += " Bikes covered withdrawal.";
            _report += " Force health " + string(round(100 * _left / max(1, _start))) + "%. Returning home.";
            _retreat = true;
            break;
        }
    }
    return {won: !_retreat && _wins >= 2, wins: _wins, retreat: _retreat, report: _report};
}

// Both manual and simulated engagements finish before the audience phase.
// Only cleanse factions engaged under Purge orders, once their last force is gone.
function detachment_cleanse(_star, _enemy) {
    var _chaos = _enemy == eFACTION.CHAOS || _enemy == eFACTION.HERETICS;
    if (!_chaos && _enemy != eFACTION.TYRANIDS && _enemy != eFACTION.TAU) return false;
    for (var i = 0; i < instance_number(obj_en_fleet); i++) {
        var _foe = instance_find(obj_en_fleet, i);
        if (_foe.orbiting != _star.id || _foe.capital_number + _foe.frigate_number + _foe.escort_number <= 0) continue;
        if (_foe.owner == _enemy || (_chaos && (_foe.owner == eFACTION.CHAOS || _foe.owner == eFACTION.HERETICS))) return false;
    }
    for (var p = 1; p <= _star.planets; p++) {
        if (_chaos && (strike_support(_star,p,_enemy) || planet_feature_bool(_star.p_feature[p],eP_FEATURES.RELIC_VAULT))) return false;
        if (_enemy == eFACTION.TYRANIDS && planet_feature_bool(_star.p_feature[p],eP_FEATURES.SYNAPSE_NEST)) return false;
        if (_enemy == eFACTION.TYRANIDS) {
            if (_star.p_type[p] != "Dead" && (planet_feature_bool(_star.p_feature[p],eP_FEATURES.CAPILLARY_TOWERS)
                || planet_feature_bool(_star.p_feature[p],eP_FEATURES.RECLAMATION_POOLS))) return false;
            var _cult = strike_feature(_star,p,eP_FEATURES.GENE_STEALER_CULT);
            if (is_struct(_cult) && struct_exists(_cult,"strike_due") && _cult.strike_due >= 0) return false;
        }
        if (_chaos && (_star.p_chaos[p] > 0 || _star.p_demons[p] > 0 || _star.p_traitors[p] > 0)) return false;
        if (_enemy == eFACTION.TYRANIDS && _star.p_tyranids[p] > 0) return false;
        if (_enemy == eFACTION.TAU && (_star.p_tau[p] > 0
            || planet_feature_bool(_star.p_feature[p],eP_FEATURES.TAU_COMMAND_POST))) return false;
    }
    for (var p = 1; p <= _star.planets; p++) {
        _star.p_influence[p][_enemy] = 0;
        if (_chaos) {
            _star.p_influence[p][eFACTION.CHAOS] = 0;
            _star.p_influence[p][eFACTION.HERETICS] = 0;
            _star.p_heresy[p] = 0;
            _star.p_heresy_secret[p] = 0;
        } else if (_enemy == eFACTION.TYRANIDS) {
            _star.p_influence[p][eFACTION.GENESTEALER] = 0;
            if (planet_feature_bool(_star.p_feature[p], eP_FEATURES.GENE_STEALER_CULT)) {
                delete_features(_star.p_feature[p], eP_FEATURES.GENE_STEALER_CULT);
            }
        }
    }
    return true;
}

function detachment_finish_purges(_battles) {
    var _done = [];
    for (var i = 0; i < array_length(_battles); i++) {
        var _battle = _battles[i];
        if (!instance_exists(_battle.object) || !struct_exists(_battle, "purge_targets")) continue;
        for (var j = 0; j < array_length(_battle.purge_targets); j++) {
            var _enemy = _battle.purge_targets[j];
            if (_enemy == eFACTION.HERETICS) _enemy = eFACTION.CHAOS;
            var _key = _battle.object.name + "|" + string(_enemy);
            if (array_contains(_done, _key)) continue;
            array_push(_done, _key);
            if (detachment_cleanse(_battle.object, _enemy)) {
                var _label = _enemy == eFACTION.TAU ? "Tau" : (_enemy == eFACTION.CHAOS ? "Chaos" : "Tyranid");
                battle_report_add("Purge | " + _battle.object.name + " | " + _label + " influence eliminated across the system.",
                    obj_controller.turn, obj_ini.sector_handler.date());
            }
        }
        _battle.purge_targets = [];
    }
}
