function fetch_squad(array_id) {
    return obj_ini.squads[$ array_id];
}

function get_squad_ids() {
    return struct_get_names(obj_ini.squads);
}


// A nickname is a squad honour. Keep the type label separate for roster filters.
function squad_identity(_sq) {
    if (struct_exists(_sq, "nickname") && is_string(_sq.nickname) && _sq.nickname != "") return _sq.nickname;
    return _sq.display_name;
}

function squad_name_pool(_lineage) {
    switch (_lineage) {
        case ePROGENITOR.DARK_ANGELS:
            return ["Vesper", "Grail", "Calix", "Vigil", "Absolution", "Censer", "Oathkeeper", "Reliquary", "Votive", "Penitent", "Matins", "Covenant"];
        case ePROGENITOR.WHITE_SCARS:
            return ["Sky Hunter", "Storm Rider", "Swift Arrow", "Steppe Wind", "Thunderhead", "Talon", "Sirocco", "Wind Lance", "Mistral", "Cloudbreaker", "Kestrel", "Tempest"];
        case ePROGENITOR.SPACE_WOLVES:
            return ["Frostfang", "Wintermane", "Stormclaw", "Icewalker", "Fen Howl", "Grimjaw", "Snowblind", "Runeclaw", "Longwinter", "Wolfheart", "Frostwake", "Skyfang"];
        case ePROGENITOR.IMPERIAL_FISTS:
            return ["Bulwark", "Citadel", "Rampart", "Redoubt", "Gatekeeper", "Palisade", "Bastion", "Keystone", "Vanguard", "Battlement", "Breach", "Tower"];
        case ePROGENITOR.BLOOD_ANGELS:
            return ["Seraph", "Chalice", "Aurelian", "Canticle", "Halo", "Gilded Wing", "Rose", "Vermilion", "Requiem", "Rapture", "Carmine", "Ascension"];
        case ePROGENITOR.IRON_HANDS:
            return ["Ferrum", "Cogwheel", "Cold Steel", "Piston", "Crucible", "Augur", "Helix", "Magnetar", "Tempered Will", "Tungsten", "Adamant", "Cobalt"];
        case ePROGENITOR.ULTRAMARINES:
            return ["Asteron", "Valerian", "Thalene", "Cassian", "Virentis", "Laureon", "Corvinus", "Vespera", "Tiberon", "Aquila", "Helion", "Cyranth"];
        case ePROGENITOR.SALAMANDERS:
            return ["Ember", "Pyre", "Drakeheart", "Anvil", "Cinder", "Firebrand", "Obsidian", "Forgefire", "Ashfall", "Basalt", "Coalheart", "Wyrm"];
        case ePROGENITOR.RAVEN_GUARD:
            return ["Nightfall", "Shrike", "Blackwing", "Veil", "Gloaming", "Wraith", "Dusk", "Rook", "Shade", "Nighthawk", "Eclipse", "Whisper"];
    }
    return ["Meridian", "Orion", "Solstice", "Oath", "Vigil", "Aegis", "Sentinel", "Nova", "Aquila", "Judgement", "Valor", "Dawn"];
}

function squad_assign_identity(_sq) {
    if (is_string(_sq.nickname) && string_trim(_sq.nickname) != "") return;
    if (!array_length(_sq.members)) return;
    // Repeatable choice without consuming the campaign's random rolls.
    var _seed = 0;
    var _key = global.chapter_name + _sq.uid;
    for (var i = 1; i <= string_length(_key); i++) {
        _seed = (_seed * 31 + string_ord_at(_key, i)) mod 65521;
    }
    var _used = {};
    var _ids = get_squad_ids();
    for (var i = 0; i < array_length(_ids); i++) {
        var _other = fetch_squad(_ids[i]);
        if (is_struct(_other) && is_string(_other.nickname) && _other.nickname != "") {
            _used[$ string_lower(string_trim(_other.nickname))] = true;
        }
    }
    var _sgt = undefined;
    for (var i = 0; i < array_length(_sq.members); i++) {
        var _u = _sq.members[i];
        if (!is_struct(_u) || !(_u.has_role(eROLE.SERGEANT) || _u.has_role(eROLE.VETERANSERGEANT))) continue;
        if (!is_struct(_sgt) || _u.experience > _sgt.experience) _sgt = _u;
    }
    var _leader = is_struct(_sgt) ? string_trim(_sgt.name()) : "";
    if (_leader != "" && struct_exists(_used, string_lower(_leader))) _leader = "";
    var _pool = squad_name_pool(obj_ini.progenitor);
    var _count = array_length(_pool);
    var _honours = ["", "First", "Silent", "Iron", "Last", "Eternal", "Pale", "Resolute", "Hallowed", "Sable", "Golden", "Unbroken"];
    for (var i = 0; i < array_length(_honours) * _count; i++) {
        if (_leader != "" && ((_seed mod 2) == 0 || i == _count * 4)) {
            _sq.nickname = _leader;
            return;
        }
        var _prefix = _honours[floor(i / _count)];
        var _candidate = (_prefix == "" ? "" : _prefix + " ") + _pool[(_seed + i) mod _count];
        if (!struct_exists(_used, string_lower(_candidate))) {
            _sq.nickname = _candidate;
            return;
        }
    }
    var _root = _pool[_seed mod _count];
    var _suffix = 2;
    while (struct_exists(_used, string_lower(_root + " " + string(_suffix)))) _suffix++;
    _sq.nickname = _root + " " + string(_suffix);
}

function squad_count() {
    return array_length(get_squad_ids());
}

// constructor for new squad

// Separate the template's support pools from ordinary weapon rolls. Work on a
// copy so a small squad never changes the quotas for another squad or save.
function squad_support_plan(_type, _role, _source) {
    var _rid;
    var _second = false;
    var _keep = 0;
    var _pack = false;
    switch (_type) {
        case "tactical_squad": _rid = eROLE.TACTICAL; _pack = true; break;
        case "devastator_squad": _rid = eROLE.DEVASTATOR; _pack = true; break;
        case "veteran_squad": _rid = eROLE.VETERAN; _keep = 1; _pack = true; break;
        case "scout_squad": _rid = eROLE.SCOUT; _keep = 1; break;
        case "terminator_squad": _rid = eROLE.TERMINATOR; _keep = 1; _second = true; break;
        case "breacher_squad": _rid = eROLE.TACTICAL; break;
        case "assault_squad": _rid = eROLE.ASSAULT; _second = true; break;
        case "bike_squad": _rid = eROLE.ASSAULT; break;
        default: return undefined;
    }
    var _rd = obj_ini.player_role_data[_rid];
    if (_role != _rd.role) return undefined;
    var _base = variable_clone(_source);
    var _slot = _second ? "wep2" : "wep1";
    var _groups = [];
    var _ordinary = [_second ? _rd.wep2 : _rd.wep1, ""];
    if (_type == "bike_squad") {
        _groups = [[global.weapon_list_ranged_special, 2]];
    } else {
        if (!is_struct(_base[$ "option"])) return undefined;
        var _items = _base.option[$ _slot];
        if (!is_array(_items) || array_length(_items) <= _keep) return undefined;
        for (var i = 0; i < array_length(_items); i++) {
            var _entry = _items[i];
            if (!is_array(_entry[0])) return undefined;
            if (i < _keep) {
                _ordinary = array_concat(_ordinary, _entry[0]);
            } else {
                array_push(_groups, _entry);
            }
        }
        array_resize(_items, _keep);
        _base.option[$ _slot] = _items;
        if (_keep > 0) {
            _base.option[$ _slot][0][1] = _source.option[$ _slot][0][1] + _groups[0][1] + (array_length(_groups) > 1 ? _groups[1][1] : 0);
        } else if (is_struct(_base[$ "required"]) && struct_exists(_base.required, _slot)) {
            var _standard = _base.required[$ _slot];
            array_push(_ordinary, _standard[0]);
            _base.required[$ _slot][1] = "max";
        }
    }
    return {base_load: _base, pools: _groups, ordinary: _ordinary, second: _second, pack: _pack, kind: _type};
}

function squad_support_fits(_u, _weapon, _second) {
    var _data = gear_weapon_data("weapon", _weapon);
    if (!is_struct(_data) || _data.req_exp > _u.experience) return false;
    if (_data.has_tag("terminator_only")) {
        var _armour = _u.get_armour_data();
        if (!is_struct(_armour) || !_armour.has_tag("terminator")) return false;
    }
    var _other = _second ? _u.get_weapon_one_data("ranged_hands") : _u.get_weapon_two_data("ranged_hands");
    if (_other + _data.ranged_hands > _u.hands_limit(false)[0]) return false;
    _other = _second ? _u.get_weapon_one_data("melee_hands") : _u.get_weapon_two_data("melee_hands");
    return _other + _data.melee_hands <= _u.hands_limit(true)[0];
}

// Keep existing specialists. Reserve one weapon slot per bearer, and try the
// complete weighted list before giving up on a marine or drawing any stock.
function squad_support_issue(_plan, _line, _from, _to) {
    var _n = array_length(_line);
    if (_n < 2) return 0;
    var _used = [];
    var _held = array_create(array_length(_plan.pools), 0);
    var _weapons = [];
    var _issued = 0;
    var _second = _plan.second;
    var _budget = max(1, floor(_n / (_plan.kind == "devastator_squad" ? 2 : 4)));
    for (var i = 0; i < _n; i++) {
        var _u = _line[i];
        var _current = _second ? _u.weapon_two() : _u.weapon_one();
        for (var j = 0; j < array_length(_plan.pools); j++) {
            if (!array_contains(_plan.pools[j][0], _current)) continue;
            _held[j]++;
            array_push(_used, _u.uid);
            array_push(_weapons, _current);
            break;
        }
    }
    if (array_length(_used) >= _budget) return 0;
    var _ranked = array_shuffle(_line);
    array_sort(_ranked, function(_a, _b) {
        return (_b.ballistic_skill - _a.ballistic_skill) * 1000 + _b.experience - _a.experience;
    });
    for (var j = 0; j < array_length(_plan.pools); j++) {
        var _pool = _plan.pools[j];
        var _pack = _plan.pack && array_length(_pool) > 2 && is_struct(_pool[2]) && _pool[2][$ "mobi"] == "Heavy Weapons Pack";
        var _choices = array_shuffle(_pool[0]);
        for (var i = 0; i < _n && _held[j] < _pool[1] && array_length(_used) < _budget; i++) {
            var _u = _ranked[i];
            if (array_contains(_used, _u.uid)) continue;
            var _current = _second ? _u.weapon_two(true) : _u.weapon_one(true);
            if (!is_string(_current) || !array_contains(_plan.ordinary, _current)) continue;
            if (_plan.kind == "assault_squad" && _u.weapon_one() == "Eviscerator") continue;
            if (_plan.kind == "bike_squad" && _u.mobility_item() != "Bike") continue;
            var _need_pack = _pack && _u.mobility_item() != "Heavy Weapons Pack";
            if (_need_pack && (_u.mobility_item(true) != "" || (_from && scr_item_count("Heavy Weapons Pack") < 1))) continue;
            var _pick = "";
            for (var k = 0; k < array_length(_choices); k++) {
                var _weapon = _choices[k];
                if (_from && scr_item_count(_weapon) < 1) continue;
                if (!squad_support_fits(_u, _weapon, _second)) continue;
                _pick = _weapon;
                if (!array_contains(_weapons, _weapon)) break;
            }
            if (_pick == "") continue;
            if (_need_pack && !_u.update_mobility_item("Heavy Weapons Pack", _from, _to).success) continue;
            var _res = _second ? _u.update_weapon_two(_pick, _from, _to) : _u.update_weapon_one(_pick, _from, _to);
            if (!_res.success) {
                if (_need_pack) _u.update_mobility_item("", false, _from);
                continue;
            }
            array_push(_used, _u.uid);
            array_push(_weapons, _pick);
            _held[j]++;
            _issued++;
        }
    }
    return _issued;
}

function company_supply_support(_company) {
    var _ids = get_squad_ids();
    var _issued = 0;
    for (var i = 0; i < array_length(_ids); i++) {
        var _sq = fetch_squad(_ids[i]);
        if (_sq.base_company != _company || _sq.assignment != "none" || !_sq.allow_bulk_swap) continue;
        var _members = _sq.get_members(true);
        if (!_members.number() || !_sq.squad_loci().same_system) continue;
        var _def = obj_ini.squad_types[$ _sq.type];
        var _roles = struct_get_names(_def);
        for (var j = 0; j < array_length(_roles); j++) {
            var _role = _roles[j];
            var _entry = _def[$ _role];
            if (!is_struct(_entry) || !struct_exists(_entry, "loadout")) continue;
            var _plan = squad_support_plan(_sq.type, _role, _entry.loadout);
            if (is_struct(_plan)) _issued += squad_support_issue(_plan, _members.get_from({role: _role}, false), true, true);
        }
    }
    return _issued;
}

function SquadEquipmentSorting(squad, from_armoury = true, to_armoury = true) constructor {
    self.target_squad = squad;
    self.from_armoury = from_armoury;
    self.to_armoury = to_armoury;
    squad_type = target_squad.type;
    squad_unit_types = squad.find_squad_unit_types();
    full_squad_data = obj_ini.squad_types[$ squad_type];
    unit_role = "";
    members_UnitGroup = squad.get_members(true);
    members_UnitGroup.shuffle();
    optional_load = undefined;
    required_load = undefined;

    target_squad.update_fulfilment();

    static sort = function() {
        for (var i = 0; i < array_length(squad_unit_types); i++) {
            unit_role = squad_unit_types[i];
            role_squad_loadout();
        }
    };

    static structure_role_optional_loadout = function(optional_data) {
        optional_load = variable_clone(optional_data); //create a fulfillment object for optional loadouts

        var _optional_loadout_slots = struct_get_names(optional_load);

        for (var slot = 0; slot < array_length(_optional_loadout_slots); slot++) {
            var _load_out_slot = _optional_loadout_slots[slot];
            for (var i = 0; i < array_length(optional_load[$ _load_out_slot]); i++) {
                array_insert(optional_load[$ _load_out_slot][i], 2, 0);
            }
        }
    };

    static structure_role_required_loadout = function(required_data) {
        //find out if the _unit type for the squad has required  equipment thresholds

        required_load = variable_clone(required_data);
        required_loadout_slots = struct_get_names(required_load);
        for (var i = 0; i < array_length(required_loadout_slots); i++) {
            var _current_load_slot = required_loadout_slots[i];
            var _equip_slot = required_load[$ _current_load_slot];
            if (is_string(required_load[$ _current_load_slot][1])) {
                if (required_load[$ _current_load_slot][1] == "max") {
                    required_load[$ _current_load_slot][1] = target_squad.squad_fulfilment[$ unit_role];
                }
            }
            array_insert(required_load[$ _current_load_slot], 2, 0);
        }
    };

    static equip_required_for_role = function(_unit) {
        if (required_load[$ current_load_slot][2] < required_load[$ current_load_slot][1]) {
            //if the required amount of equipment is not in the squad already equip this marine with equipment
            var _item_to_add = required_load[$ current_load_slot][0];
            var required_load_set = {};
            required_load_set[$ current_load_slot] = _item_to_add;
            _unit.alter_equipment(required_load_set, from_armoury, to_armoury);
            required_load[$ current_load_slot][2]++;
            return true;
        } //if all required equipment is included in the squad start adding optional equipment
        return false;
    };

    static equip_optional_for_role = function(_unit) {
        //this basically ensures the optional squad items are randomly selected and allocated in order to make squads more variable

        var _optional_groups = optional_load[$ current_load_slot];
        for (var i = 0; i < array_length(_optional_groups); i++) {
            var _optional_load_data = _optional_groups[i];
            var _optionals_filled = _optional_load_data[2];
            var _optionals_max_allowed = _optional_load_data[1];
            var _optionals_equipment = _optional_load_data[0];
            var _item_to_add;
            if (_optionals_filled < _optionals_max_allowed) {
                var _is_equipment_set = array_length(_optional_load_data) > 3;

                if (is_array(_optionals_equipment)) {
                    //if the array items are varibale e.g a struct
                    _item_to_add = array_random_element(_optionals_equipment);
                } else {
                    _item_to_add = _optionals_equipment;
                }

                // Do not remove a relic or draw a weapon merely to test its weight.
                if (current_load_slot == "wep1" || current_load_slot == "wep2") {
                    var _second = current_load_slot == "wep2";
                    var _old = _second ? _unit.weapon_two(true) : _unit.weapon_one(true);
                    if (!is_string(_old)) continue;
                    if (_item_to_add != _old && !_is_equipment_set && !squad_support_fits(_unit, _item_to_add, _second)) continue;
                }
                var _opt_load_out = {};
                _opt_load_out[$ current_load_slot] = _item_to_add;
                _unit.alter_equipment(_opt_load_out, from_armoury, to_armoury);
                if (!_unit.has_equipped(_opt_load_out)) continue;
                _optional_load_data[2]++;
                if (_is_equipment_set) {
                    var _equip_set_data = _optional_load_data[3];
                    if (is_struct(_equip_set_data)) {
                        _unit.alter_equipment(_equip_set_data, from_armoury, to_armoury);
                        array_push(ignore_units, _unit.uid);
                    }
                }
                break;
            }
        }
    };

    static equip_loudouts_specific_equip_slot = function() {
        var _members_with_role = members_UnitGroup.get_from({role: unit_role});
        if (!struct_exists(current_unit_squad_data, "loadout")) {
            return;
        }
        var _unit;
        var _loudouts = current_unit_squad_data[$ "loadout"];
        while (_members_with_role.number() > 0) {
            _unit = _members_with_role.pop();
            if (array_contains(ignore_units, _unit.uid)) {
                continue;
            }
            if (_unit.role() != unit_role) {
                continue;
            }

            if (required_load != undefined && struct_exists(required_load, current_load_slot)) {
                var _needed_required = equip_required_for_role(_unit);
                if (_needed_required) {
                    continue;
                }
            }

            if (optional_load != undefined && struct_exists(optional_load, current_load_slot)) {
                equip_optional_for_role(_unit);
            }
        }
    };

    static role_squad_loadout = function() {
        required_load = undefined;
        optional_load = undefined;

        current_unit_squad_data = full_squad_data[$ unit_role];
        if (!struct_exists(current_unit_squad_data, "loadout")) {
            return;
        }

        var _loudout_data = current_unit_squad_data[$ "loadout"];
        var _support = squad_support_plan(squad_type, unit_role, _loudout_data);
        if (is_struct(_support)) _loudout_data = _support.base_load;
        //find out if the _unit type for the squad has optional equipment thresholds
        if (struct_exists(_loudout_data, "option")) {
            structure_role_optional_loadout(_loudout_data[$ "option"]);
        }

        //if there are required loadout items
        if (struct_exists(_loudout_data, "required")) {
            structure_role_required_loadout(_loudout_data[$ "required"]);
        }

        ignore_units = [];
        for (var i = 0; i < 5; i++) {
            current_load_slot = global.unit_equip_slots[i];
            equip_loudouts_specific_equip_slot();
        }
        if (is_struct(_support)) {
            squad_support_issue(_support, members_UnitGroup.get_from({role: unit_role}, false), from_armoury, to_armoury);
        }
    };
}

function UnitSquad(squad_type = undefined, company = 0) constructor {
    members = [];
    type = "";
    squad_fulfilment = {};
    base_company = company;
    life_members = 0;
    // Constructor defaults also apply to saves made before cohesion existed.
    cohesion = 50;
    cohesion_note = "";
    cohesion_roster = [];
    cohesion_leader = "";
    nickname = "";
    assignment = "none";
    class = [];
    squad_leader = undefined;
    type_data = {};
    base = "tactical";
    formation_place = "";
    formation_options = [];
    uid = scr_uuid_generate();
    allow_bulk_swap = true;

    //TODO introduce loyalty hits from long periods of exile from hierarchy nodes
    // nodes will be captains chapter masters and other senior staff
    time_from_parent_node = 0;

    // heres where the whole thing gets annoying
    /*basically each equipment slot is looped through and inside each loop each marine is looped through in a random order to ensure 
			that each squad looks different and that each marine has a range of optional and required equipment
			required equipmetn is things like boltguns and combat knives in a tactical squad
			optional equipment is stuff like lascannons and specialist equipment in a tactical squad or plasma pistols in an assualt squad
			in future i'd like to tailer these to marine skill sets e.g the marines with the best ranged stats get given the best ranged equipment	
		*/
    static sort_squad_loadout = function(from_armoury = true, to_armoury = true) {
        var _sorter = new SquadEquipmentSorting(self, from_armoury, to_armoury);
        _sorter.sort();
    };

    static stat_av = function(stat) {};

    static add_type_data = function(data) {
        type_data = data;
        display_name = type_data[$ "display_data"];
        if (struct_exists(type_data, "class")) {
            class = type_data.class;
        }
        if (struct_exists(type_data, "base")) {
            base = type_data.base;
        } else {
            base = "tactical";
        }
        if (struct_exists(type_data, "formation_options")) {
            formation_options = type_data.formation_options;
            formation_place = formation_options[0];
        }
    };

    static change_type = function(new_type) {
        type = new_type;
        add_type_data(obj_ini.squad_types[$ type].type_data);
    };

    if (squad_type != undefined) {
        change_type(squad_type);
    }

    static find_squad_unit_types = function() {
        //find out what type of units squad consists of
        var fill_squad = obj_ini.squad_types[$ type];
        squad_unit_types = struct_get_names(fill_squad);
        var _wanted_unit_role;
        var unit_type_count = array_length(squad_unit_types);
        for (var i = 0; i < unit_type_count; i++) {
            _wanted_unit_role = squad_unit_types[i];
            if (_wanted_unit_role == "type_data" || _wanted_unit_role == "loadout") {
                array_delete(squad_unit_types, i, 1);
                unit_type_count--;
                i--;
                continue;
            }
            squad_fulfilment[$ _wanted_unit_role] = 0; //create a fulfilment structure to log members of squad
        }
        return squad_unit_types;
    };

    // for creating a new sergeant from existing squad members
    static new_sergeant = function(veteran = false) {
        var exp_unit = "";
        var _unit;
        var _highest_exp = 0;
        var member_length = array_length(members);
        for (var i = 0; i < member_length; i++) {
            _unit = members[i];
            if (!is_struct(_unit)) {
                array_delete(members, i, 1);
                member_length--;
                i--;
                continue;
            }
            if (_unit.experience > _highest_exp) {
                _highest_exp = _unit.experience;
                exp_unit = _unit;
            }
        }
        if ((array_length(members) > 0) && is_struct(exp_unit)) {
            var new_role;
            if (veteran == true) {
                new_role = obj_ini.player_role_data[eROLE.VETERANSERGEANT].role;
            } else {
                new_role = obj_ini.player_role_data[eROLE.SERGEANT].role;
            }
            exp_unit.update_role(new_role);
            if (irandom(1) == 0) {
                exp_unit.add_trait("lead_example");
            }
        }
    };

    static kill_members = function(recover_equipment = true, recover_gene = true) {
        for (var i = 0; i < array_length(members); i++) {
            members[i].kill(recover_equipment, recover_gene);
        }
        members = [];
    };

    static cancel_assignment = function() {};

    /*checks the status of squad so it can be either restocked or 
		deleted if there are no longer enough members ot make a squad*/
    // fill from requiures a valid UnitIndex struct
    static update_fulfilment = function(fill_from = undefined) {
        var _unit;

        squad_fulfilment = {};
        var fill_squad = obj_ini.squad_types[$ type]; //grab all the squad struct info from the squad_types struct

        var squad_unit_types = struct_get_names(fill_squad); //find out what type of units squad consists of
        var unit_type_count = array_length(squad_unit_types);
        for (var i = unit_type_count - 1; i >= 0; i--) {
            var _wanted_unit_role = squad_unit_types[i];
            if (_wanted_unit_role == "type_data" || _wanted_unit_role == "loadout") {
                array_delete(squad_unit_types, i, 1);
                continue;
            }
            squad_fulfilment[$ _wanted_unit_role] = 0; //create a fulfilment structure to log members of squad
        }
        var member_length = array_length(members);
        for (var i = member_length - 1; i >= 0; i--) {
            //checks squad member is still valid
            _unit = fetch_member(i);
            if (struct_exists(squad_fulfilment, _unit.role())) {
                squad_fulfilment[$ _unit.role()]++;
            } else {
                squad_fulfilment[$ _unit.role()] = 1;
            }
        }
        fulfilled = true;
        required = {};
        space = {};
        has_space = false;
        for (var i = 0; i < array_length(squad_unit_types); i++) {
            var _wanted_unit_role = squad_unit_types[i];
            var _max_role_count = fill_squad[$ _wanted_unit_role][$ "max"];
            var _squad_role_current = squad_fulfilment[$ _wanted_unit_role];

            var _min_role_allowed = fill_squad[$ _wanted_unit_role][$ "min"];

            if (fill_from != undefined) {
                while (fill_from.has_role(_wanted_unit_role) && _squad_role_current < _max_role_count) {
                    var _new_member = fill_from.pop_role_member(_wanted_unit_role);
                    add_member(_new_member);
                    squad_fulfilment[$ _wanted_unit_role]++;
                    _squad_role_current = squad_fulfilment[$ _wanted_unit_role];
                    _new_member.squad = uid;
                }
            }

            if (_squad_role_current < _max_role_count) {
                space[$ _wanted_unit_role] = _max_role_count - _squad_role_current;
                has_space = true;
            }

            if (squad_fulfilment[$ _wanted_unit_role] < _min_role_allowed) {
                fulfilled = false;
                required[$ _wanted_unit_role] = _min_role_allowed - _squad_role_current;
            }
        }
        var _sarge = obj_ini.player_role_data[eROLE.SERGEANT].role;
        if (struct_exists(required, _sarge)) {
            if (required[$ _sarge] > 0) {
                new_sergeant();
                required[$ _sarge]--;
            }
        }
        //find a new veteran sergeant
        var _vet_sarge = obj_ini.player_role_data[eROLE.VETERANSERGEANT].role;
        if (struct_exists(required, _vet_sarge)) {
            if (required[$ _vet_sarge] > 0) {
                new_sergeant(true);
                required[$ _vet_sarge]--;
            }
        }
    };

    static empty_squad = function() {
        for (var r = array_length(members) - 1; r >= 0; r--) {
            fetch_member(r).squad = "none";
        }
        members = [];
    };

    static empty_squad_to_index = function(index) {
        var _mems = [];
        var _mem;
        for (var r = array_length(members) - 1; r >= 0; r--) {
            _mem = fetch_member(r);
            _mem.squad = "none";
            array_push(_mems, _mem);
        }
        index.add_to_index(_mems);
        members = [];
    };

    static fetch_member = function(index) {
        return members[index];
    };

    static fetch_members = function() {
        return collect_role_group("all", "", false, {"company": base_company, "squad": uid, "max_wanted": array_length(members)});
    };

    static add_member = function(_unit) {
        if (!is_struct(_unit)) {
            return;
        }
        array_push(members, _unit);
        life_members++;
    };

    // for saving squads
    static jsonify = function(stringify = true) {
        var copy_struct = self; //grab marine structure
        var new_struct = {};
        var copy_part;
        var names = variable_struct_get_names(copy_struct); // get all keys within structure
        for (var name = 0; name < array_length(names); name++) {
            //loop through keys to find which ones are methods as they can't be saved as a json string
            if (!is_method(copy_struct[$ names[name]])) {
                copy_part = variable_clone(copy_struct[$ names[name]]);
                variable_struct_set(new_struct, names[name], copy_part); //if key value is not a method add to copy structure
            }
        }
        if (stringify) {
            return json_stringify(new_struct, true);
        } else {
            return new_struct;
        }
    };

    //function for loading in squad save data
    static load = function(data) {
        move_data_to_current_scope(data);
        obj_ini.squads[$ uid] = self;
        for (var s = 0; s < array_length(members); s++) {
            members[s] = fetch_unit_uid(members[s]);
        }

        for (var s = array_length(members) - 1; s >= 0; s--) {
            if (!is_struct(members[s])) {
                array_delete(members, s, 1);
            }
        }
        determine_leader();
    };

    //this dermine the relative coherency of a squad on the basis that a squad needs to more or less be all together in order ot undertake squad actions
    static squad_loci = function() {
        var member_length = array_length(members);
        var locations = [];
        var system = "";
        var unit_loc;
        var _unit;
        var same_system = true;
        var same_loc_type = true;
        var loc_type = false;
        var same_loc_id = false;
        var loc_id;
        var in_orbit = false;
        var planet_side = false;
        var exact_loc = false;
        for (var i = 0; i < member_length; i++) {
            _unit = members[i];
            if (!is_struct(_unit)) {
                array_delete(members, i, 1);
                member_length--;
                i--;
                continue;
            }
            unit_loc = _unit.marine_location();
            if (system == "") {
                system = unit_loc[2];
                loc_type = unit_loc[0];
                loc_id = unit_loc[1];
            }
            if (system != unit_loc[2]) {
                same_system = false;
            }
            if (same_system) {
                if (loc_type != unit_loc[0]) {
                    same_loc_type = false;
                }
            }
            if (same_loc_type && same_system) {
                if (loc_id == unit_loc[1]) {
                    exact_loc = true;
                } else {
                    exact_loc = false;
                    if (loc_type == eLOCATION_TYPES.SHIP) {
                        in_orbit = true;
                    } else if (loc_type == eLOCATION_TYPES.PLANET) {
                        planet_side = true;
                    }
                }
            }
        }
        var final_loc_status = "";
        if (!same_system) {
            final_loc_status = localize("Scattered");
        } else if (same_loc_type) {
            if (loc_type == eLOCATION_TYPES.SHIP) {
                if (exact_loc) {
                    final_loc_status = localize("aboard {0}", [obj_ini.ship[loc_id]]);
                } else if (in_orbit) {
                    final_loc_status = localize("various ships orbiting {0}", [system]);
                }
            } else if (loc_type == eLOCATION_TYPES.PLANET) {
                if (exact_loc) {
                    final_loc_status = $"{system} {scr_roman_numerals()[loc_id - 1]}";
                } else if (planet_side) {
                    final_loc_status = localize("various planets in {0}", [system]);
                }
            }
        } else {
            final_loc_status = localize("system {0}", [system]);
        }
        return {
            text: final_loc_status,
            system: system,
            same_system: same_system,
            exact_loc: exact_loc,
            planet_side: planet_side,
            in_orbit: in_orbit,
        };
        //returns all the squad coherency data
    };

    //determines the leader of a squad by using the hierarchy array returned by role_hierarchy()
    //this means the highest ranking dude in a squad will always be the squad leader
    //failing that the highest experience dude
    static determine_leader = function() {
        var member_length = array_length(members);
        var hierarchy = role_hierarchy();
        var leader_hier_pos = array_length(hierarchy);
        var _leader = undefined;
        for (var i = member_length - 1; i >= 0; i--) {
            var _unit = members[i];
            if (!is_struct(_unit)) {
                array_delete(members, i, 1);
                continue;
            } else {
                if (!is_struct(_leader)) {
                    _leader = _unit;
                    for (var r = 0; r < array_length(hierarchy); r++) {
                        if (hierarchy[r] == _unit.role()) {
                            leader_hier_pos = r;
                            break;
                        }
                    }
                } else if (leader_hier_pos < array_length(hierarchy) && hierarchy[leader_hier_pos] == _unit.role()) {
                    if (_leader.experience < _unit.experience) {
                        _leader = _unit;
                    }
                } else {
                    for (var r = 0; r < leader_hier_pos; r++) {
                        if (hierarchy[r] == _unit.role()) {
                            leader_hier_pos = r;
                            _leader = _unit;
                            break;
                        }
                    }
                }
            }
        }
        squad_leader = _leader;
        return _leader;
    };

    static change_sgt = function(new_sgt) {
        var _remove_sgt = determine_leader();
        if (!is_struct(_remove_sgt)) {
            return;
        }
        var replace_role = _remove_sgt.role();
        if (_remove_sgt.IsSpecialist(SPECIALISTS_SQUAD_LEADERS)) {
            _remove_sgt.update_role(new_sgt.role());
            //TODO centralise loyalty changes for role changes in the update_role method
            _remove_sgt.alter_loyalty(-10);
        }

        new_sgt.update_role(replace_role);
        new_sgt.alter_loyalty(10);
    };

    static set_location = function(loc, lid, wid) {
        var member_length = array_length(members);
        var member_location;
        var system = noone;
        with (obj_star) {
            if (name == loc) {
                system = self;
                break;
            }
        }
        if (system == noone) {
            return "invalid system";
        }
        member_loop(set_member_loc, {loc: loc, lid: lid, wid: wid, system: system});
    };

    static member_loop = function(member_func, data_pack) {
        member_length = array_length(members);
        for (var i = 0; i < member_length; i++) {
            var _unit = members[i];
            if (!is_struct(_unit)) {
                array_delete(members, i, 1);
                member_length--;
                i--;
                continue;
            } else {
                var pack_return;
                with (_unit) {
                    pack_return = member_func(data_pack);
                }
                data_pack = pack_return;
                if (struct_exists(data_pack, "action")) {
                    if (data_pack.action == "break") {
                        break;
                    }
                }
            }
        }
        return data_pack;
    };

    static clean_members = function() {
        members = clean_unit_array(members);
    };

    static get_members = function(as_UnitGroup = false) {
        var mems = [];
        clean_members();
        for (var i = 0; i < array_length(members); i++) {
            array_push(mems, fetch_member(i));
        }
        if (as_UnitGroup) {
            return new UnitGroup(mems);
        }
        return mems;
    };
}

// creates the origional distribution of squads accross the chapter
// lots of room for customisation of different chapters here

// Count squads, not the individual marines sharing each squad ID.
function company_mix_counts(_index) {
    var _counts = {};
    var _keys = struct_get_names(_index);
    for (var i = 0; i < array_length(_keys); i++) {
        var _key = _keys[i];
        _counts[$ _key] = array_length(_index[$ _key]);
    }
    return _counts;
}

// Meet required minima first. The smallest next midpoint wins each weighted
// seat, so batches of one give the same result as forming a whole company.
function company_mix_next(_rows, _counts, _blocked) {
    var _best = "";
    var _score = 0;
    for (var i = 0; i < array_length(_rows); i++) {
        var _row = _rows[i];
        var _key = _row.squad;
        if (struct_exists(_blocked, _key) || !struct_exists(obj_ini.squad_types, _key)) continue;
        var _n = _counts[$ _key] ?? 0;
        if (_row[$ "require"] == true) {
            if (_n < _row.min_count) return _key;
            continue;
        }
        var _weight = _row[$ "proportion"] ?? 0;
        if (_weight <= 0) continue;
        var _next = (2 * _n + 1) / _weight;
        if (_best == "" || _next < _score) {
            _score = _next;
            _best = _key;
        }
    }
    return _best;
}

// Use the underlying marine roles. Bikes draw from Assault, Breachers from
// Tactical, and both Terminator variants share a single promotion.
function company_line_options(_plan, _index, _strict, _exp) {
    var _ids = [eROLE.TACTICAL, eROLE.ASSAULT, eROLE.DEVASTATOR, eROLE.TERMINATOR, eROLE.SCOUT, eROLE.VETERAN];
    var _counts = company_mix_counts(_index);
    var _blocked = {};
    var _options = [];
    var _seen = [];
    var _rows = is_struct(_plan) ? _plan.squads : [];
    while (true) {
        var _key = company_mix_next(_rows, _counts, _blocked);
        var _fallback = _key == "";
        if (_fallback && _strict && is_struct(_plan)) break;
        if (!_fallback) {
            _blocked[$ _key] = true;
            if (_key == "command_squad") continue;
        }
        for (var i = 0; i < array_length(_ids); i++) {
            var _rid = _ids[i];
            var _rd = obj_ini.player_role_data[_rid];
            if (!_rd.available_to_player || array_contains(_seen, _rd.role)) continue;
            var _label = "";
            if (!_fallback) {
                var _def = obj_ini.squad_types[$ _key];
                if (!struct_exists(_def, _rd.role) || _def[$ _rd.role].max <= 0) continue;
                _label = _def.type_data.display_data;
            }
            var _elite = _rid == eROLE.VETERAN || _rid == eROLE.TERMINATOR;
            array_push(_options, {name: _rd.role, role_id: _rid, squad_label: _label,
                exp: _strict ? (_elite ? max(100, _exp) : _exp) : 0});
            array_push(_seen, _rd.role);
        }
        if (_fallback) break;
    }
    return _options;
}

// Only change a squad's specialisation when its entire roster fits as-is.
// Never manufacture promotions or remove a marine to meet a ratio.
function company_mix_fits(_sq, _key) {
    var _def = obj_ini.squad_types[$ _key];
    var _tally = {};
    for (var i = 0; i < array_length(_sq.members); i++) {
        var _role = _sq.members[i].role();
        if (!struct_exists(_def, _role)) return false;
        _tally[$ _role] = (_tally[$ _role] ?? 0) + 1;
    }
    var _keys = struct_get_names(_def);
    for (var i = 0; i < array_length(_keys); i++) {
        var _name = _keys[i];
        var _slot = _def[$ _name];
        if (!is_struct(_slot) || !struct_exists(_slot, "min")) continue;
        var _n = _tally[$ _name] ?? 0;
        if (_n < _slot.min || _n > _slot.max) return false;
    }
    return true;
}

function company_apply_mix(_company, _rows) {
    var _ids = get_squad_ids();
    var _pool = [];
    var _counts = {};
    var _blocked = {command_squad: true};
    var _changed = 0;
    for (var i = 0; i < array_length(_ids); i++) {
        var _sq = fetch_squad(_ids[i]);
        if (_sq.base_company != _company || _sq.base == "command" || !array_length(_sq.get_members())) continue;
        if (_sq.assignment != "none" || !_sq.squad_loci().same_system) {
            _counts[$ _sq.type] = (_counts[$ _sq.type] ?? 0) + 1;
        } else {
            array_push(_pool, _sq);
        }
    }
    while (array_length(_pool) > 0) {
        var _key = company_mix_next(_rows, _counts, _blocked);
        if (_key == "") break;
        var _pick = -1;
        for (var j = 0; j < array_length(_pool); j++) {
            if (_pool[j].type == _key) {
                _pick = j;
                break;
            }
            if (_pick < 0 && company_mix_fits(_pool[j], _key)) _pick = j;
        }
        if (_pick < 0) {
            _blocked[$ _key] = true;
            continue;
        }
        var _sq = _pool[_pick];
        array_delete(_pool, _pick, 1);
        _counts[$ _key] = (_counts[$ _key] ?? 0) + 1;
        if (_sq.type == _key) continue;
        _sq.class = [];
        _sq.change_type(_key);
        _sq.sort_squad_loadout(true, true);
        _changed++;
    }
    return _changed;
}

function company_form_reserves(_company, _rows) {
    var _roster = collect_company(_company);
    var _reserve = _roster.get_from({squadless: true});
    if (_reserve.number() == 0) return 0;
    var _before = _roster.count_squads("all", true);
    var _empty = {};
    var _ids = get_squad_ids();
    for (var i = 0; i < array_length(_ids); i++) {
        var _sq = fetch_squad(_ids[i]);
        if (_sq.base_company != _company || _sq.assignment != "none" || array_length(_sq.members) > 0) continue;
        if (!struct_exists(_empty, _sq.type)) _empty[$ _sq.type] = [];
        array_push(_empty[$ _sq.type], _sq);
    }
    _reserve.organise_by_template({company: _company, squads: _rows}, _roster.index_squads(), _empty, false);
    return array_length(_roster.count_squads("all", true)) - array_length(_before);
}

function get_compay_squad_arrangement(company) {
    if (!struct_exists(obj_ini.chapter_squad_arrangement, "companies")) return undefined;
    var _comp_datas = obj_ini.chapter_squad_arrangement.companies;
    for (var i = 0; i < array_length(_comp_datas); i++) {
        if (_comp_datas[i].company == company) {
            return _comp_datas[i];
        }
    }
}

function ProportionalSquadEditor(data) constructor {
    move_data_to_current_scope(data);

    deleted = false;

    static draw = function() {
        box.draw();
        proportion_val_shift.draw();
        squad_title.draw();
        required_squad.proportion = max(proportion_val_shift.current_value, 0);
        if (delete_button.draw()) {
            for (var i = 0; i < array_length(arrangement); i++) {
                var _squad = arrangement[i];
                if (!struct_exists(_squad, "require") || _squad.require != true) {
                    if (required_squad.squad == _squad.squad) {
                        array_delete(arrangement, i, 1);
                        deleted = true;
                        break;
                    }
                }
            }
        }
    };
}

function RequireSquadEditor(data) constructor {
    move_data_to_current_scope(data);

    deleted = false;

    static draw = function() {
        box.draw();
        min_val_shift.update({max_clamp: max_val_shift.current_value});
        min_val_shift.draw();
        max_val_shift.draw();
        squad_title.draw();
        required_squad.min_count = max(min_val_shift.current_value, 1);
        required_squad.max_count = max_val_shift.current_value;
        if (delete_button.draw()) {
            for (var i = 0; i < array_length(arrangement); i++) {
                var _squad = arrangement[i];
                if (struct_exists(_squad, "require") && _squad.require == true) {
                    if (required_squad.squad == _squad.squad) {
                        array_delete(arrangement, i, 1);
                        break;
                    }
                }
            }
        }
    };
}

function SquadArrangementEditor(company) constructor {
    self.company = company;
    var _plan = get_compay_squad_arrangement(company);
    if (!is_struct(_plan)) {
        _plan = {company: company, squads: []};
        array_push(obj_ini.chapter_squad_arrangement.companies, _plan);
    }
    arrangement = _plan.squads;
    squads = obj_ini.squad_types;

    // --- layout constants (all derived from required_editor_box) ---
    static y_top = 175;
    static column_gap = 25;
    static column_w = 200;

    required_editor_box = new Box({
        x1: 100,
        w: column_w,
        y1: y_top,
        h: 1000,
    });

    static required_picker_x = function() {
        return required_editor_box.x2 + column_gap;
    };

    static proportional_editor_x = function() {
        return required_picker_x() + column_w + column_gap;
    };

    static proportional_picker_x = function() {
        return proportional_editor_x() + column_w + column_gap;
    };

    required_types = [];
    required_y = y_top;
    proportional_types = [];
    proportional_y = y_top;

    showing_required_picker = false;
    showing_proportional_picker = false;
    required_picker_options = [];
    proportional_picker_options = [];

    static get_squads_not_in_arrangement = function(require_filter, picker_x, picker_start_y) {
        var _available = [];
        var _squad_keys = struct_get_names(squads);
        var _py = picker_start_y;
        for (var i = 0; i < array_length(_squad_keys); i++) {
            var _key = _squad_keys[i];
            var _already_present = false;
            for (var j = 0; j < array_length(arrangement); j++) {
                var _arr_squad = arrangement[j];
                var _is_required = struct_exists(_arr_squad, "require") && _arr_squad.require == true;
                if (_arr_squad.squad == _key && _is_required == require_filter) {
                    _already_present = true;
                    break;
                }
            }
            if (!_already_present) {
                var _squad_data = squads[$ _key];
                var _btn = new UnitButtonObject({
                    style: "pixel",
                    label: _squad_data.type_data.display_data,
                    tooltip: $"add {_key} as a {require_filter ? "required" : "proportional"} squad",
                    set_width: true,
                    x1: picker_x,
                    y1: _py,
                    w: column_w,
                });
                _py += _btn.h + 4;
                array_push(_available, {key: _key, btn: _btn});
            }
        }
        return _available;
    };

    static add_new_required_type = function(required_squad) {
        var _squad_data = squads[$ required_squad.squad];
        var _squad_display = _squad_data.type_data.display_data;
        var _cx = required_editor_box.x1 + (required_editor_box.w / 2);

        var box = new Box({
            x1: required_editor_box.x1,
            y1: required_y,
            w: required_editor_box.w,
            h: 80,
        });

        var squad_title = new ReactiveString(_squad_display, _cx, required_y + 5, {
            halign: fa_center,
        });

        var max_val_shift = new ValueShifter("max", {
            current_value: required_squad.max_count,
            x1: _cx,
            y1: required_y + 25,
            max_clamp: 50,
            min_clamp: 1,
        });

        var min_val_shift = new ValueShifter("min", {
            current_value: required_squad.min_count,
            x1: _cx,
            y1: required_y + 55,
            min_clamp: 1,
            max_clamp: 50,
        });

        var delete_button = new UnitButtonObject({
            style: "pixel",
            label: "remove squad",
            tooltip: $"remove {_squad_display} from required squads",
            set_width: true,
            x1: required_editor_box.x1,
            y1: box.y2,
            w: required_editor_box.w,
        });

        var _edit = new RequireSquadEditor({
            required_squad,
            box,
            max_val_shift,
            min_val_shift,
            squad_title,
            delete_button,
        });

        array_push(required_types, _edit);
        required_y = delete_button.y2 + 10;
    };

    static add_new_proportional_type = function(required_squad) {
        var _squad_data = squads[$ required_squad.squad];
        var _squad_display = _squad_data.type_data.display_data;
        var _px = proportional_editor_x();
        var _cx = _px + (column_w / 2);

        var box = new Box({
            x1: _px,
            y1: proportional_y,
            w: column_w,
            h: 50,
        });

        var squad_title = new ReactiveString(_squad_display, _cx, proportional_y + 5, {
            halign: fa_center,
        });

        var proportion_val_shift = new ValueShifter("proportion", {
            current_value: required_squad.proportion,
            x1: _cx,
            y1: proportional_y + 25,
            min_clamp: 0,
            max_clamp: 50,
        });

        var delete_button = new UnitButtonObject({
            style: "pixel",
            label: "remove squad",
            tooltip: $"remove {_squad_display} from proportional squads",
            set_width: true,
            x1: _px,
            y1: box.y2,
            w: column_w,
        });

        var _edit = new ProportionalSquadEditor({
            required_squad,
            box,
            proportion_val_shift,
            squad_title,
            delete_button,
            arrangement,
        });

        array_push(proportional_types, _edit);
        proportional_y = delete_button.y2 + 10;
    };

    // --- reset ---

    static reset_required_squads = function() {
        required_types = [];
        required_y = y_top;
        for (var i = 0; i < array_length(arrangement); i++) {
            var _squad = arrangement[i];
            if (struct_exists(_squad, "require") && _squad.require == true) {
                add_new_required_type(_squad);
            }
        }
    };

    static reset_proportional_squads = function() {
        proportional_types = [];
        proportional_y = y_top;
        for (var i = 0; i < array_length(arrangement); i++) {
            var _squad = arrangement[i];
            if (!struct_exists(_squad, "require") || _squad.require != true) {
                add_new_proportional_type(_squad);
            }
        }
    };

    // --- picker openers ---

    static open_required_picker = function() {
        required_picker_options = get_squads_not_in_arrangement(true, required_picker_x(), add_required_button.y2 + 4);
        showing_required_picker = true;
        showing_proportional_picker = false;
        proportional_picker_options = [];
    };

    static open_proportional_picker = function() {
        proportional_picker_options = get_squads_not_in_arrangement(false, proportional_picker_x(), add_proportional_button.y2 + 4);
        showing_proportional_picker = true;
        showing_required_picker = false;
        required_picker_options = [];
    };

    // --- picker drawers ---

    static draw_required_picker = function() {
        for (var i = 0; i < array_length(required_picker_options); i++) {
            var _option = required_picker_options[i];
            if (_option.btn.draw()) {
                array_push(arrangement, {squad: _option.key, min_count: 1, max_count: 1, require: true});
                showing_required_picker = false;
                required_picker_options = [];
                reset_required_squads();
            }
        }
    };

    static draw_proportional_picker = function() {
        for (var i = 0; i < array_length(proportional_picker_options); i++) {
            var _option = proportional_picker_options[i];
            if (_option.btn.draw()) {
                array_push(arrangement, {squad: _option.key, proportion: 1});
                showing_proportional_picker = false;
                proportional_picker_options = [];
                reset_proportional_squads();
            }
        }
    };

    mix_button = new UnitButtonObject({
        style: "pixel", label: "Apply squad mix", set_width: true,
        x1: proportional_picker_x() + column_w + column_gap, y1: y_top, w: column_w,
        tooltip: "Refit compatible squads from the armoury and form squads from unassigned marines. Keeps existing members, names and cohesion."
    });
    supply_button = new UnitButtonObject({
        style: "pixel", label: "Issue support weapons", set_width: true,
        x1: mix_button.x1, y1: mix_button.y2 + 42, w: column_w,
        tooltip: "Fill special and heavy weapon vacancies from the armoury. Keeps existing specialists and skips squads with mass equip disabled."
    });
    mix_result = "";

    // --- labels ---

    required_string = new ReactiveString("Required Squads", required_editor_box.x1, y_top - 30, {
        tooltip: "Required Squads will always get filled and created first",
    });

    proportional_string = new ReactiveString("Proportional Squads", proportional_editor_x(), y_top - 30, {
        tooltip: "Weights guide promotions and new squads. Set 0 to disable a type. A 1:2 Tactical to Bike mix needs Tactical and Assault marines respectively.",
    });

    // --- add buttons (top of their picker column, y tracks below last editor on reset) ---

    add_required_button = new UnitButtonObject({
        style: "pixel",
        label: "add required squad",
        tooltip: "add a new required squad to this company",
        set_width: true,
        x1: required_picker_x(),
        y1: y_top,
        w: column_w,
    });

    add_proportional_button = new UnitButtonObject({
        style: "pixel",
        label: "add proportional squad",
        tooltip: "add a new proportional squad to this company",
        set_width: true,
        x1: proportional_picker_x(),
        y1: y_top,
        w: column_w,
    });

    reset_required_squads();
    reset_proportional_squads();

    // --- draw ---

    static draw = function() {
        var _reset_required_structs = false;
        var _reset_proportional_structs = false;

        if (mix_button.draw()) {
            var _changed = company_apply_mix(self.company, arrangement);
            var _formed = company_form_reserves(self.company, arrangement);
            mix_result = $"Refitted: {_changed}   Formed: {_formed}";
        }
        if (supply_button.draw()) {
            var _issued = company_supply_support(self.company);
            mix_result = $"Weapons issued: {_issued}";
        }
        if (mix_result != "") {
            add_draw_return_values();
            draw_set_font(cjk_font(fnt_40k_12));
            draw_set_halign(fa_left);
            draw_set_color(CM_GREEN_COLOR);
            draw_text(mix_button.x1, mix_button.y2 + 8, mix_result);
            pop_draw_return_values();
        }
        required_string.draw();
        for (var i = 0; i < array_length(required_types); i++) {
            var _squad = required_types[i];
            _squad.draw();
            if (_squad.deleted) {
                _reset_required_structs = true;
            }
        }
        if (add_required_button.draw()) {
            open_required_picker();
        }
        if (showing_required_picker) {
            draw_required_picker();
        }

        proportional_string.draw();
        for (var i = 0; i < array_length(proportional_types); i++) {
            var _squad = proportional_types[i];
            _squad.draw();
            if (_squad.deleted) {
                _reset_proportional_structs = true;
            }
        }
        if (add_proportional_button.draw()) {
            open_proportional_picker();
        }
        if (showing_proportional_picker) {
            draw_proportional_picker();
        }

        if (_reset_required_structs) {
            reset_required_squads();
        }
        if (_reset_proportional_structs) {
            reset_proportional_squads();
        }
    };
}

// Partial JSON replacements turn "Veteran Sergeant" into "Firedrake Sergeant"
// before the full rank can match. Repair both fresh and saved templates.
function firedrake_templates(_types, _roles) {
    if (!is_struct(_types) || array_length(_roles) <= eROLE.VETERANSERGEANT) return;
    var _master = _roles[eROLE.VETERANSERGEANT].role;
    if (_master != "Firedrake Master" || _roles[eROLE.VETERAN].role != "Firedrake") return;

    var _keys = ["veteran_squad", "terminator_squad", "terminator_assault_squad"];
    for (var i = 0; i < array_length(_keys); i++) {
        var _template = _types[$ _keys[i]];
        if (!is_struct(_template)) continue;
        var _old = _template[$ "Firedrake Sergeant"];
        if (is_struct(_old)) {
            if (!struct_exists(_template, _master)) _template[$ _master] = _old;
            struct_remove(_template, "Firedrake Sergeant");
        }
        var _slot = _template[$ _master];
        if (is_struct(_slot)) _slot.role = _master;
    }
}

// Starting equipment only. Never replace player gear on load or reorganisation.
function firedrake_command_loadout(_squad) {
    if (_squad.base_company != 1 || _squad.type != "command_squad") return;
    var _suit = scr_has_adv("Crafters") ? "Tartaros" : "Terminator Armour";
    var _units = _squad.get_members();
    for (var i = 0; i < array_length(_units); i++) {
        var _unit = _units[i];
        var _kit = {armour: _suit};
        if (_unit.has_role(eROLE.VETERAN)) {
            _kit.wep1 = "Thunder Hammer";
            _kit.wep2 = "Storm Shield";
        }
        _unit.alter_equipment(_kit, false, false);
    }
}

function game_start_squads() {
    obj_ini.squads = {};
    if (struct_exists(chapter_squad_arrangement, "companies")) {
        var _comp_datas = obj_ini.chapter_squad_arrangement.companies;
        for (var i = 0; i < array_length(_comp_datas); i++) {
            var _company = collect_company(_comp_datas[i].company);
            _company.organise_by_template(_comp_datas[i]);
        }
    }
}

function set_member_loc(loc_data) {
    var loc = loc_data.loc;
    var lid = loc_data.lid;
    var wid = loc_data.wid;
    var system = loc_data.system;
    var member_location = marine_location();
    if (wid > 0 && loc == member_location[2]) {
        if (member_location[0] == eLOCATION_TYPES.SHIP) {
            unload(wid, system);
        } else if (member_location[0] == eLOCATION_TYPES.PLANET && member_location[1] != wid && member_location[2] == loc) {
            get_unit_size();
            system.p_player[member_location[1]] -= size;
            system.p_player[wid] += size;
            planet_location = wid;
            ship_location = -1;
        }
    } else {
        if (wid == 0 && lid > -1) {
            load_marine(lid);
        }
    }
    return loc_data;
}
//finds all the squads linked to a given company
//TODO coalece lots of these functions to make make a company object
//maybe then we can have more than 10 companies 

// Shared cohesion tiers for assignments and battle groups.
function squad_cohesion_tier(_score) {
    if (_score >= 95) return 5;
    if (_score >= 80) return 4;
    if (_score >= 60) return 3;
    if (_score >= 40) return 2;
    if (_score >= 20) return 1;
    return 0;
}

function squad_cohesion_bonus(_sq) {
    var _mods = [-10, -5, 0, 4, 7, 10];
    return _mods[squad_cohesion_tier(_sq.cohesion)];
}

function squad_cohesion_status(_sq) {
    var _labels = ["Fractured", "Strained", "Functional", "Bonded", "Brotherhood", "Unbreakable"];
    var _mod = squad_cohesion_bonus(_sq);
    return string(_sq.cohesion) + "/100, " + _labels[squad_cohesion_tier(_sq.cohesion)]
        + " (assignment roll " + (_mod > 0 ? "+" : "") + string(_mod) + ")";
}

function squad_cohesion_change(_sq, _delta, _note) {
    _sq.cohesion = clamp(_sq.cohesion + _delta, 0, 100);
    _sq.cohesion_note = _note;
}

// The hunt accepts at most three Marines, so only one squad can field a pair.
function hunt_squadmates(_party) {
    for (var i = 0; i < array_length(_party); i++) {
        var _id = _party[i].squad;
        if (_id == "none") continue;
        for (var j = i + 1; j < array_length(_party); j++) {
            if (_party[j].squad == _id && _party[j].uid != _party[i].uid) {
                return fetch_squad(_id);
            }
        }
    }
    return undefined;
}

function squad_cohesion_turn() {
    var _ids = get_squad_ids();
    for (var i = 0; i < array_length(_ids); i++) {
        var _sq = fetch_squad(_ids[i]);
        if (is_struct(_sq)) squad_cohesion_downtime(_sq);
    }
    // Paired actions have priority. Include unassigned Marines in the solo pass.
    for (var _co = 0; _co <= obj_ini.companies; _co++) {
        for (var _me = 0; _me < company_length(_co); _me++) {
            var _unit = fetch_unit([_co, _me]);
            if (marine_can_relax(_unit) && irandom(3) == 0) marine_solo_downtime(_unit);
        }
    }
}

function marine_can_relax(_unit) {
    if (!is_struct(_unit) || _unit.base_group != "astartes" || _unit.allegiance != global.chapter_name) return false;
    if (_unit.job != "none" || _unit.hp() <= 0 || !_unit.controllable() || _unit.in_jail()) return false;
    if (_unit.has_role(eROLE.DREADNOUGHT) || _unit.downtime_turn == obj_controller.turn) return false;
    if (_unit.squad != "none") {
        var _assigned = fetch_squad(_unit.squad);
        if (!is_struct(_assigned) || _assigned.assignment != "none") return false;
    }
    return true;
}

function marine_record_downtime(_unit, _text, _practice) {
    _unit.downtime_turn = obj_controller.turn;
    var _earned = false;
    // Eight sessions per XP, at most ten XP over a Marine's career.
    if (_practice && _unit.downtime_training < 80) {
        _unit.downtime_training++;
        if (_unit.downtime_training % 8 == 0) {
            _unit.add_exp(1);
            _earned = true;
            _text += " (+1 XP)";
        }
    }
    if (instance_exists(obj_turn_end) && instance_exists(obj_turn_end.report_fleet)
        && _unit.planet_location < 1 && _unit.ship_location >= 0 && array_contains(obj_turn_end.report_ships, _unit.ship_location)) {
        var _fleet = obj_turn_end.report_fleet;
        _fleet.voyage_actions++;
        if (_practice) _fleet.voyage_training++;
        if (_earned) _fleet.voyage_xp++;
    }
    if (instance_exists(obj_turn_end) && _unit.planet_location < 1 && _unit.ship_location >= 0
        && _unit.ship_location < array_length(obj_turn_end.deployment_by_ship)) {
        var _tour = obj_turn_end.deployment_by_ship[_unit.ship_location];
        if (is_struct(_tour)) {
            if (_practice) _tour.training++;
            if (_earned) _tour.xp++;
        }
    }
    var _history = _unit.downtime_history;
    array_push(_history, "Turn " + string(obj_controller.turn) + " - " + _text);
    if (array_length(_history) > 3) array_delete(_history, 0, 1);
    _unit.downtime_history = _history;
}

function marine_solo_downtime(_unit) {
    var _choices = ["drills", "range", "study", "gear", "meditate"];
    if (_unit.religion != "none" && !_unit.has_trait("faithless")) {
        array_push(_choices, "prayer");
        if (_unit.piety >= 40) array_push(_choices, "prayer", "prayer", "prayer");
    }
    if (_unit.has_trait(["duelist", "brawler", "melee_enthusiast", "champion"])) {
        array_push(_choices, "drills", "drills", "drills");
    }
    if (_unit.has_trait("marksman")) array_push(_choices, "range", "range", "range");
    if (_unit.has_trait(["scholar", "cunning"])) array_push(_choices, "study", "study", "study");
    if (_unit.has_trait(["crafter", "mars_trained", "perfectionist"])) array_push(_choices, "gear", "gear", "gear");
    if (_unit.has_trait("recluse")) array_push(_choices, "meditate", "meditate", "meditate");

    var _action = array_random_element(_choices);
    var _text = "";
    var _practice = false;
    switch (_action) {
        case "drills":
            _text = "Practised parries against a training servitor.";
            _practice = true;
            break;
        case "range":
            _text = "Practised firing at moving targets.";
            _practice = true;
            break;
        case "study":
            _text = "Studied ambush tactics in the campaign archives.";
            _practice = true;
            break;
        case "gear":
            _text = "Inspected and cleaned personal wargear.";
            _practice = true;
            break;
        case "prayer":
            chapel_change(chapel_state(_unit), 2, 1, 0);
            _text = "Recited the litanies of duty.";
            break;
        case "meditate":
            var _mind = chapel_state(_unit);
            chapel_change(_mind, _mind.resolve < 60 ? 1 : 0, _mind.zeal > 65 ? -2 : 0, _mind.discipline < 60 ? 1 : 0);
            _text = "Meditated in silence before the next watch.";
            break;
    }
    marine_record_downtime(_unit, _text, _practice);
}

function squad_cohesion_downtime(_sq) {
    var _members = _sq.get_members();
    var _roster = [];
    var _idle = [];
    var _newcomers = 0;
    for (var i = 0; i < array_length(_members); i++) {
        var _marine = _members[i];
        if (_marine.squad != _sq.uid) continue;
        array_push(_roster, _marine.uid);
        if (!array_contains(_sq.cohesion_roster, _marine.uid)) _newcomers++;
        if (marine_can_relax(_marine) && (!_marine.has_trait("recluse") || irandom(3) == 0)) {
            array_push(_idle, _marine);
        }
    }

    var _leader = _sq.determine_leader();
    var _lost = _sq.cohesion_leader != "" && !array_contains(_roster, _sq.cohesion_leader);
    var _established = array_length(_sq.cohesion_roster) > 0;
    _sq.cohesion_roster = _roster;
    _sq.cohesion_leader = is_struct(_leader) ? _leader.uid : "";
    if (_established && _newcomers == array_length(_roster)) {
        _sq.cohesion = 50;
        _sq.cohesion_note = "";
        return;
    }
    if (_lost || (_established && _newcomers > 0)) {
        var _cost = (_lost ? 8 : 0) + _newcomers * (_sq.cohesion >= 95 ? 3 : 2);
        squad_cohesion_change(_sq, -_cost, _lost ? "The squad misses its former leader." : "New arrivals are learning the squad's routines.");
        return;
    }

    if (array_length(_idle) < 2 || irandom(3) != 0) return;
    var _first = array_random_element(_idle);
    var _loc = _first.marine_location();
    var _partners = [];
    for (var j = 0; j < array_length(_idle); j++) {
        var _other = _idle[j];
        if (_other.uid == _first.uid) continue;
        var _where = _other.marine_location();
        if (_loc[0] == _where[0] && _loc[1] == _where[1] && _loc[2] == _where[2]) {
            array_push(_partners, _other);
        }
    }
    if (!array_length(_partners)) return;
    var _second = array_random_element(_partners);
    var _pair = _first.name_role() + " and " + _second.name_role();
    var _practice = false;
    var _mentored = false;
    var _before = _sq.cohesion;
    var _roll = irandom(99);
    if (_roll < (_sq.cohesion < 40 ? 20 : 8)) {
        var _cross = chapel_state(_first);
        _cross.dispute = _second.name();
        chapel_change(_cross, -4, 4, -5);
        squad_cohesion_change(_sq, -3, _pair + " quarrelled over sentry duties.");
    } else if (_roll >= 75 && abs(_first.experience - _second.experience) >= 15) {
        _mentored = true;
        var _mentor = _first.experience > _second.experience ? _first : _second;
        var _pupil = _mentor == _first ? _second : _first;
        _practice = true;
        squad_cohesion_change(_sq, 1, _mentor.name_role() + " taught " + _pupil.name_role() + " how to clear a breach.");
    } else if (_sq.cohesion >= 80 && _roll < 55) {
        squad_cohesion_change(_sq, 1, _pair + " held a vigil for fallen brothers.");
    } else if (_sq.cohesion < 40) {
        squad_cohesion_change(_sq, 2, _pair + " settled their differences in the practice cages.");
    } else {
        _practice = true;
        squad_cohesion_change(_sq, 1, _pair + " practised covering each other's advance.");
    }
    var _delta = _sq.cohesion - _before;
    var _note = squad_identity(_sq) + " | " + _sq.cohesion_note + " (cohesion " + (_delta > 0 ? "+" : "") + string(_delta) + ")";
    if (instance_exists(obj_turn_end) && instance_exists(obj_turn_end.report_fleet)
        && _first.planet_location < 1 && _first.ship_location >= 0 && array_contains(obj_turn_end.report_ships, _first.ship_location)) {
        var _fleet = obj_turn_end.report_fleet;
        array_push(_fleet.voyage_notes, _note);
        if (array_length(_fleet.voyage_notes) > 3) array_delete(_fleet.voyage_notes, 0, 1);
    }
    if (instance_exists(obj_turn_end) && _first.planet_location < 1 && _first.ship_location >= 0
        && _first.ship_location < array_length(obj_turn_end.deployment_by_ship)) {
        var _tour = obj_turn_end.deployment_by_ship[_first.ship_location];
        if (is_struct(_tour)) {
            if (_delta < 0) _tour.disputes++;
            if (_mentored) _tour.lessons++;
        }
    }
    marine_record_downtime(_first, _note, _practice);
    marine_record_downtime(_second, _note, _practice);
}

// Stored on the Marine, never store live fleet, squad or officer references.
function chapel_state(_u) {
    if (!struct_exists(_u, "spirit") || !is_struct(_u.spirit)) {
        _u.spirit = {resolve:60, zeal:45, discipline:60, ward:-1, grief:"", dispute:"",
            duty:0, company:-1, sessions:0, captain:"", trust:0, honours:0, calling:"", mentor:"", taught:0, last:-1};
    }
    return _u.spirit;
}

function chapel_priest(_u) {
    return _u.has_role(eROLE.CHAPLAIN) || _u.has_role(eROLE.MASTERCHAPLAIN)
        || (_u.has_role(eROLE.APOTHECARY) && scr_has_adv("Spiritual Healers"))
        || (_u.has_role(eROLE.TECHMARINE) && scr_has_adv("Tech-Cult Religion"));
}

function chapel_change(_p, _resolve, _zeal, _discipline) {
    _p.resolve = clamp(_p.resolve + _resolve, 0, 100);
    _p.zeal = clamp(_p.zeal + _zeal, 0, 100);
    _p.discipline = clamp(_p.discipline + _discipline, 0, 100);
}

function chapel_log(_text, _honour = false) {
    var _book = _honour ? obj_ini.chapel_honours : obj_ini.chapel_logbook;
    array_insert(_book, 0, "T" + string(obj_controller.turn) + "   " + _text);
    if (array_length(_book) > 80) array_resize(_book, 80);
    if (_honour) obj_ini.chapel_honours = _book;
    else obj_ini.chapel_logbook = _book;
}

function chapel_loss(_u) {
    if (_u.base_group != "astartes" || _u.allegiance != global.chapter_name) return;
    if (_u.uid == obj_ini.chapel_deputy) obj_ini.chapel_deputy = "";
    var _sq = _u.squad == "none" ? undefined : fetch_squad(_u.squad);
    if (_u.in_jail()) {
        chapel_log(_u.name_role() + " died in the Penitorium.");
        return;
    }
    chapel_log(_u.name_role() + (is_struct(_sq) ? " of " + squad_identity(_sq) : "") + " fell in service.", true);
    if (!is_struct(_sq)) return;
    var _list = _sq.get_members();
    for (var i = 0; i < array_length(_list); i++) {
        var _other = _list[i];
        if (!is_struct(_other) || _other.uid == _u.uid) continue;
        var _p = chapel_state(_other);
        _p.grief = _u.name();
        chapel_change(_p, -9, 6, -2);
    }
}

function chapel_duties() {
    return ["Watch", "Counsel", "Reconciliation", "Remembrance", "Penance", "Martial rites", "Mentoring", "Chapter rite"];
}

function chapel_rite() {
    if (string_lower(global.chapter_name) == "black templars") return "Crusader vow";
    if (scr_has_disadv("Black Rage")) return "Vigil of the Thirst";
    switch (obj_ini.progenitor) {
        case ePROGENITOR.BLOOD_ANGELS: return "Vigil of the Thirst";
        case ePROGENITOR.DARK_ANGELS: return "Interrogation";
        case ePROGENITOR.SPACE_WOLVES: return "Wolf Priest's saga";
        case ePROGENITOR.SALAMANDERS: return "Oath to shelter the weak";
        case ePROGENITOR.IRON_HANDS: return "Flesh and machine";
    }
    return "Prayer of fortitude";
}

function chapel_place(_u, _fleets) {
    if (_u.planet_location > 0) {
        var _loc = _u.marine_location();
        return "P" + string(_loc[1]) + "/" + string(_loc[2]);
    }
    var _ship = _u.ship_location;
    if (_ship < 0 || _ship >= array_length(_fleets)) return "";
    var _fleet = _fleets[_ship];
    return instance_exists(_fleet) ? "F" + string(_fleet.id) : "S" + string(_ship);
}

function chapel_service(_priest, _list, _fleet, _master, _rite) {
    var _orders = chapel_state(_priest);
    var _tour = instance_exists(_fleet) ? _fleet.deployment : undefined;
    var _target = undefined;
    var _best = -1000;
    var _action = 0;
    for (var i = 0; i < array_length(_list); i++) {
        var _u = _list[i];
        if (_u.uid == _priest.uid || _u.downtime_turn == obj_controller.turn) continue;
        if (_orders.company >= 0 && _orders.company != _u.company) continue;
        var _p = chapel_state(_u);
        var _leader = _u.has_role(eROLE.SERGEANT) || _u.has_role(eROLE.VETERANSERGEANT);
        var _capt = is_struct(_tour) && _fleet.command_uid == _u.uid;
        var _student = _u.has_role(eROLE.CHAPLAINASPIRANT);
        var _need = _u.corruption > 0 || _p.zeal >= 85 || _p.discipline < 40;
        var _task = _orders.duty;
        if (!_task) {
            if (_p.grief != "") _task = 3;
            else if (_p.dispute != "") _task = 2;
            else if (_rite == "Vigil of the Thirst" && (_u.has_role("Death Company") || _p.zeal >= 85) && _p.ward < obj_controller.turn) _task = 7;
            else if (_need) _task = 4;
            else if (_student && _p.taught < 12) _task = 6;
            else if (_capt || _leader || _p.resolve < 45) _task = 1;
            else _task = choose(0, 5, 7);
        }
        if ((_task == 2 && _p.dispute == "") || (_task == 3 && _p.grief == "")
            || (_task == 4 && !_need) || (_task == 6 && !_student)) continue;
        var _score = random(10) + max(0, 60 - _p.resolve) + min(20, obj_controller.turn - _p.last);
        if (_task == 2 || _task == 3 || _need) _score += 50;
        if (_task == 6 && _p.taught < 12) _score += 24;
        if (_task == 1 && (_capt || _leader)) _score += _capt && _orders.trust < 5 ? 30 : 5;
        if (_task == 7 && _u.has_role("Death Company")) _score += 12;
        if (_p.last >= 0 && obj_controller.turn - _p.last < 4) _score -= 45;
        if (_score > _best) {
            _target = _u;
            _best = _score;
            _action = _task;
        }
    }
    if (!is_struct(_target)) return;
    var _u = _target;
    var _p = chapel_state(_u);
    var _sq = _u.squad == "none" ? undefined : fetch_squad(_u.squad);
    var _bond = 0;
    var _event = "Led prayers";
    switch (_action) {
        case 0: chapel_change(_p, 5, 3, 1); break;
        case 1:
            _event = "Gave counsel";
            chapel_change(_p, 9, -3, 4);
            if (_u.has_role(eROLE.SERGEANT) || _u.has_role(eROLE.VETERANSERGEANT)) _bond = 1;
            break;
        case 2:
            _event = "Mediated a dispute with " + _p.dispute;
            _p.dispute = "";
            _bond = 3;
            chapel_change(_p, 5, -5, 6);
            break;
        case 3:
            _event = "Remembered " + _p.grief;
            _p.grief = "";
            _bond = 1;
            chapel_change(_p, 12, -4, 2);
            break;
        case 4:
            _event = "Prescribed penance";
            _u.edit_corruption(-2);
            chapel_change(_p, 1, -14, 10);
            break;
        case 5:
            _event = "Conducted martial rites";
            chapel_change(_p, 3, 9, 3);
            break;
        case 6:
            _event = "Instructed an aspirant";
            _p.mentor = _priest.name();
            if (_p.taught < 12 && obj_controller.training_chaplain > 0) {
                _p.taught++;
                obj_controller.chaplain_points++;
            }
            chapel_change(_p, 4, 2, 6);
            break;
        case 7:
            _event = _rite;
            switch (_rite) {
                case "Vigil of the Thirst":
                    chapel_change(_p, 6, -15, 8);
                    if (_u.has_role("Death Company")) { _event = "Guided the Death Company"; _bond = 2; }
                    break;
                case "Interrogation": _u.update_loyalty(3); _u.edit_corruption(-1); break;
                case "Wolf Priest's saga": _bond = 2; chapel_change(_p, 8, 5, 0); break;
                case "Crusader vow": chapel_change(_p, 5, 15, 2); break;
                case "Oath to shelter the weak": _p.calling = "Protector"; chapel_change(_p, 10, 0, 3); break;
                case "Flesh and machine": chapel_change(_p, 3, -7, 12); break;
                default: chapel_change(_p, 9, 2, 3); break;
            }
            break;
    }
    _p.ward = obj_controller.turn + (_master ? 2 : 1);
    _p.last = obj_controller.turn;
    _orders.sessions++;
    if (_orders.resolve < 60) chapel_change(_orders, 1, 0, 0);
    if (_orders.grief != "" && _action == 3) {
        _event += " and " + _orders.grief;
        _orders.grief = "";
    }
    if (_orders.sessions == 12) {
        _orders.calling = "Shepherd";
        chapel_log(_priest.name_role() + " earned the title of Shepherd after twelve services.", true);
    }
    if (_p.discipline >= 80 && _p.resolve >= 80 && _p.calling == "" && !_u.has_role(eROLE.CHAPLAINASPIRANT) && !chapel_priest(_u)) {
        _p.calling = "Aspires to the Reclusiam";
        chapel_log(_u.name_role() + " asked " + _priest.name() + " about service in the Reclusiam.");
    }
    var _text = _priest.name() + " / " + _event + " / " + _u.name_role();
    if (is_struct(_sq)) {
        _text += " (" + squad_identity(_sq) + ")";
        if (_bond) squad_cohesion_change(_sq, _bond, _text);
    }
    if (is_struct(_tour)) {
        if (_fleet.command_uid == _u.uid) {
            if (_orders.captain != _u.uid) _orders.trust = 0;
            if (_orders.trust == 4) chapel_log(_priest.name_role() + " became a trusted adviser to " + _u.name_role() + ".", true);
            _orders.captain = _u.uid;
            _orders.trust = min(5, _orders.trust + 1);
            _text += " / Trust " + string(_orders.trust) + "/5";
        }
        _tour.ministry = _text;
        if (!struct_exists(_tour, "services")) _tour.services = 0;
        _tour.services++;
        if (_fleet.command_uid == _u.uid) _tour.counsel = _text;
    }
    if (instance_exists(obj_turn_end) && instance_exists(obj_turn_end.report_fleet) && _fleet == obj_turn_end.report_fleet) {
        array_push(_fleet.voyage_notes, _text);
        if (array_length(_fleet.voyage_notes) > 3) array_delete(_fleet.voyage_notes, 0, 1);
    }
    chapel_log(_text);
    marine_record_downtime(_priest, _text, false);
    marine_record_downtime(_u, _text, _action == 5 || _action == 6);
}

function chapel_turn() {
    var _fleets = array_create(array_length(obj_ini.ship), noone);
    with (obj_p_fleet) {
        var _ships = full_ship_array();
        for (var j = 0; j < array_length(_ships); j++) {
            if (_ships[j] >= 0 && _ships[j] < array_length(_fleets)) _fleets[_ships[j]] = id;
        }
    }
    var _groups = {};
    var _priests = [];
    var _rite = chapel_rite();
    var _head = get_department_head(eCHAPTER_DEPARTMENTS.CHAP);
    var _master = is_struct(_head) && _head.hp() > 0 && !_head.in_jail();
    for (var _co = 0; _co <= obj_ini.companies; _co++) {
        for (var i = 0; i < company_length(_co); i++) {
            var _u = fetch_unit([_co, i]);
            if (!marine_can_relax(_u)) continue;
            var _place = chapel_place(_u, _fleets);
            if (_place == "") continue;
            var _p = chapel_state(_u);
            var _fleet = _u.planet_location > 0 ? noone : _fleets[_u.ship_location];
            if (instance_exists(_fleet) && is_struct(_fleet.deployment) && _fleet.deployment.turns % 6 == 0) {
                chapel_change(_p, _p.ward >= obj_controller.turn ? 0 : -2, 1, 0);
            }
            if (_p.zeal >= 85 && _p.zeal > _p.discipline) chapel_change(_p, -1, -1, -1);
            if (chapel_priest(_u)) {
                // The designated deputy can officiate during a vacancy.
                if (_u.uid == obj_ini.chapel_deputy) _master = true;
                array_push(_priests, _u);
                if (_p.grief == "" && _p.dispute == "" && _u.corruption <= 0 && _p.resolve >= 45 && _p.zeal < 85) continue;
            }
            if (!struct_exists(_groups, _place)) _groups[$ _place] = [];
            var _near = _groups[$ _place];
            array_push(_near, _u);
            _groups[$ _place] = _near;
        }
    }
    for (var i = 0; i < array_length(_priests); i++) {
        var _u = _priests[i];
        var _place = chapel_place(_u, _fleets);
        if (_u.downtime_turn == obj_controller.turn || !struct_exists(_groups, _place)) continue;
        var _fleet = _u.planet_location > 0 ? noone : _fleets[_u.ship_location];
        chapel_service(_u, _groups[$ _place], _fleet, _master, _rite);
    }
}

function chapel_litanies() {
    return ["", "Litany of Hate", "Exhortation of Rage", "Canticle of Faith", "Rally", "Honour the Fallen", "Lead by Example"];
}
