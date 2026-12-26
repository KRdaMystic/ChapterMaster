enum eP_FEATURES {
    SORORITAS_CATHEDRAL,
    NECRON_TOMB,
    ARTIFACT,
    STC_FRAGMENT,
    ANCIENT_RUINS,
    CAVE_NETWORK,
    RECRUITING_WORLD,
    MONASTERY,
    ELDARFARSEER,
    ORKWARBOSS,
    WARLORD10,
    SPECIAL_FORCE,
    CHAOSWARBAND,
    WEBWAY,
    SECRET_BASE,
    STARSHIP,
    SUCCESSION_WAR,
    MECHANICUS_FORGE,
    RECLAMATION_POOLS,
    CAPILLARY_TOWERS,
    DAEMONIC_INCURSION,
    VICTORY_SHRINE,
    ARSENAL,
    GENE_VAULT,
    FORGE,
    GENE_STEALER_CULT,
    MISSION,
    ORKSTRONGHOLD,
    CHAOS_GATE,
    CHAOS_SHRINE,
    TAU_COMMAND_POST,
    SYNAPSE_NEST,
    RELIC_VAULT,
}

// Function creates a new struct planet feature of a  specified type
function PlanetFeature(_feature_type, _other_data = {}) constructor {
    f_type = _feature_type;

    static reveal_to_player = function() {
        if (player_hidden == 1) {
            player_hidden = 0;
        }
    };

    switch (f_type) {
        case eP_FEATURES.CAPILLARY_TOWERS:
        case eP_FEATURES.RECLAMATION_POOLS:
            player_hidden = 0;
            planet_display = f_type == eP_FEATURES.CAPILLARY_TOWERS ? "Capillary Towers" : "Reclamation Pools";
            break;
        case eP_FEATURES.SYNAPSE_NEST:
            player_hidden = 0;
            planet_display = "Synapse Nest";
            break;
        case eP_FEATURES.RELIC_VAULT:
            player_hidden = 0;
            planet_display = "Desecrated Reliquary";
            break;
        case eP_FEATURES.TAU_COMMAND_POST:
            player_hidden = 0;
            planet_display = "Tau Command Post";
            break;
        case eP_FEATURES.CHAOS_SHRINE:
            player_hidden = 1;
            planet_display = "Hidden Shrine";
            chanting = false;
            ritual_at = obj_controller.turn + 2;
            summons = "";
            break;
        case eP_FEATURES.CHAOS_GATE:
            summons = "Chaos Space Marines";
            player_hidden = 0;
            planet_display = "Chaos Gate";
            next_wave = 0;
            break;
        case eP_FEATURES.GENE_STEALER_CULT:
            PDF_control = 0;
            sealed = 0;
            player_hidden = 1;
            planet_display = "Genestealer Cult";
            cult_age = 0;
            hiding = true;
            name = global.name_generator.GenerateComplexTitledName("genestealercult");
            break;
        case eP_FEATURES.NECRON_TOMB:
            awake = 0;
            sealed = 0;
            player_hidden = 1;
            planet_display = "Dormant Necron Tomb";
            break;
        case eP_FEATURES.STARSHIP:
            planet_display = "Ancient Starship";
            funds_spent = 0;
            player_hidden = 0;
            engineer_score = 0;
            break;
        case eP_FEATURES.ANCIENT_RUINS:
            static ruins_explored = scr_ruins_explored;
            static explore = scr_explore_ruins;
            static determine_race = scr_ruins_determine_race;
            static recover_from_dead = scr_ruins_recover_from_dead;
            static forces_defeated = scr_ruins_player_forces_defeated;
            static find_starship = scr_ruins_find_starship;
            static suprise_attack = scr_ruins_suprise_attack_player;
            static ruins_combat_end = scr_ruins_combat_end;
            scr_ancient_ruins_setup();
            break;
        case eP_FEATURES.STC_FRAGMENT:
            player_hidden = 1;
            // fragment_type = 0;
            planet_display = "STC Fragment";
            break;
        case eP_FEATURES.CAVE_NETWORK:
            player_hidden = 1;
            // cave_depth = irandom(3); //allow_multiple levels of caves, option to go deeper
            planet_display = "Unexplored Cave Network";
            break;
        case eP_FEATURES.SORORITAS_CATHEDRAL:
            player_hidden = 1;
            planet_display = "Sororitas Cathedral";
            break;
        case eP_FEATURES.ARTIFACT:
            player_hidden = 1;
            planet_display = "Artifact";
            break;
        case eP_FEATURES.ORKWARBOSS:
            player_hidden = 1;
            planet_display = "Ork Warboss";
            // warboss_status = "alive";
            name = global.name_generator.GenerateComposite("ork", false);
            turns_static = 0;
            break;
        case eP_FEATURES.ORKSTRONGHOLD:
            player_hidden = 1;
            planet_display = "Ork Stronghold";
            tier = 1;
            break;
        case eP_FEATURES.RECRUITING_WORLD:
            planet_display = "Recruitment";
            player_hidden = 0;
            recruit_type = 0;
            recruit_cost = 0;
            break;
        case eP_FEATURES.CHAOSWARBAND:
            if (!struct_exists(_other_data, "patron")) {
                patron = choose("slaanesh", "tzeentch", "khorne", "nurgle", "undivided");
            } else {
                self.patron = _other_data.patron;
            }
        default:
            player_hidden = 1;
            planet_display = 0;
    }
    if (global.cheat_debug) {
        player_hidden = 0;
    }

    static load_json_data = function(data) {
        move_data_to_current_scope(data);
    };
}

function move_feature_to_fleet(planet, feature_slot, fleet, cargo_key) {
    var _feat = p_feature[planet][feature_slot];
    array_delete(p_feature[planet], feature_slot, 1);
    fleet.cargo_data[$ cargo_key] = _feat;
}

function move_feature_to_planet(cargo_key, star, planet) {}

// returns an array of all the positions that a certain planet feature occurs on th p_feature array of a planet
// this works for both planet_Features and planet upgrades
function search_planet_features(planet, search_feature) {
    var feature_count = array_length(planet);
    var feature_positions = [];
    if (feature_count > 0) {
        for (var fc = 0; fc < feature_count; fc++) {
            if (planet[fc].f_type == search_feature) {
                array_push(feature_positions, fc);
            }
        }
    }
    return feature_positions;
}

function return_planet_features(planet, search_feature) {
    var feature_count = array_length(planet);
    var feature_positions = [];
    if (feature_count > 0) {
        for (var fc = 0; fc < feature_count; fc++) {
            if (planet[fc].f_type == search_feature) {
                array_push(feature_positions, planet[fc]);
            }
        }
    }
    return feature_positions;
}

//returns 1 if feature found on given planet returns 0 if feature not found on planet
function planet_feature_bool(planet, search_feature) {
    var feature_count = array_length(planet);
    var feature_exists = false;
    if (feature_count > 0) {
        for (var fc = 0; fc < feature_count; fc++) {
            if (!is_array(search_feature)) {
                if (planet[fc].f_type == search_feature) {
                    feature_exists = true;
                }
            } else {
                feature_exists = array_contains(search_feature, planet[fc].f_type);
            }
            if (feature_exists) {
                break;
            }
        }
    }
    return feature_exists;
}

//deletes all occurances of del_feature on planet
function delete_features(planet, del_feature) {
    var delete_Array = search_planet_features(planet, del_feature);
    if (array_length(delete_Array) > 0) {
        for (var d = 0; d < array_length(delete_Array); d++) {
            array_delete(planet, delete_Array[d], 1);
        }
    }
}

// returns 1 if an awake necron tomb iin system
function awake_necron_star(star) {
    for (var i = 1; i <= star.planets; i++) {
        if (awake_tomb_world(star.p_feature[i]) == 1) {
            return i;
        }
    }
    return 0;
}

// 1 active, 0 available to awaken, 2 absent or permanently sealed.
function awake_tomb_world(planet) {
    var _state = 2;
    var _indices = search_planet_features(planet,eP_FEATURES.NECRON_TOMB);
    for (var i = 0; i < array_length(_indices); i++) {
        var _site = planet[_indices[i]];
        if (_site.sealed) continue;
        if (_site.awake) return 1;
        _state = 0;
    }
    return _state;
}

// Seal the entire complex and cancel pending strikes, including after scripted closures.
function seal_tomb_world(planet) {
    var tombs = search_planet_features(planet, eP_FEATURES.NECRON_TOMB);
    if (array_length(tombs) > 0) {
        for (var tomb = 0; tomb < array_length(tombs); tomb++) {
            planet[tombs[tomb]].awake = 0;
            planet[tombs[tomb]].sealed = 1;
            planet[tombs[tomb]].strike_due = -1;
            planet[tombs[tomb]].player_hidden = 0;
            planet[tombs[tomb]].planet_display = "Sealed Necron Tomb";
            break;
        }
    }
}

//awakens a tomb world so necrons and necron fleets will spawn
function awaken_tomb_world(planet) {
    var tombs = search_planet_features(planet, eP_FEATURES.NECRON_TOMB);
    if (array_length(tombs) > 0) {
        for (var tomb = 0; tomb < array_length(tombs); tomb++) {
            if (!planet[tombs[tomb]].sealed && planet[tombs[tomb]].awake == 0) {
                planet[tombs[tomb]].awake = 1;
                planet[tombs[tomb]].planet_display = "Active Necron Tomb";
                break;
            }
        }
    }
}

// creates alerts for discovering features on a planet
function scr_planetary_feature(planet_num) {
    var plan_feat_count = array_length(p_feature[planet_num]);
    //need to iterate over features instead of just looking at first
    for (var f = 0; f < plan_feat_count; f++) {
        var feat = p_feature[planet_num][f];
        if (feat.player_hidden == 1) {
            feat.player_hidden = 0;
            var numeral_n = planet_numeral_name(planet_num, id);
            var lop = "";
            switch (feat.f_type) {
                case eP_FEATURES.SORORITAS_CATHEDRAL:
                    if (obj_controller.known[eFACTION.ECCLESIARCHY] == 0) {
                        obj_controller.known[eFACTION.ECCLESIARCHY] = 1;
                    }
                    lop = $"Sororitas Cathedral discovered on {numeral_n}.";
                    scr_alert("green", "feature", lop, x, y);
                    scr_event_log("", lop);
                    if (p_heresy[planet_num] > 10) {
                        p_heresy[planet_num] -= 10;
                    }
                    p_sisters[planet_num] = choose(2, 2, 3);
                    goo = 1;
                    break;
                case eP_FEATURES.NECRON_TOMB:
                    lop = $"Necron Tomb discovered on {numeral_n}.";
                    scr_alert("red", "feature", lop, x, y);
                    scr_event_log("red", lop);
                    break;
                case eP_FEATURES.ARTIFACT:
                    lop = $"Artifact discovered on {numeral_n}.";
                    scr_alert("green", "feature", lop, x, y);
                    scr_event_log("", lop);
                    break;
                case eP_FEATURES.STC_FRAGMENT:
                    lop = $"STC Fragment located on {numeral_n}.";
                    scr_alert("green", "feature", lop, x, y);
                    scr_event_log("", lop);
                    break;
                case eP_FEATURES.ANCIENT_RUINS:
                    lop = $"A {feat.ruins_size} Ancient Ruins discovered on {string(name)} {scr_roman(planet_num)}.";
                    scr_alert("green", "feature", lop, x, y);
                    scr_event_log("", lop);
                    break;
                case eP_FEATURES.CAVE_NETWORK:
                    lop = $"Extensive Cave Network discovered on {numeral_n}.";
                    scr_alert("green", "feature", lop, x, y);
                    scr_event_log("", lop);
                    break;
                case eP_FEATURES.ORKWARBOSS:
                    lop = $"Ork Warboss discovered on {numeral_n}.";
                    scr_alert("red", "feature", lop, x, y);
                    scr_event_log("red", lop);
                    break;
            }
        }
    }
}

function create_starship_event() {
    var star = scr_random_find(2, true, "", "");
    if (star == noone) {
        LOGGER.error("RE: couldn't find starship target");
        return false;
    } else {
        var planet = irandom(star.planets - 1) + 1;
        star.get_planet_data(planet).add_feature(eP_FEATURES.STARSHIP);
        scr_event_log("", "Ancient Starship discovered on " + string(star.name) + " " + scr_roman(planet) + ".", star.name);
    }
}

function ground_mission_leave_it_function() {
    // Not worth it, mang
    obj_controller.menu = 0;
    obj_controller.managing = 0;
    obj_controller.cooldown = 10;
    with (obj_ground_mission) {
        instance_destroy();
    }
    instance_destroy();
}

/// @self Struct.PlanetData
function discover_artifact_popup(feature) {
    obj_controller.menu = eMENU.DEFAULT;

    var pop = instance_create(0, 0, obj_popup);
    pop.image = "artifact";
    pop.title = "Artifact Located";
    pop.text = $"The Artifact has been located upon {name()}; its condition and class are unlikely to be determined until returned to the ship. What is thy will?";
    pop.target_comp = current_owner;

    if ((origional_owner == 3) && (current_owner > 5)) {
        if (pdf > 0) {
            current_owner = eFACTION.MECHANICUS;
        }
    }

    var _take_arti = {
        str1: "Swiftly take the Artifact",
        choice_func: ground_forces_collect_artifact,
    };
    if ((current_owner >= eFACTION.TYRANIDS) || ((current_owner == eFACTION.ORK) && (pdf <= 0))) {
        pop.add_option([{str1: "Let it be", choice_func: ground_mission_leave_it_function}, _take_arti]);
    } else {
        var _opt1 = "Request audience with the ";
        switch (current_owner) {
            case eFACTION.PLAYER:
            case eFACTION.IMPERIUM:
                _opt1 += "Planetary Governor";
                pop.add_option({
                    str1: "Gift the Artifact to the Sector Commander.",
                    choice_func: function() {
                        gift_artifact(eFACTION.IMPERIUM, false);
                        instance_destroy();
                    },
                });
                break;
            case eFACTION.MECHANICUS:
                _opt1 += "Mechanicus";
                pop.add_option({str1: "Let it be.  The Mechanicus' wrath is not lightly provoked.", choice_func: ground_mission_leave_it_function});
                break;
            case eFACTION.INQUISITION:
                _opt1 += "Inquisition";
                pop.add_option({choice_func: ground_mission_leave_it_function, str1: "Let it be.  The Inquisition's wrath is not lightly provoked."});
                break;
            case eFACTION.ECCLESIARCHY:
                _opt1 += "Ecclesiarchy";
                pop.add_option({
                    str1: "Gift the Artifact to the Ecclesiarchy.",
                    choice_func: function() {
                        gift_artifact(eFACTION.ECCLESIARCHY, false);
                        instance_destroy();
                    },
                });
                break;
            case eFACTION.ELDAR:
                _opt1 += "Eldar";
                pop.add_option({
                    str1: "Gift the Artifact to the Eldar.",
                    choice_func: function() {
                        gift_artifact(eFACTION.ELDAR, false);
                        instance_destroy();
                    },
                });
                break;
            case eFACTION.TAU:
                _opt1 += "Tau";
                pop.add_option({
                    str1: "Gift the Artifact to the Tau Empire.",
                    choice_func: function() {
                        gift_artifact(eFACTION.TAU, false);
                        instance_destroy();
                    },
                });
                break;
        }
        _opt1 += " regarding the Artifact.";
        pop.add_option([{str1: _opt1, choice_func: governor_negotiate_artifact}, _take_arti]);
    }
}

/// @self Asset.GMObject.obj_star_select
function planet_selection_action() {
    var xx = camera_get_view_x(view_camera[0]);
    var yy = camera_get_view_y(view_camera[0]);
    if (instance_exists(target)) {
        if (loading) {
            obj_controller.selecting_planet = 0;
        }
        for (var i = 0; i < target.planets; i++) {
            var planet_draw = c_white;
            if (mouse_distance_less(159 + (i * 41), 287, 22)) {
                obj_controller.selecting_planet = i + 1;
                if (p_data.planet != obj_controller.selecting_planet) {
                    p_data = target.get_planet_data(obj_controller.selecting_planet);
                    buttons_selected = false;
                }

                try {
                    p_data.planet_selection_logic();
                } catch (_exception) {
                    ERROR_HANDLER.handle_exception(_exception);
                    instance_destroy();
                }
            }
            xxx = 159 + (i * 41);
            if (target.craftworld == 0 && target.space_hulk == 0) {
                var sel_plan = i + 1;
                var planet_frame = 0;
                with (target) {
                    planet_frame = scr_planet_image_numbers(p_type[sel_plan]);
                }
                draw_sprite_ext(spr_planets, planet_frame, xxx, 287, 1, 1, 0, planet_draw, 0.9);

                draw_set_color(global.star_name_colors[target.p_owner[sel_plan]]);

                draw_text(xxx, 255, scr_roman(sel_plan));
            }
        }
        if (target.craftworld || target.space_hulk) {
            obj_controller.selecting_planet = 1;
        }
        x = target.x;
        y = target.y;
    }
}

/// @self Struct.PlanetData
function check_for_stc_grab_mission() {
    // STC Grab
    if (has_feature(eP_FEATURES.STC_FRAGMENT)) {
        var _techs = 0, _mech_techs = 0;
        var _units = obj_controller.display_unit;
        for (var frag = 0; frag < array_length(_units); frag++) {
            if (obj_controller.man[frag] == "man" && obj_controller.man_sel[frag] == 1) {
                var _unit = _units[frag];
                if (_unit.IsSpecialist(SPECIALISTS_TECHMARINES)) {
                    _techs += 1;
                }
                if (obj_controller.ma_role[frag] == "Techpriest") {
                    _mech_techs += 1;
                }
            }
        }
        var arti = instance_create(system.x, system.y, obj_ground_mission); // Unloading / artifact crap
        arti.num = planet;
        arti.loc = system.name;
        arti.pdata = self;
        arti.managing = obj_controller.managing;
        arti.techs = _techs;
        arti.mech_techs = _mech_techs;
        discover_stc_fragment_popup(_techs, _mech_techs);
        with (arti) {
            setup_planet_mission_group();
        }
    }
}

/// @self Struct.PlanetData
function discover_stc_fragment_popup(techies, mechanicus_reps) {
    var _owner = current_owner;
    obj_controller.menu = eMENU.DEFAULT;
    var pop = instance_create(0, 0, obj_popup);
    pop.image = "stc";
    pop.title = "STC Fragment Located";

    var options = [];

    if (_owner == eFACTION.MECHANICUS) {
        var _text = $"An STC Fragment upon {name()} appears to be located deep within a Mechanicus Vault";
        if (mechanicus_reps > 0) {
            pop.text = $"{_text}. The present Tech Priests stress they will not condone a mission to steal the STC Fragment.";
        } else if (techies > 0) {
            pop.text = $"{_text}. Taking it may be seen as an act of war. What is thy will?";
            pop.add_option({str1: "Attempt to steal the STC Fragment.", choice_func: remove_stc_from_planet}); // TODO: Fix this option, as it crashes the game when the battle starts);
        } else {
            pop.text = $"{_text}. Taking it may be seen as an act of war. The ground team has no Techmarines, so you have no choice but to leave it be.";
        }
    } else {
        var _text = $"An STC Fragment appears to be located upon {name()}";
        if (techies > 0) {
            array_push(options, {str1: "Swiftly take the STC Fragment.", choice_func: remove_stc_from_planet});
            if (mechanicus_reps == 0) {
                pop.text = $"{_text}; what it might contain is unknown. Your {obj_ini.player_role_data[eROLE.TECHMARINE].role}s wish to reclaim, identify, and put it to use immediately. What is thy will?";
            } else {
                pop.text = $"{_text}. Your {obj_ini.player_role_data[eROLE.TECHMARINE].role}s wish to reclaim, identify, and put it to use immediately, and the Tech Priests wish to send it to the closest forge world. What is thy will?";
            }
        } else if (mechanicus_reps > 0) {
            pop.text = $"{_text}; what it might contain is unknown. The present Tech Priests wish to send it to Mars, and refuse to take the device off-world otherwise.";
        } else {
            pop.text = $"{_text}; what it might contain is unknown. The ground team has no {obj_ini.player_role_data[eROLE.TECHMARINE].role}s or Tech Priests, so you have no choice but to leave it be or notify the Mechanicus about its location.";
        }

        var _trade = new TradeAttempt(eFACTION.MECHANICUS);
        if (_trade.find_trade_locations()) {
            array_push(options, {str1: "Send it to the Adeptus Mechanicuss.", choice_func: send_stc_to_adeptus_mech});
        }
    }
    array_push(options, {str1: "Leave it.", choice_func: ground_mission_leave_it_function});

    pop.add_option(options);
}

/// @self Struct.PlanetData
function check_for_artifact_grab_mission() {
    if (has_feature(eP_FEATURES.ARTIFACT)) {
        var artifact = instance_create(system.x, system.y, obj_ground_mission); // Unloading / artifact crap
        artifact.num = planet;
        artifact.loc = obj_controller.selecting_location;
        artifact.managing = obj_controller.managing;
        artifact.pdata = self;
        with (artifact) {
            setup_planet_mission_group();
        }
        discover_artifact_popup(get_features(eP_FEATURES.ARTIFACT)[0]);
    }
}

/// @self Asset.GMObject.obj_ground_mission
function ground_forces_collect_artifact() {
    with (obj_ground_mission) {
        scr_return_ship(pdata.system.name, self, pdata.planet);

        var ship_id = get_valid_player_ship("", loc);

        var last_artifact = scr_add_artifact("random", "random", 4, loc, ship_id);

        var mission = "bad";
        var mission_roll = irandom(100) + 1;
        if (scr_has_adv("Ambushers")) {
            mission_roll -= 15;
        }
        if (mission_roll <= 60) {
            mission = "good";
        }
        if (pdata.planet_type == "Dead") {
            mission = "good";
        }

        var pop = instance_create(0, 0, obj_popup);
        pop.image = "artifact_recovered";
        pop.title = "Artifact Recovered!";

        if (mission == "good") {
            pop.text = $"Your marines quickly converge upon the Artifact and remove it, before local forces have any idea of what is happening.##";
            pop.text += $"It has been stowed away upon {loc}.  It appears to be a {fetch_artifact(last_artifact).get_type_name()} but should be brought home and identified posthaste.";
            scr_event_log("", "Artifact has been forcibly recovered.");

            if (pdata.planet_type != "Dead") {
                if (pdata.current_owner == 2) {
                    obj_controller.disposition[2] -= 1;
                }
                if (pdata.current_owner == eFACTION.MECHANICUS) {
                    obj_controller.disposition[3] -= 10;
                }
                if (pdata.current_owner == 4) {
                    obj_controller.disposition[4] -= max(obj_controller.disposition[4] / 4, 10);
                }
                if (pdata.current_owner == 5) {
                    obj_controller.disposition[5] -= 3;
                }
                if (pdata.current_owner == 8) {
                    obj_controller.disposition[8] -= 3;
                }
            }
        }
        if (mission == "bad") {
            pop.text = "Your marines converge upon the Artifact; resistance is light and easily dealt with.  After a brief firefight the Artifact is retrieved.##";
            pop.text += $"It has been stowed away upon {loc}.  It appears to be a " + string(fetch_artifact(last_artifact).get_type_name()) + " but should be brought home and identified posthaste.";
            scr_event_log("red", "Artifact forcibly recovered.  Collateral damage is caused.");

            if (pdata.current_owner == 2) {
                obj_controller.disposition[2] -= 2;
            }
            if (pdata.current_owner == eFACTION.MECHANICUS) {
                obj_controller.disposition[3] -= max(obj_controller.disposition[3] / 3, 20);
            }
            if (pdata.current_owner == 4) {
                obj_controller.disposition[4] -= max(obj_controller.disposition[4] / 3, 20);
            }
            if (pdata.current_owner == 5) {
                obj_controller.disposition[5] -= max(obj_controller.disposition[3] / 4, 15);
            }
            if (pdata.current_owner == 6) {
                obj_controller.disposition[6] -= 15;
            }
            if (pdata.current_owner == 8) {
                obj_controller.disposition[8] -= 8;
            }

            if (pdata.current_owner >= 3 && pdata.current_owner <= 6) {
                scr_audience(pdata.current_owner, "artifact_angry");
            }
        }

        if (scr_has_adv("Tech-Scavengers")) {
            var _loot = new CountingMapEquipment();

            if (pdata.origional_owner == 2) {
                _loot.add("Meltagun", choose(2, 3, 4));
                _loot.add("Flamer", choose(2, 3, 4));
                _loot.add(choose("Power Fist", "Chainsword", "Bolt Pistol"), irandom_range(2, 5));
            } else if (pdata.origional_owner == eFACTION.MECHANICUS) {
                _loot.add("Plasma Pistol", choose(1, 2));
                _loot.add("Power Armour", choose(2, 3, 4));
                _loot.add(choose("Servo-arm", "Bionics"), irandom_range(2, 4));
            } else if (pdata.origional_owner == 5) {
                _loot.add("Flamer", irandom_range(3, 6));
                _loot.add("Heavy Flamer", irandom_range(1, 3));
                _loot.add(choose("Chainsword", "Bolt Pistol"), irandom_range(2, 5));
            }

            if (!_loot.is_empty()) {
                pop.text += "##While they're at it your Battle Brothers also find ";
                pop.text += _loot.get_custom_string();
                pop.text += ".";
                _loot.add_to_armoury();
            }
        }

        with (obj_star_select) {
            instance_destroy();
        }
        with (obj_fleet_select) {
            instance_destroy();
        }
        pdata.delete_feature(eP_FEATURES.ARTIFACT);

        corrupt_artifact_collectors(last_artifact);

        obj_controller.trading_artifact = 0;
        clear_diplo_choices();
        obj_controller.menu = 0;
        instance_destroy();
    }
    instance_destroy();
}

function governor_negotiate_artifact() {
    with (obj_ground_mission) {
        if (pdata.current_owner == 2) {
            scr_return_ship(pdata.system.name, self, pdata.planet);

            var i = 0;
            var ship_id = get_valid_player_ship("", loc);

            i = 0;
            plan = instance_nearest(x, y, obj_star);
            var last_artifact = scr_add_artifact("random", "random", 4, pdata.system.name, ship_id);

            obj_popup.image = "artifact_recovered";
            obj_popup.title = "Artifact Recovered!";
            obj_popup.text = $"The Planetary Governor hands over the Artifact without asking for compensation.##It has been safely stowed away upon {loc}.  It appears to be a {fetch_artifact(last_artifact).get_type_name()} but should be brought home and identified posthaste.";
            with (obj_star_select) {
                instance_destroy();
            }
            with (obj_fleet_select) {
                instance_destroy();
            }
            pdata.delete_feature(eP_FEATURES.ARTIFACT);
            with (obj_popup) {
                reset_popup_options();
            }
            scr_event_log("", "Planetary Governor hands over Artifact.");

            corrupt_artifact_collectors(last_artifact);

            obj_controller.trading_artifact = 0;
            instance_destroy();
        } else {
            scr_toggle_diplomacy();
            obj_controller.cooldown = 10;
            obj_controller.diplomacy = pdata.current_owner;
            obj_controller.trading_artifact = 1;
            with (obj_controller) {
                scr_dialogue("artifact");
            }
            instance_destroy(obj_popup);
        }
    }
}

function remove_stc_from_planet() {
    with (obj_ground_mission) {
        var mission = "bad";
        var mission_roll = floor(random(100)) + 1;

        if (scr_has_adv("Ambushers")) {
            mission_roll -= 15;
        }
        if (pdata.current_owner == eFACTION.MECHANICUS) {
            mission_roll += 20;
        }
        if (mission_roll <= 60) {
            mission = "good";
        }
        if (pdata.planet_type == "Dead") {
            mission = "good";
        }

        var pop = instance_create(0, 0, obj_popup);
        pop.image = "artifact_recovered";
        pop.title = "STC Recovered!";

        if (pdata.origional_owner != 3 || pdata.planet_type != "Forge") {
            pop.text = "Your forces descend beneath the surface of the planet, delving deep into an ancient tomb.  Automated defenses and locks are breached.##";
            pop.text += "The STC Fragment has been safely stowed away, and is ready to be decrypted or gifted at your convenience.";
            scr_return_ship(pdata.system.name, self, pdata.planet);
        }

        if (mission == "good" && pdata.origional_owner == 3 && pdata.planet_type == "Forge") {
            pop.text = "Your forces descend into the vaults of the Mechanicus Forge, bypassing sentries, automated defenses, and blast doors on the way.##";
            pop.text += "The STC Fragment has been safely recovered and stowed away.  It is ready to be decrypted or gifted at your convenience.";
            scr_return_ship(pdata.system.name, self, pdata.planet);
        }
        if (mission == "bad" && pdata.origional_owner == eFACTION.MECHANICUS && pdata.planet_type == "Forge") {
            pop.image = "thallax";
            pop.text = "Your forces descend into the vaults of the Mechanicus Forge.  Sentries, automated defenses, and blast doors stand in their way.##";
            pop.text += "Half-way through the mission a small army of Praetorian Servitors and Skitarii bear down upon your men.  The Mechanicus guards seem to be upset.";

            if (pdata.current_owner == eFACTION.MECHANICUS) {
                alter_disposition(eFACTION.MECHANICUS, -40);
            }

            if (pdata.current_owner > 3 && pdata.current_owner <= 6) {
                scr_audience(pdata.current_owner, "artifact_angry");
            }
            if (pdata.current_owner == eFACTION.MECHANICUS && obj_controller.faction_status[eFACTION.MECHANICUS] != "War") {
                scr_audience(pdata.current_owner, "declare_war", -20);
            }

            // Start battle
            pop.battle_special = 3.1;
            obj_controller.trading_artifact = 0;
            clear_diplo_choices();
            obj_controller.menu = 0;
            pop.pdata = pdata;
            var _mech_battle = method(obj_popup, function() {
                var _p_data = pdata;
                var _roster = new Roster();
                with (_roster) {
                    roster_location = _p_data.system.name;
                    roster_planet = _p_data.planet;
                    determine_full_roster();
                    only_locals();
                    update_roster();
                }
                if (!array_length(_roster.selected_units)) {
                    instance_destroy();
                    LOGGER.error("no forces found for mechanicus battle");
                    exit;
                }
                // show_message(string(obj_popup.loc)+": planet name, "+string(loc)+", "+string(planet));

                instance_create(0, 0, obj_ncombat);
                obj_ncombat.enemy = eFACTION.MECHANICUS;
                obj_ncombat.battle_object = _p_data.system;
                obj_ncombat.battle_loc = _p_data.system.name;
                obj_ncombat.battle_id = _p_data.planet;
                obj_ncombat.fortified = 5;
                obj_ncombat.battle_special = "mech_stc";
                obj_ncombat.threat = 4;
                obj_ncombat.formation_set = 3;

                instance_deactivate_all_safe();
                instance_activate_object(obj_ncombat);
                instance_activate_object(obj_pnunit);
                setup_battle_formations();
                _roster.add_to_battle();
                delete _roster;
                instance_destroy();
                exit;
            });
            pop.replace_options({str1: "To Battle!", choice_func: _mech_battle});
            exit;
        }

        if (scr_has_adv("Tech-Scavengers")) {
            var _loot = new CountingMapEquipment();

            if (pdata.origional_owner == 2) {
                _loot.add("Meltagun", choose(2, 3, 4));
                _loot.add("Flamer", choose(2, 3, 4));
                _loot.add(choose("Power Fist", "Chainsword", "Bolt Pistol"), irandom_range(2, 5));
            } else if (pdata.origional_owner == eFACTION.MECHANICUS) {
                _loot.add("Plasma Pistol", choose(1, 2));
                _loot.add("Power Armour", choose(2, 3, 4));
                _loot.add(choose("Servo-arm", "Bionics"), irandom_range(2, 4));
            } else if (pdata.origional_owner == 5) {
                _loot.add("Flamer", irandom_range(3, 6));
                _loot.add("Heavy Flamer", irandom_range(1, 3));
                _loot.add(choose("Chainsword", "Bolt Pistol"), irandom_range(2, 5));
            }

            if (!_loot.is_empty()) {
                pop.text += "##While they're at it your Battle Brothers also find ";
                pop.text += _loot.get_custom_string();
                pop.text += ".";
                _loot.add_to_armoury();
            }
        }

        with (obj_star_select) {
            instance_destroy();
        }
        with (obj_fleet_select) {
            instance_destroy();
        }
        pdata.delete_feature(eP_FEATURES.STC_FRAGMENT);
        scr_add_stc_fragment(); // STC here

        obj_controller.trading_artifact = 0;
        clear_diplo_choices();
        obj_controller.menu = 0;
        instance_destroy();
    }
    instance_destroy();
}

function receive_artifact_in_discussion() {
    scr_return_ship(loc, self, num);

    var ship_id = get_valid_player_ship("", loc);
    var plan = instance_nearest(x, y, obj_star);
    var last_artifact = scr_add_artifact("random", "random", 4, loc, ship_id);

    var pop = instance_create(0, 0, obj_popup);
    pop.image = "artifact_recovered";
    pop.title = "Artifact Recovered!";
    pop.text = $"The Artifact has been safely stowed away upon {loc}.  It appears to be a {fetch_artifact(last_artifact).get_type_name()} but should be brought home and identified posthaste.";
    with (obj_star_select) {
        instance_destroy();
    }
    with (obj_fleet_select) {
        instance_destroy();
    }
    delete_features(plan.p_feature[num], eP_FEATURES.ARTIFACT);
    scr_event_log("", "Artifact recovered.");

    corrupt_artifact_collectors(last_artifact);

    obj_controller.trading_artifact = 0;
    clear_diplo_choices();
    instance_destroy();
}

function send_stc_to_adeptus_mech() {
    with (obj_ground_mission) {
        var _trade = new TradeAttempt(eFACTION.MECHANICUS);
        _trade.find_trade_locations();
        _trade.demand_options = [];
        _trade.offer_options = [];
        _trade.new_demand_buttons(0, "Requisition", "req");
        _trade.demand_options[0].number = 500;
        _trade.successful_trade_attempt();

        var _target_planet = instance_nearest(x, y, obj_star);
        pdata.delete_feature(eP_FEATURES.STC_FRAGMENT);

        scr_return_ship(pdata.system.name, self, pdata.planet);

        with (obj_star_select) {
            instance_destroy();
        }
        with (obj_fleet_select) {
            instance_destroy();
        }

        scr_toggle_diplomacy();
        obj_controller.diplomacy = 3;
        obj_controller.force_goodbye = 5;

        var _current = obj_controller.disposition[eFACTION.MECHANICUS];
        var _increment = 0;

        if (_current <= 10) {
            _increment = 5;
        } else if (_current <= 30) {
            _increment = 7;
        } else if (_current <= 50) {
            _increment = 9;
        } else {
            _increment = 11;
        }

        if (_increment > 0) {
            alter_disposition(eFACTION.MECHANICUS, _increment);
        }
        with (obj_controller) {
            scr_dialogue("stc_thanks");
        }
        instance_destroy();
    }
}

// Strike operations share this original project resource for older IDE manifests.
// Persistent campaign state lives on PlanetFeature. Only turn-end owns live unit references.
function strike_feature(_star, _p, _kind) {
    var _list = _star.p_feature[_p];
    for (var i = 0; i < array_length(_list); i++) {
        if (is_struct(_list[i]) && _list[i].f_type == _kind) return _list[i];
    }
    return undefined;
}

// The site owns the record. Never put instance IDs, squad references or
// generated methods in it: PlanetFeature.load_json_data restores plain data.
function strike_commander(_site) {
    if (!is_struct(_site)) return undefined;
    if (struct_exists(_site,"commander") && is_struct(_site.commander)) return _site.commander;
    var _rank = "";
    var _name = "";
    var _zone = 5;
    var _primary = false;
    if (_site.f_type == eP_FEATURES.SYNAPSE_NEST || _site.f_type == eP_FEATURES.CAPILLARY_TOWERS || _site.f_type == eP_FEATURES.RECLAMATION_POOLS) {
        _rank = _site.f_type == eP_FEATURES.SYNAPSE_NEST ? "Hive Tyrant" : "Tyranid Prime";
        var _brood = ["Rift","Bone","Void","Night","Star","Ash","Blood","Storm"];
        var _epithet = ["reaver","render","maw","stalker","eater","claw","fang","scourge"];
        _name = _brood[irandom(7)] + _epithet[irandom(7)];
    } else if (_site.f_type == eP_FEATURES.RELIC_VAULT) {
        _rank = "Desecrator";
        var _names = ["Varkos","Mordrek","Zathul","Kalvek","Torvath","Sevran","Azrak","Urvos"];
        _name = _names[irandom(7)];
    } else if (_site.f_type == eP_FEATURES.TAU_COMMAND_POST) {
        _rank = "Shas'el";
        _name = global.name_generator.GenerateComposite("tau",true);
    } else if (_site.f_type == eP_FEATURES.NECRON_TOMB) {
        _rank = "Cryptek";
        var _stem = ["Ankh","Khep","Szar","Nek","Thot","Imen","Oph","Zer"];
        var _ending = ["otek","akh","ekh","ekhet","rekh","oth","yr","amun"];
        _name = _stem[irandom(7)] + _ending[irandom(7)];
    } else if (_site.f_type == eP_FEATURES.ORKWARBOSS) {
        _primary = true;
        _rank = "Warboss";
        _name = _site.name;
    } else if (_site.f_type == eP_FEATURES.ORKSTRONGHOLD) {
        _rank = "Boss Nob";
        _name = struct_exists(_site,"strike_name") ? _site.strike_name : global.name_generator.GenerateComposite("ork",false);
        _zone = 4;
    } else if (_site.f_type == eP_FEATURES.GENE_STEALER_CULT) {
        _rank = irandom(1) == 0 ? "Broodlord" : "Magus";
        var _first = ["Veyr","Syth","Oth","Mal","Kyr","Xel","Thess","Nyr"];
        var _last = ["ax","is","an","ek","oth","aal","ith","us"];
        _name = _first[irandom(7)] + _last[irandom(7)];
        _zone = 2;
    } else if (_site.f_type == eP_FEATURES.CHAOS_GATE) {
        _rank = struct_exists(_site,"summons") && _site.summons == "Daemons" ? "Herald" : "Arch-Heretic";
        var _prefix = ["Vor","Kel","Thar","Zul","Kaer","Mor","Vex","Az"];
        var _suffix = ["gath","mord","vane","dros","zek","rak","thul","kesh"];
        _name = _prefix[irandom(7)] + _suffix[irandom(7)];
    } else return undefined;
    _site.commander = {rank:_rank, name:_name, primary:_primary, zone:_zone,
        first_seen:obj_controller.turn, last_strike:-1, escapes:0, kills:0, status:"Active"};
    return _site.commander;
}

function strike_command_site(_star,_p,_enemy) {
    if (_enemy == eFACTION.TAU) return strike_feature(_star,_p,eP_FEATURES.TAU_COMMAND_POST);
    if (_enemy == eFACTION.NECRONS) {
        var _sites = _star.p_feature[_p];
        for (var i = 0; i < array_length(_sites); i++) {
            var _tomb = _sites[i];
            if (is_struct(_tomb) && _tomb.f_type == eP_FEATURES.NECRON_TOMB && _tomb.awake && !_tomb.sealed) return _tomb;
        }
        return undefined;
    }
    if (_enemy == eFACTION.ORK) {
        var _hold = strike_feature(_star,_p,eP_FEATURES.ORKSTRONGHOLD);
        if (is_struct(_hold)) return _hold;
        return strike_feature(_star,_p,eP_FEATURES.ORKWARBOSS);
    }
    if (_enemy == eFACTION.TYRANIDS) {
        var _cult = strike_feature(_star,_p,eP_FEATURES.GENE_STEALER_CULT);
        if (is_struct(_cult)) return _cult;
        var _nest = strike_feature(_star,_p,eP_FEATURES.SYNAPSE_NEST);
        if (is_struct(_nest)) return _nest;
        var _tower = strike_feature(_star,_p,eP_FEATURES.CAPILLARY_TOWERS);
        if (is_struct(_tower)) return _tower;
        return strike_feature(_star,_p,eP_FEATURES.RECLAMATION_POOLS);
    }
    if (_enemy == eFACTION.CHAOS || _enemy == eFACTION.HERETICS) {
        var _gate = strike_feature(_star,_p,eP_FEATURES.CHAOS_GATE);
        if (is_struct(_gate)) return _gate;
        return strike_feature(_star,_p,eP_FEATURES.RELIC_VAULT);
    }
    return undefined;
}

function strike_commander_label(_c) {
    return _c.rank + " " + _c.name;
}

function strike_command_contact(_star,_p,_enemy) {
    var _site = strike_command_site(_star,_p,_enemy);
    if (!is_struct(_site)) return "";
    // Concealed cults remain secret until exposed by investigation or defeat.
    if (struct_exists(_site,"player_hidden") && _site.player_hidden) return "";
    if (struct_exists(_site,"hiding") && _site.hiding) return "";
    var _c = strike_commander(_site);
    return strike_commander_label(_c) + (_c.escapes > 0 ? " / Escapes: " + string(_c.escapes) : "");
}

function strike_command_history(_c) {
    return strike_commander_label(_c) + " | First seen T" + string(_c.first_seen)
        + " | Escapes " + string(_c.escapes) + " | Marines lost " + string(_c.kills);
}

function strike_pending(_star,_p,_kind) {
    var _feat = _kind == eP_FEATURES.NECRON_TOMB ? strike_command_site(_star,_p,eFACTION.NECRONS) : strike_feature(_star,_p,_kind);
    return is_struct(_feat) && struct_exists(_feat,"strike_due") && _feat.strike_due >= 0;
}

function strike_support(_star, _p, _enemy) {
    return (_enemy == eFACTION.CHAOS || _enemy == eFACTION.HERETICS)
        && planet_feature_bool(_star.p_feature[_p], eP_FEATURES.CHAOS_GATE);
}

// Natural gates begin with mortal worshippers. Existing gates keep their old
// Marine reinforcement cycle through the constructor default on save load.
function strike_ritual_notice(_star,_p,_text) {
    if (_star.vision > 0) scr_event_log("red",_star.name + " " + scr_roman(_p) + " | " + _text,_star.name);
}

function strike_disrupt(_star,_p) {
    if (_star.p_chaos[_p] > 0 || !planet_feature_bool(_star.p_feature[_p],eP_FEATURES.CHAOS_SHRINE)) return;
    delete_features(_star.p_feature[_p],eP_FEATURES.CHAOS_SHRINE);
    strike_ritual_notice(_star,_p,"The cult has fallen. The summoning failed.");
}

function strike_host(_star,_p) {
    if (_star.p_demons[_p] <= 0) return false;
    var _gate = strike_feature(_star,_p,eP_FEATURES.CHAOS_GATE);
    return is_struct(_gate) && struct_exists(_gate,"summons") && _gate.summons == "Daemons";
}

function strike_wave(_star,_p,_gate,_turn) {
    if (_turn < _gate.next_wave || (struct_exists(_gate,"strike_due") && _gate.strike_due >= 0)) return;
    _gate.next_wave = _turn + 4;
    if (_gate.summons == "Daemons") {
        if (_star.p_demons[_p] >= 6) return;
        _star.p_demons[_p] = min(6,_star.p_demons[_p] + 1);
    } else {
        if (_star.p_traitors[_p] >= 6) return;
        _star.p_traitors[_p] = min(6,_star.p_traitors[_p] + 1);
    }
    strike_ritual_notice(_star,_p,_gate.summons + " emerged through the Chaos Gate.");
}

function strike_gate_tick(_star,_p,_turn) {
    if (is_struct(strike_feature(_star,_p,eP_FEATURES.RELIC_VAULT))) return;
    var _gate = strike_feature(_star,_p,eP_FEATURES.CHAOS_GATE);
    var _site = strike_feature(_star,_p,eP_FEATURES.CHAOS_SHRINE);
    var _invalid = array_contains(["Dead","Space Hulk","Daemon"],_star.p_type[_p]);
    if (is_struct(_site) && (_invalid || is_struct(_gate) || _star.p_demons[_p] > 0
        || planet_feature_bool(_star.p_feature[_p],eP_FEATURES.DAEMONIC_INCURSION))) {
        delete_features(_star.p_feature[_p],eP_FEATURES.CHAOS_SHRINE);
        _site = undefined;
    }
    if (_invalid) return;
    if (is_struct(_gate)) {
        strike_wave(_star,_p,_gate,_turn);
        return;
    }
    if (variable_instance_exists(_star,"cult_ward") && _star.cult_ward[$ string(_p)] == _turn) return;
    var _cult = _star.p_chaos[_p];
    if (_cult <= 0) {
        if (is_struct(_site)) strike_disrupt(_star,_p);
        return;
    }
    if (!is_struct(_site)) {
        if (_star.p_demons[_p] > 0 || planet_feature_bool(_star.p_feature[_p],eP_FEATURES.DAEMONIC_INCURSION)
            || (_cult < 2 && _star.p_heresy[_p] < 60) || irandom(99) >= 5) return;
        _site = _star.get_planet_data(_p).add_feature(eP_FEATURES.CHAOS_SHRINE);
        _site.ritual_at = _turn + 2;
        return;
    }
    if (_turn < _site.ritual_at) return;
    if (!_site.chanting) {
        _site.chanting = true;
        _site.player_hidden = 0;
        _site.planet_display = "Summoning Ritual";
        _site.ritual_at = _turn + 3;
        _site.summons = irandom(99) < (_star.p_heresy[_p] >= 80 ? 65 : 35) ? "Daemons" : "Chaos Space Marines";
        strike_ritual_notice(_star,_p,"Heretics are summoning " + _site.summons + ". Eliminate the cult within three turns.");
        return;
    }
    var _summons = _site.summons;
    delete_features(_star.p_feature[_p],eP_FEATURES.CHAOS_SHRINE);
    _gate = _star.get_planet_data(_p).add_feature(eP_FEATURES.CHAOS_GATE);
    _gate.summons = _summons;
    strike_wave(_star,_p,_gate,_turn);
}

// A summoned host uses its own planetary pool. Legacy ruin daemons retain
// their scripted encounters. Both ordinary Chaos forces remain targetable.
function strike_host_army(_strength) {
    var _n = clamp(ceil(_strength),1,6);
    var _cols = [
        {distance:0,enemies:[{name:"Bloodletter",number:20*_n},{name:"Daemonette",number:10*_n}]},
        {distance:20,enemies:[{name:"Pink Horror",number:12*_n},{name:"Plaguebearer",number:12*_n}]}
    ];
    if (_n >= 3) array_push(_cols,{distance:40,enemies:[{name:"Soul Grinder",number:floor(_n/2)}]});
    if (_n >= 5) array_push(_cols,{distance:50,enemies:[{name:"Greater Daemon of Khorne",number:1}]});
    return {threat:_n,cols:_cols};
}

function strike_mark(_star, _p, _enemy, _fleet = noone) {
    if (_enemy == eFACTION.CHAOS) strike_disrupt(_star,_p);
    var _feat = strike_command_site(_star,_p,_enemy);
    if (_enemy == eFACTION.TYRANIDS) {
        if (_star.p_tyranids[_p] > 0 || _star.p_type[_p] == "Dead") return false;
        if (!is_struct(_feat)) {
            if (_star.p_owner[_p] != eFACTION.TYRANIDS && _star.p_influence[_p][eFACTION.TYRANIDS] < 25) return false;
            _feat = _star.get_planet_data(_p).add_feature(eP_FEATURES.SYNAPSE_NEST);
        }
        // Older saves used the hidden default feature constructor for these sites.
        if (_feat.f_type == eP_FEATURES.CAPILLARY_TOWERS) _feat.planet_display = "Capillary Towers";
        if (_feat.f_type == eP_FEATURES.RECLAMATION_POOLS) _feat.planet_display = "Reclamation Pools";
    }
    if (_enemy == eFACTION.CHAOS || _enemy == eFACTION.HERETICS) {
        if (_star.p_traitors[_p]+_star.p_chaos[_p]+_star.p_demons[_p] > 0) return false;
        if (!is_struct(_feat)) {
            if (_star.p_type[_p] == "Dead") return false;
            var _cache = strike_feature(_star,_p,eP_FEATURES.ARTIFACT);
            if (!is_struct(_cache) && _star.p_owner[_p] != eFACTION.CHAOS && _star.p_owner[_p] != eFACTION.HERETICS) return false;
            // Convert an existing find in place so ordinary salvage cannot also award it.
            if (is_struct(_cache)) {
                _feat = _cache;
                _feat.f_type = eP_FEATURES.RELIC_VAULT;
                _feat.planet_display = "Desecrated Reliquary";
            } else _feat = _star.get_planet_data(_p).add_feature(eP_FEATURES.RELIC_VAULT);
            var _titles = ["Oath","Vigil","Wrath","Mercy","Light","Aegis","Judgement","Honour"];
            _feat.relic_name = _titles[irandom(7)] + " of " + _star.name + " " + scr_roman(_p);
        }
    }
    if (_enemy == eFACTION.TAU) {
        if (_star.p_tau[_p] > 0 || _star.p_type[_p] == "Dead") return false;
        // A surviving command post remains a target after planetary ownership changes.
        if (!is_struct(_feat)) {
            if (_star.p_owner[_p] != eFACTION.TAU) return false;
            _feat = _star.get_planet_data(_p).add_feature(eP_FEATURES.TAU_COMMAND_POST);
        }
    }
    if (!is_struct(_feat)) return false;
    if (_enemy == eFACTION.NECRONS && _star.p_necrons[_p] >= 3) return false;
    if (_enemy == eFACTION.ORK && _star.p_orks[_p] > 0) return false;
    if (struct_exists(_feat,"strike_due") && _feat.strike_due >= 0) return true;
    // The last surface defenders retreat underground until the strike is resolved.
    if (_enemy == eFACTION.NECRONS) {
        _feat.tomb_reserve = _star.p_necrons[_p];
        _star.p_necrons[_p] = 0;
    }
    strike_commander(_feat);
    _feat.strike_due = obj_controller.turn;
    _feat.strike_limit = obj_controller.turn + 3;
    _feat.strike_party = [];
    _feat.strike_command = "";
    _feat.strike_captain = "";
    _feat.strike_policy = 0;
    _feat.strike_purge = false;
    if (instance_exists(_fleet)) {
        _feat.strike_party = _fleet.op_party;
        _feat.strike_command = _fleet.command_title;
        _feat.strike_captain = _fleet.command_uid;
        _feat.strike_policy = _fleet.strike_policy;
        _feat.strike_purge = _fleet.op_order == "Purge enemies";
    }
    _feat.player_hidden = 0;
    if (_enemy == eFACTION.TYRANIDS) _feat.hiding = false;
    if (_feat.strike_command != "") _feat.strike_limit = obj_controller.turn;
    return true;
}

// Group deployed survivors by their actual squad, even when equipment differs.
function strike_roster(_op) {
    var _groups = [];
    var _feat = _op.feat;
    for (var c = 0; c <= obj_ini.companies; c++) {
        for (var i = 0; i < company_length(c); i++) {
            var _u = fetch_unit([c,i]);
            if (!is_struct(_u) || _u.planet_location != _op.p || _u.location_string != _op.star.name
                || _u.base_group != "astartes" || _u.allegiance != global.chapter_name || _u.hp() <= 0
                || _u.in_jail() || _u.job != "none" || _u.assignment() != "none" || !_u.controllable()) continue;
            if (_feat.strike_command != "" && !array_contains(_feat.strike_party,_u.uid)) continue;
            var _sq = _u.squad == "none" ? undefined : fetch_squad(_u.squad);
            var _key = is_struct(_sq) ? string(_u.squad) : "loose-" + string(c);
            var _team = undefined;
            for (var j = 0; j < array_length(_groups); j++) {
                if (_groups[j].group == _key && array_length(_groups[j].members) < 10) _team = _groups[j];
            }
            var _piece = ground_assign([], _u, noone, i)[0];
            if (!is_struct(_team)) {
                _team = _piece;
                _team.group = _key;
                _team.title = is_struct(_sq) ? squad_identity(_sq) : "Company " + string(c) + " volunteers";
                _team.cell = 0;
                _team.ap = 2;
                _team.exposure_turns = 0;
                _team.guard = false;
                array_push(_groups, _team);
            } else array_push(_team.members,_piece.members[0]);
        }
    }
    for (var i = 0; i < array_length(_groups); i++) strike_refresh(_groups[i]);
    array_sort(_groups, function(_a,_b) { return sign(_b.value - _a.value); });
    return _groups;
}

function strike_refresh(_t) {
    ground_refresh(_t);
    _t.tech = false;
    _t.psy = false;
    _t.medic = false;
    for (var i = 0; i < array_length(_t.members); i++) {
        var _m = _t.members[i];
        if (_m.hp <= 0) continue;
        if (_m.unit.has_role(eROLE.TECHMARINE)) _t.tech = true;
        if (_m.unit.has_role(eROLE.LIBRARIAN) || _m.unit.has_role(eROLE.CHIEFLIBRARIAN)) _t.psy = true;
        if (_m.medic) _t.medic = true;
    }
    _t.value = _t.power + (_t.tech ? 2 : 0) + (_t.psy ? 2 : 0) + (_t.medic ? 1 : 0);
}

function strike_create(_star, _p, _feat) {
    var _kind = 1;
    if (_feat.f_type == eP_FEATURES.GENE_STEALER_CULT) _kind = 0;
    if (_feat.f_type == eP_FEATURES.CHAOS_GATE) _kind = 2;
    if (_feat.f_type == eP_FEATURES.NECRON_TOMB) _kind = 3;
    if (_feat.f_type == eP_FEATURES.TAU_COMMAND_POST) _kind = 4;
    if (_feat.f_type == eP_FEATURES.SYNAPSE_NEST) _kind = 5;
    if (_feat.f_type == eP_FEATURES.RELIC_VAULT) _kind = 6;
    if (_feat.f_type == eP_FEATURES.CAPILLARY_TOWERS || _feat.f_type == eP_FEATURES.RECLAMATION_POOLS) _kind = 7;
    var _op = {star:_star,p:_p,feat:_feat,kind:_kind,round:1,active:0,page:0,teams:[],started:false,
        scene:"",opening:"",approach:"",scouted:false,screen:false,cover_hit:false,duel:"",deed:"",late_deed:false,loss:"",delegated:false,
        finished:false,won:false,brief:"",intel:false,charges:0,log:"Select one or two squads.",auto_run:_feat.strike_command != "" && _feat.strike_policy > 0,
        links:[[1,2],[0,3],[0,4],[1,4,5],[2,3,5],[3,4]], guards:[0,3,2,5,3,5]};
    _op.commander = strike_commander(_feat);
    _op.extraction = _kind == 4 || _kind == 6;
    if (_kind == 7) {
        _op.title = "Poison the Capillaries";
        _op.brief = "Poison both feeders. Clear the Heart and deliver two doses there. An Apothecary delivers both in one action.";
        _op.zones = ["Landing","Ribs","Gully","West feeder","East feeder","Heart"];
        _op.poisoned = array_create(6,false);
        _op.guards = [0,2,2,3,3,6];
    } else if (_kind == 5) {
        _op.title = "Tyranid Synapse Hunt";
        _op.brief = "Sever either node to expose the Hive Tyrant. Sever both to scatter its guard. Kill the Tyrant in the Spire.";
        _op.zones = ["Landing","Tendrils","Gullet","West node","East node","Spire"];
        _op.severed = [false,false,false,false,false,false];
        _op.guards = [0,3,2,3,4,12];
    } else if (_kind == 6) {
        _op.title = "Chapter Relic Recovery";
        _op.brief = "Recover " + _feat.relic_name + " from the Vault and return to Landing. Consecrate either shrine first to prevent corruption.";
        _op.zones = ["Landing","Cloister","Crypt","West shrine","East shrine","Vault"];
        _op.guards = [0,3,2,3,3,5];
        _op.carrier = undefined;
        _op.cargo_cell = 5;
        _op.blessed = false;
    } else if (_kind == 4) {
        _op.title = "Steal the Cipher";
        _op.brief = "Clear the Uplink and seize the cipher. Escort its carrier back to Landing through the drone counterattack.";
        _op.zones = ["Landing","Causeway","Trench","Battery","Hangar","Uplink"];
        _op.carrier = undefined;
        _op.cargo_cell = 5;
        _op.guards = [0,3,2,3,4,6];
    } else if (_kind == 3) {
        _op.title = "Seal the Tomb";
        _op.brief = "Disable either relay to stop reanimation. Clear the core and seal both locks. A Techmarine can seal both in one action.";
        _op.zones = ["Breach","Gallery","Vault","West relay","East relay","Core"];
        _op.guards[5] = 5 + _feat.tomb_reserve;
    } else if (_kind == 0) {
        _op.title = "Sever the Bloodline";
        _op.brief = "Search a cleared tunnel for the cult leader’s trail, then eliminate the target in the nest.";
        _op.zones = ["Landing","Conduit","Sump","Tunnels","Hatchery","Nest"];
        _op.guards[5] = 10;
    } else if (_kind == 1) {
        _op.title = "Decapitation Strike";
        _op.brief = "Kill the commander in the keep. Sabotage the fuel dump to silence his guns and weaken the keep.";
        _op.zones = ["Approach","Barricade","Scrap yard","Gun pit","Fuel dump","Keep"];
        _op.guards[5] = 12 + (_feat.f_type == eP_FEATURES.ORKSTRONGHOLD ? 2 * _feat.tier : 0);
    } else {
        _op.title = "Seal the Breach";
        _op.brief = "The fallen host left a Chaos Gate open. Clear the shrine and place three charges. Techmarines and Librarians contribute two per action.";
        _op.zones = ["Landing","Cloister","Crypt","Altar","Ossuary","Shrine"];
    }
    var _c = _op.commander;
    var _bonus = min(3,_c.escapes);
    _op.guards[_c.zone] += _bonus;
    _op.intel_line = strike_command_history(_c);
    if (_bonus > 0) _op.intel_line += " | Fortified " + _op.zones[_c.zone] + " +" + string(_bonus);
    _op.pool = strike_roster(_op);
    // Cautious Captains request instructions if fewer than ten Marines can enter.
    if (_op.auto_run && _feat.strike_policy == 1) {
        var _ready = 0;
        for (var i = 0; i < min(2,array_length(_op.pool)); i++) _ready += _op.pool[i].alive;
        if (_ready < 10) _op.auto_run = false;
    }
    return _op;
}

// Scene actors are live members of this strike. Only the resulting text survives it.
function strike_actor(_team,_except = undefined,_support = false) {
    var _best = undefined;
    var _score = -1;
    for (var i = 0; i < array_length(_team.members); i++) {
        var _m = _team.members[i];
        if (_m.hp <= 0 || _m == _except) continue;
        var _u = _m.unit;
        var _rank = _u.weapon_skill;
        if (_u.has_role(eROLE.SERGEANT) || _u.has_role(eROLE.VETERANSERGEANT)) _rank += 200;
        if (_support && (_m.medic || _u.has_role(eROLE.TECHMARINE) || _u.has_role(eROLE.LIBRARIAN))) _rank += 300;
        if (_support && _m.priest) _rank += 500;
        if (_rank > _score) {
            _score = _rank;
            _best = _m;
        }
    }
    return _best;
}

function strike_opening(_op) {
    var _first = _op.teams[0];
    var _lead = strike_actor(_first).unit.name_role(false);
    var _arrival = [
        "Someone in the tunnels was reciting the squad's private vox codes. The voice belonged to a brother dead for a century.",
        "A gun fired from the keep. For a moment its muzzle flash lit the cages hanging over the fuel dump.",
        "The first thing through the gate was a bell. It hung in the air, tolling once for every Marine on the approach.",
        "The floor shifted beneath their boots. Thousands of metal fingers were tapping against the underside of the stone.",
        "The last transmission from the Uplink was a list of Imperial officers. One of them had signed the landing orders.",
        "The gaunts all turned at once. Somewhere beyond the spore haze, a single mind had caught their scent.",
        "A fragment of the Chapter's funeral hymn came over the vox. The signal was coming from inside the sealed Vault.",
        "With every pulse of the tower, the pools fell another handspan. A white helmet surfaced in the slurry, still transmitting a distress call."
    ];
    _op.opening = _arrival[_op.kind] + " " + _lead + " called a halt.";
    if (array_length(_op.teams) == 2) {
        var _wing = _op.teams[1];
        _op.opening += " " + strike_actor(_wing).unit.name_role(false) + " brought " + _wing.title + " up on the flank.";
    }
    if (_op.commander.escapes > 0) _op.opening += " " + strike_commander_label(_op.commander) + " had escaped them before.";
    _op.guide = _lead;
    for (var i = 0; i < array_length(_op.teams); i++) {
        var _team = _op.teams[i];
        for (var j = 0; j < array_length(_team.members); j++) {
            var _m = _team.members[j];
            if (_m.hp > 0 && _m.scout) {
                _op.guide = _m.unit.name_role(false);
                _op.scouted = true;
                return;
            }
        }
    }
}

function strike_approach(_op,_flank) {
    if (_op.approach != "") return;
    if (_flank) {
        var _cut = _op.scouted ? 3 : 2;
        _op.guards[4] = max(0,_op.guards[4]-_cut);
        _op.approach = _op.guide + " found a narrow passage into the " + _op.zones[4] + " and caught the sentries from behind.";
    } else {
        _op.screen = true;
        _op.approach = "The brothers closed ranks. The rearguard watched the angles the point man could not see.";
    }
    _op.log = _op.approach;
    _op.scene = "";
}

// Title, situation, success and setback. The order matches the specialist roster.
function strike_specialist_cards(_discipline) {
    switch (_discipline) {
        case 0: // Librarian
            return [
                ["Break the mind-lock", "{psyker} has trapped the squad in the memory of its worst defeat. Can you enter the memory and change its ending?", "He opened the door they had died defending. The enemy mind fled through it, and the real passage stood clear.", "The door opened onto his own death. He woke with blood in his eyes."],
                ["Steal the last syllable", "{psyker} is speaking through the squad vox. A single syllable remains in the curse. Dare you give it another voice?", "He spoke the last syllable backwards. The curse tore into its author and the guard scattered.", "The final word burned itself into his tongue. His scream drowned the command channel."],
                ["Follow the silver thread", "A thread of witchlight joins every sentry to {psyker}. Will you follow it into the enemy mind?", "He sent a vision of an empty hall down the thread. The sentries looked straight through the advancing Marines.", "The thread tightened around his thoughts. By the time he broke free, the enemy had found his position."],
                ["Read the next heartbeat", "In every future but one, the first brother through the arch falls. Can you find the instant when the guns look away?", "He whispered a count of three. The squad crossed beneath a volley that arrived a heartbeat late.", "He mistook an echo for the signal. A shot grazed his helm before he could call a halt."],
                ["Raise the kine shield", "The defenders have the doorway ranged. Can you hold a psychic shield long enough to carry the assault through?", "Rounds hung in the air like beads on a chain. He dropped the shield behind the last brother.", "The shield folded inwards. A splinter of his own ward cut through his gorget."]
            ];
        case 1: // Heavy weapon
            return [
                ["Pin the second rank", "Fresh ranks pour in behind the sentries. Can your {gun} keep their heads down while the squad advances?", "He swept the line with his {gun}. The second rank broke for cover, leaving the first to face the squad alone.", "The front rank parted. Return fire found him before he could shift the {gun}."],
                ["Silence the high gallery", "A marksman above the gallery is taking the squad apart one shot at a time. Can the {gun} bring down the firing ledge?", "His {gun} struck the ledge at its root. The marksman vanished in a curtain of falling stone.", "The marksman had a second perch. A shot cracked his shoulder plate as he sighted the first."],
                ["Cut the crossing", "Enemy reserves are crossing a narrow span. Will you expose the {gun} to cover the whole bridge?", "The {gun} turned the span into a killing ground. The reserves fell back beyond the far arch.", "The span shook under the bombardment. He lost his footing and took a hit across the ribs."],
                ["Fire through the dust", "The enemy has kicked up a wall of dust. Can you aim the {gun} by the rhythm of their fire?", "He waited for the third flash. His {gun} answered it, and the fourth never came.", "A false flash drew his aim. The real gun opened up on his unguarded side."],
                ["Hold the breach", "The squad needs ten seconds to cross the breach. Can you hold it alone with the {gun}?", "He planted his boots in the rubble and held the {gun} steady. At the tenth count there was nobody left standing in the gap.", "A glancing blow twisted the {gun} off line. The next shot drove him to a knee."]
            ];
        case 2: // Chaplain
            return [
                ["Answer the dead", "A broken vox repeats the last words of fallen brothers. Can you turn the recording into a battle hymn?", "He answered each voice by name. The squad thundered the responses and struck before the echoes faded.", "One voice spoke his childhood name. In that moment of doubt a blade found his side."],
                ["Challenge the blasphemer", "The enemy guard has nailed a broken aquila to its shield. Will you demand its return in single combat?", "He broke the shield at the rim, felled its bearer and caught the aquila before it touched the ground.", "The aquila hid a second blade. It tore across his vambrace as he reached for the eagle."],
                ["Speak the oath", "The advance has stalled under fire. Will you walk into the open and recite the oath the brothers swore at initiation?", "He took the first step alone. By the final vow the entire line was moving at his shoulder.", "The first shot shattered his vox grille. The oath ended in a rasp of static."],
                ["Ring the iron bell", "A shell casing hangs from a chain above the passage. Can you use it to signal a charge through the jamming?", "He struck the casing three times. The brothers charged on the old training signal and swept the passage.", "The ringing gave away his position. A burst drove fragments of the casing into his armour."],
                ["Judge the trophy bearer", "An enemy champion wears a chain of stolen purity seals. Will you meet the bearer before the watching ranks?", "He tore the chain free and pulled the champion onto his knee. The seals came home inside his breastplate.", "The chain wound around his wrist. Its bearer dragged him into a crushing blow."]
            ];
        case 3: // Techmarine
            return [
                ["Wake the sentry", "A forgotten Imperial sentry mount still tracks movement. Can you restore its recognition rites before it fires?", "The optic turned green. The mount traversed past the squad and opened fire on the guard.", "The mount recognised the enemy too late. A burst scored his chest before he severed the feed."],
                ["Reverse the lift", "An ammunition lift rattles below the defenders. Can you reverse the drive while it is under load?", "He reversed two leads. The platform dropped out from under the firing line.", "The drive kicked back. A length of chain whipped across his helm."],
                ["Blind the optics", "A bank of scavenged auspex lenses watches the entry. Can you feed it a false approach vector?", "He sent a column of phantom contacts up the far aisle. Half the guard turned to meet them.", "The lenses followed the signal back to his gauntlet. The first round punched through its casing."],
                ["Stall the counterweight", "A blast door is dropping between the brothers. Can you catch its counterweight before the squad is split?", "He locked the gear train with a broken tooth. The squad slid under the door and took the sentries by surprise.", "The tooth sheared. He pulled his arm free with a crushed vambrace."],
                ["Bleed the conduit", "An exposed pressure line runs beneath the barricade. Can you vent it under the enemy position?", "He opened the bypass. Scalding vapour rose behind the barricade and drove the defenders out.", "The relief valve ruptured at his feet. Steam burned through a split in his greave."]
            ];
        case 4: // Apothecary
            return [
                ["Read the poison", "The air inside the arch has turned sweet. Can you identify the toxin before the squad crosses?", "He isolated the compound and retuned the filters. The brothers emerged from the cloud at a run.", "The sample ate through the seal on his gauntlet. His hand went numb before he could purge it."],
                ["Trace the blood trail", "A trail of blood leads away from the fighting, then doubles back. Can you tell where the ambush begins?", "He saw that the drops fell against the slope. The squad caught the ambushers laying their false trail.", "The last drop was still warm. A concealed sentry struck him from the blind side."],
                ["Find the weak joint", "A towering guard shrugs off every hit. Will you close to study the flaw in its stride?", "He saw the left knee hesitate and called the shot. The guard toppled across the ranks behind it.", "The limp was a feint. A sudden kick cracked the plate over his sternum."],
                ["Cross the spore cloud", "A ruptured canister is shedding luminous spores. Can you draw them away from the assault lane?", "He warmed a discarded sample flask and hurled it aside. The cloud followed the heat, exposing the sentries.", "The spores clung to the heat of his own armour. He burned them off at the cost of a scorched lung."],
                ["Recover the gene-vial", "An old gene-vial lies beneath the boots of an enemy sentry. Can you reach it before the glass breaks?", "He slid beneath the sentry and swept its legs away. The vial was empty, but the path beyond lay open.", "The glass burst under his palm. He rolled clear with shards driven through his glove."]
            ];
        case 5: // Scout
            return [
                ["Follow the draught", "Cold air seeps through a solid wall. Can you find the hidden way around the defenders?", "He lifted a grille beneath the dust and emerged behind the watch post. The sentries never turned around.", "The shaft narrowed into a trap. He backed out beneath a shower of metal darts."],
                ["Take the lookout", "A lone sentry signals the defenders with a polished shard. Can you reach the lookout unseen?", "He caught the shard as the lookout fell and flashed the signal for an empty road.", "The shard reflected his approach. A warning shot caught his thigh."],
                ["Count the footsteps", "The sentries disappear behind a pillar on each circuit. Can you time the gap without a working chronometer?", "He counted their steps against his pulse. The squad passed the pillar between two footfalls.", "A second patrol was marching in step with the first. A blade caught him as he crossed."],
                ["Turn the tripwire", "A near-invisible wire crosses the only dry route. Can you move the trigger to the enemy side?", "He laid the wire across the fallback path. The defenders tripped their own alarm and ran straight into the squad.", "The trigger was under tension at both ends. The blast threw him against the wall."],
                ["Mark the decoy", "Two silhouettes command the same view of the breach. Can you pick out the living sentry?", "He watched the dust around their feet. One silhouette disturbed it, and one well-placed shot ended the watch.", "The decoy collapsed under his shot. The real sentry answered from the dark."]
            ];
        case 6: // Champion
            return [
                ["Bind the blade", "The enemy duellist offers an open throat and keeps one hand hidden. Will you bind the weapon before striking?", "He trapped the hidden blade under his arm and broke the duellist's neck with his free hand.", "A wrist spike slipped past his guard and scored his throat."],
                ["Break the shield wall", "A shield bearer locks the line together. Can you force the centre to give way in single combat?", "He hooked the rim and stepped through the gap. The shield bearer fell and the wall folded around him.", "The shields closed on his arm. He tore free as a point slipped between his ribs."],
                ["Fight in the dark", "The lights fail as a challenger enters reach. Can you fight by sound alone?", "He heard a heel scrape stone, turned inside the swing and struck once. When the lights returned his foe was down.", "The first noise was a thrown stone. The real attack split his brow."],
                ["Claim the high step", "A sentry above the stair has the reach advantage. Will you give up your footing to close the distance?", "He dropped below the thrust, seized an ankle and sent the sentry tumbling down the steps.", "The sentry stamped down on his reaching hand and drove him back."],
                ["Catch the second stroke", "The challenger strikes twice in the same rhythm. Will you let the first blow land on your armour?", "The first blow rang against his pauldron. He caught the second at the wrist and ended the duel.", "The first stroke split the pauldron. His arm failed him before the second arrived."]
            ];
        case 7: // Ancient
            return [
                ["Rally at the arch", "The vox is dead and the formation is drifting apart. Can you raise a rallying sign above the arch?", "He stood framed in the arch with one fist raised. The brothers saw him and struck together.", "Every enemy sight turned towards the arch. A shot took him across the collar."],
                ["Recall the old drill", "The defenders are using a formation last seen in the Chapter archives. Can you remember how it was broken?", "He called the manoeuvre by its ancient name. The brothers wheeled inward and trapped the centre.", "The enemy had learned from the same defeat. The counterstroke caught him in the flank."],
                ["Carry the colours", "The Chapter colours painted on a fallen shield are vanishing beneath the rubble. Will you raise it in the open?", "He lifted the shield high. The line rallied beneath the battered heraldry and surged forward.", "The shield crumbled in his hands. Fragments punched through his elbow seal."],
                ["Name the fallen", "The enemy broadcasts a roll of the Chapter's dead. Will you answer with their battle honours?", "He recited the victories in order. The squad took up the final name as a cry of attack.", "The transmission cut to a scream. A shot struck his helm while he fought to regain the channel."],
                ["Stand on the line", "An old boundary stone bears the Chapter sigil. Will you plant yourself there and dare the guard to cross?", "He traced the sigil with his boot and held the line until the enemy broke around him.", "The stone shattered in the opening salvo. A jagged fragment pierced his knee."]
            ];
        case 8: // Assault
            return [
                ["Leap the barricade", "The defenders are braced for a charge through the gap. Can you clear the barricade instead?", "He vaulted the wall and landed shoulder first in the front rank. The gap opened behind him.", "A hooked spar caught his greave. He hit the stones hard and rolled under fire."],
                ["Rush the reload", "The nearest weapon has fallen silent for a reload. Can you reach its crew in time?", "He crossed the distance before the feed snapped shut. The crew abandoned the weapon and ran.", "The crew had a second weapon ready. Its muzzle flash filled his visor."],
                ["Cut off the runner", "A messenger is racing towards the reserve line. Can you intercept the runner before the alarm spreads?", "He took the shorter route through the rubble and caught the runner a stride from safety.", "The runner drew him past a concealed guard. A glancing blow opened his side."],
                ["Drive the wedge", "Two enemy files are closing around the approach. Can you strike the hinge before they meet?", "He hit the inner file at a sprint. The two lines collided and the squad passed through the confusion.", "The files parted deliberately. A waiting spear punched through his thigh plate."],
                ["Drop from the gantry", "A rusted gantry hangs above the enemy rear. Will you trust it long enough to make the drop?", "He jumped as the gantry gave way. The crashing metal covered his landing behind the guard.", "The gantry twisted under him. He landed on his shoulder in a shower of rivets."]
            ];
        case 9: // Breacher
            return [
                ["Brace the lintel", "The arch is coming down over the squad. Can you hold it long enough to get everyone through?", "He locked his armour at the knees. The last brother cleared the arch before he let it fall across the pursuit.", "The lintel shifted sideways and drove a splinter through his neck seal."],
                ["Walk the firing lane", "Every weapon covers the same narrow lane. Will you trust your armour and take the first steps?", "Sparks chased him down the lane. As the enemy concentrated on his advance the squad broke through beside him.", "A shot found the seam behind his knee. He crawled back under the barrage."],
                ["Shoulder the gate", "The defenders have wedged the gate shut with a length of rail. Can you drive it back into their ranks?", "He hit the gate low. The rail tore free and swept the sentries from their feet.", "The rail held. The impact buckled the servos around his shoulder."],
                ["Anchor the crossing", "A fractured floor tips under every step. Can you pin the loose slab with the weight of your armour?", "He planted a boot on the high edge. The squad crossed at speed and caught the guard looking down.", "The slab rolled beneath him. Its edge crushed the armour around his ankle."],
                ["Turn the gun shield", "A wrecked gun shield blocks the approach. Can you wrench it free and push it ahead of the squad?", "He tore the shield off its mounting. Behind its cover the brothers advanced to point-blank range.", "The mounting snapped back like a spring. A bolt of metal punched into his chest plate."]
            ];
    }
    return [];
}

// Roll the scene once per discipline. Browsing the roster must never reroll it.
// Fixed for the life of this strike site, including failed assaults.
function strike_opponent(_op) {
    var _ranks = [];
    switch (_op.kind) {
        case 0: _ranks = [["Neophyte Hybrid",false], ["Acolyte Hybrid",false], ["Aberrant",false], ["Purestrain Genestealer",false], ["Magus",true], ["Patriarch",true]]; break;
        case 1: _ranks = [["Ork Boy",false], ["Burna Boy",false], ["Nob",false], ["Weirdboy",true], ["Meganob",false], ["Warboss",false]]; break;
        case 2: _ranks = [["Traitor Militia Champion",false], ["Bloodletter",false], ["Possessed Marine",false], ["Chaos Terminator",false], ["Chaos Sorcerer",true], ["Daemon Prince",true]]; break;
        case 3: _ranks = [["Necron Warrior",false], ["Immortal",false], ["Deathmark",false], ["Lychguard",false], ["Skorpekh Destroyer",false], ["Overlord",false]]; break;
        case 4: _ranks = [["Fire Warrior",false], ["Pathfinder",false], ["Stealth Shas'ui",false], ["Crisis Shas'vre",false], ["Broadside Shas'vre",false], ["Coldstar Commander",false]]; break;
        case 7:
        case 5: _ranks = [["Tyranid Warrior",false], ["Tyranid Prime",false], ["Broodlord",true], ["Zoanthrope",true], ["Carnifex",false], ["Hive Tyrant",true]]; break;
        case 6: _ranks = [["Cult Enforcer",false], ["Renegade Ogryn",false], ["Dark Apostle",false], ["Warp Witch",true], ["Obliterator",false], ["Chaos Lord",false]]; break;
    }
    var _site = _op.feat;
    if (!struct_exists(_site,"challenge_index")) _site.challenge_index = irandom(array_length(_ranks)-1);
    var _idx = _site.challenge_index;
    var _rank = _ranks[_idx];
    return {title:_rank[0], psychic:_rank[1], tier:_idx+1, rating:35+9*_idx};
}

function strike_test(_op,_t,_m,_stat,_value,_gear) {
    var _mod = round(_gear + (_t.bond-1)*50 - 20*(1-_m.hp/_m.maxhp) - 4*min(3,_op.commander.escapes));
    var _base = round(_value);
    return {stat:_stat, ability:_base, adjustment:_mod, odds:clamp(50+_base+_mod-_op.enemy.rating,5,95)};
}

function strike_test_text(_op,_e) {
    var _c = _e.check;
    return _c.stat + " " + string(_c.ability) + " vs " + _op.enemy.title
        + " (tier " + string(_op.enemy.tier) + ", " + string(_op.enemy.rating) + ")  /  Mod "
        + (_c.adjustment >= 0 ? "+" : "") + string(_c.adjustment) + "  /  Target " + string(_e.odds);
}

function strike_specialists(_op,_t) {
    var _tests = ["Wisdom","BS","Piety","Technology","Intelligence","DEX","WS","Charisma","DEX","CON"];
    var _picks = array_create(10,undefined);
    for (var i = 0; i < array_length(_t.members); i++) {
        var _m = _t.members[i];
        if (_m.hp <= 0) continue;
        var _u = _m.unit;
        var _gun = "";
        var _slots = [_u.weapon_one(),_u.weapon_two()];
        for (var j = 0; j < 2; j++) {
            var _w = _slots[j];
            if (array_contains(global.weapon_list_ranged_heavy,_w)
                || array_contains(global.weapon_list_ranged_heavy_veteran,_w)
                || array_contains(global.weapon_list_ranged_heavy_terminator,_w)) {
                _gun = _w;
                break;
            }
        }
        var _eligible = [
            _u.has_role(eROLE.LIBRARIAN) || _u.has_role(eROLE.CHIEFLIBRARIAN) || _u.has_role(eROLE.CODICIERY) || _u.has_role(eROLE.LEXICANUM),
            _gun != "",
            _u.has_role(eROLE.CHAPLAIN) || _u.has_role(eROLE.MASTERCHAPLAIN),
            _u.has_role(eROLE.TECHMARINE) || _u.has_role(eROLE.FORGEMASTER),
            _u.has_role(eROLE.APOTHECARY) || _u.has_role(eROLE.MASTERAPOTHECARY),
            _u.has_role(eROLE.SCOUT),
            _u.has_role(eROLE.CHAMPION) || _u.has_role(eROLE.HONOURGUARD),
            _u.has_role(eROLE.ANCIENT),
            _u.has_role(eROLE.ASSAULT),
            _u.has_role(eROLE.TERMINATOR) || _u.has_role(eROLE.DREADNOUGHT)
        ];
        var _skills = [_u.wisdom,_u.ballistic_skill,_u.piety,_u.technology,
            _u.intelligence,_u.dexterity,_u.weapon_skill,_u.charisma,_u.dexterity,_u.constitution];
        for (var k = 0; k < 10; k++) {
            if (!_eligible[k]) continue;
            var _check = strike_test(_op,_t,_m,_tests[k],_skills[k],k == 0 ? min(15,_u.psionic) : 0);
            if (!is_struct(_picks[k]) || _check.odds > _picks[k].odds) {
                _picks[k] = {fighter:_m,check:_check,odds:_check.odds,weapon:k == 1 ? _gun : ""};
            }
        }
    }
    var _roles = ["Librarian","Heavy weapon","Chaplain","Techmarine","Apothecary","Scout","Champion","Ancient","Assault","Breacher"];

    for (var k = 0; k < 10; k++) {
        var _pick = _picks[k];
        if (!is_struct(_pick)) continue;
        var _cards = strike_specialist_cards(k);
        var _slot = k == 0 ? (_op.enemy.psychic ? irandom(2) : 3 + irandom(1)) : irandom(4);
        var _card = _cards[_slot];
        var _lines = [];
        for (var j = 0; j < 4; j++) {
            var _line = string_replace_all(_card[j],"{gun}",_pick.weapon);
            array_push(_lines,string_replace_all(_line,"{psyker}",(_slot == 2 ? "the " : "The ") + _op.enemy.title));
        }
        var _defend = k == 1 || k == 2 || k == 4 || k == 7 || k == 9;
        var _bonus = k == 3 || k == 5 || k == 8;
        var _e = {team:_t, fighter:_pick.fighter, second:strike_actor(_t,_pick.fighter,true),
            odds:_pick.odds, weapon:_pick.weapon, hero:_pick.fighter.unit.name_role(false),
            foe:_op.encounter.foe, task:_op.encounter.task, discipline:k, role_name:_roles[k],
            check:_pick.check, card:_lines, protect:_defend, extra_ap:_bonus,
            cut:_defend ? 3 : (_bonus ? 4 : 5)};
        array_push(_op.options,_e);
    }
}

function strike_select_challenge(_op,_index) {
    _op.option_index = (_index + array_length(_op.options)) mod array_length(_op.options);
    _op.encounter = _op.options[_op.option_index];
}

function strike_captain_challenge(_op) {
    var _best = -1;
    var _threshold = _op.feat.strike_policy == 1 ? 80 : 60;
    for (var i = 0; i < array_length(_op.options); i++) {
        var _e = _op.options[i];
        if (_e.odds < _threshold || _e.fighter.hp <= _e.fighter.maxhp/2) continue;
        if (_best < 0 || _e.odds > _op.options[_best].odds) _best = i;
    }
    strike_select_challenge(_op,max(0,_best));
    strike_answer(_op,_best >= 0);
}

function strike_specialist_result(_op,_e,_roll) {
    var _success = _roll <= _e.odds;
    var _story = _e.hero + " / " + _e.card[0] + ". ";
    var _prompt = _e.card[1];
    _story += string_copy(_prompt,1,string_pos(".",_prompt)) + " ";
    _story += (_success ? _e.card[2] : _e.card[3]);
    if (_success) {
        if (is_struct(_e.second)) {
            _story += " Meanwhile, " + _e.second.unit.name_role(false) + " " + _e.task + ".";
            if (_op.kind == 2) _op.charges = 1;
        }
        if (_e.protect) _op.cover_hit = true;
        if (_e.extra_ap) _e.team.ap++;
    } else {
        var _m = _e.fighter;
        _m.hp = max(1,_m.hp-ceil(_m.maxhp*0.25));
        if (_e.discipline == 0) _m.backlash = true;
        strike_refresh(_e.team);
    }
    return _story;
}

function strike_melee_choice(_op,_t,_fighter,_task) {
    var _u = _fighter.unit;
    var _weapon = "";
    if (_u.get_weapon_one_data("melee_hands") > 0) _weapon = _u.weapon_one();
    else if (_u.get_weapon_two_data("melee_hands") > 0) _weapon = _u.weapon_two();
    var _check = strike_test(_op,_t,_fighter,"WS",_u.weapon_skill,_weapon != "" ? 8 : 0);
    return {team:_t, fighter:_fighter, second:strike_actor(_t,_fighter,true), odds:_check.odds, weapon:_weapon,
        hero:_u.name_role(false), foe:"the " + _op.enemy.title, task:_task, discipline:-1, check:_check};
}

function strike_encounter(_op,_t) {
    _op.enemy = strike_opponent(_op);
    var _tasks = ["marked the brood chamber","cleared a path to the command bunker","set the first charge beneath the arch","traced the lock circuits","found the cipher terminal","marked the Tyrant's exposed flank","located the Chapter seal","marked the beating heart of the tower"];
    var _fighter = strike_actor(_t);
    var _u = _fighter.unit;
    _op.encounter = strike_melee_choice(_op,_t,_fighter,_tasks[_op.kind]);
    _op.options = [_op.encounter];
    strike_specialists(_op,_t);
    var _seen = [_fighter];
    var _count = array_length(_op.options);
    for (var i = 1; i < _count; i++) {
        var _specialist = _op.options[i].fighter;
        if (array_contains(_seen,_specialist)) continue;
        array_push(_seen,_specialist);
        array_push(_op.options,strike_melee_choice(_op,_t,_specialist,_tasks[_op.kind]));
    }
    var _leader = _u.has_role(eROLE.SERGEANT) || _u.has_role(eROLE.VETERANSERGEANT);
    strike_select_challenge(_op,(!_leader && array_length(_op.options) > 1) ? 1 : 0);
    _op.scene = "challenge";
}

function strike_answer(_op,_duel) {
    if (_op.scene != "challenge") return;
    var _e = _op.encounter;
    var _hero = _e.hero;
    var _foe = _e.foe;
    var _story = "";
    var _cut = 1;
    _op.roll_text = "";
    if (_duel) {
        var _roll = irandom(99)+1;
        _op.roll_text = strike_test_text(_op,_e) + "  /  d100 " + string(_roll) + (_roll <= _e.odds ? " passed" : " failed");
        if (_e.discipline >= 0) {
            _cut = _roll <= _e.odds ? _e.cut : 0;
            _story = strike_specialist_result(_op,_e,_roll);
        } else {
            _story = _hero + " met " + _foe + " in single combat. ";
            if (_roll <= _e.odds) {
                _cut = 4;
                if (is_struct(_e.second)) {
                    _story += "While they fought, " + _e.second.unit.name_role(false);
                    if (_e.team.alive > 2) _story += " took command of the remaining brothers and";
                    _story += " " + _e.task + ". ";
                    if (_op.kind == 2) _op.charges = 1;
                }
                if (_op.kind < 2 || _op.kind == 5) {
                    _story += _hero + " struck through the guard and forced " + _foe + " back into the press.";
                } else if (_op.kind == 2 && _op.enemy.tier == 1 && (_e.weapon == "Chainsword" || _e.weapon == "Chain Sword")) {
                    _story += "More traitors poured through the gate. " + _hero + " raised the champion's head, his chainsword still spitting gore. \"Who stands next?\"";
                } else if (_e.weapon != "") {
                    _story += "A feint drew the guard high. " + _hero + " drove his " + _e.weapon + " into the opening and the foe fell.";
                } else _story += _hero + " slipped inside the guard and crushed his foe against the wall.";
            } else {
                _cut = 0;
                var _m = _e.fighter;
                _m.hp = max(1,_m.hp-ceil(_m.maxhp*0.35));
                strike_refresh(_e.team);
                _story += "A blow split his breastplate. He staggered back, wounded, and the enemy closed the gap.";
            }
        }
    } else {
        _story = _hero + " refused to be drawn out by " + _foe + ". ";
        if (_e.team.alive > 1) _story += "At his signal the squad fired as one, forcing the enemy back.";
        else _story += "He used the broken ground to slip past the sentry.";
    }
    var _floor = (_op.kind < 2 || _op.kind == 5) ? 1 : 0;
    var _before = _op.guards[5];
    _op.guards[5] = max(_floor,_before-_cut);
    _op.duel = _story;
    _op.effect = _op.zones[5] + " defenders reduced by " + string(_before-_op.guards[5]) + ".";
    if (_op.kind == 2 && _op.charges == 1) _op.effect += " First charge armed.";
    if (_duel && _e.discipline >= 0) {
        if (_cut > 0 && _e.protect) _op.effect += " Next ordinary hit blocked.";
        if (_cut > 0 && _e.extra_ap) _op.effect += " Squad gains one action.";
        if (_cut == 0 && _e.discipline == 0) _op.effect += " Psychic backlash (+2 corruption before wards).";
    }
    _op.log = _op.effect;
    _op.scene = "result";
}

function strike_record_deed(_op,_t) {
    if (_op.deed != "") return;
    var _actor = strike_actor(_t,undefined,true);
    var _name = _actor.unit.name_role(false);
    var _acts = ["found a trail of wet footprints leading into the nest.","ignited the fuel dump. One by one the guns above them fell silent.",
        "ran the detonator cable across the shrine floor.","cut the relay. The dead stopped rising.",
        "tore the cipher free as the drones turned for the landing zone.","severed the node. The swarm stumbled out of step.",
        "knelt at the shrine and spoke the words of consecration.","emptied the first vial into the feeder. Black veins spread up the trunk."];
    if (_op.kind == 6 && _op.intel) _op.deed = _name + " lifted " + _op.feat.relic_name + " from its broken reliquary.";
    else _op.deed = _name + " " + _acts[_op.kind];
}

function strike_chronicle(_op) {
    var _story = _op.opening;
    if (_op.approach != "") _story += " " + _op.approach;
    if (_op.deed != "" && !_op.late_deed) _story += " " + _op.deed;
    if (_op.duel != "") {
        _story += " " + _op.duel;
        if (_op.roll_text != "") _story += " [" + _op.roll_text + "]";
    }
    if (_op.late_deed) _story += " " + _op.deed;
    if (_op.won) {
        var _ends = ["The brood fell silent as the last shot echoed down the tunnels.",
            "The keep fell. Below it, the surviving Orks were already fighting over the dead commander's weapons.",
            "The charges blew. The gate folded in on itself, cutting the tolling bell short.",
            "The last lock turned. For the first time since the descent, the stone was still.",
            "The cipher reached the lander. The names on the list were already on their way to the Chapter.",
            "The Tyrant fell. Released from its will, the gaunts scattered into the haze.",
            "As the relic crossed the landing ramp, the brothers took up the hymn where the transmission had ended.",
            "The last pulse ran backwards. The tower buckled, and the pools hardened to black glass around the silent helmet."];
        _story += " " + _ends[_op.kind];
    } else if (!array_length(_op.teams)) _story = "The window closed before a squad deployed. The enemy regrouped.";
    else if (_op.round > 6) _story += " The sixth round passed. The enemy had bought enough time to regroup.";
    else _story += " Contact broke off before the objective could be secured.";
    return _story + _op.loss;
}

function strike_hit(_op, _t, _risk) {
    if (_op.cover_hit) {
        _op.cover_hit = false;
        _op.log = "The specialist bought the squad a moment of safety.";
        return;
    }
    if (_op.screen) {
        _op.screen = false;
        _op.log = "The rearguard intercepted the attack.";
        return;
    }
    if (_t.alive <= 0) return;
    var _live = [];
    for (var i = 0; i < array_length(_t.members); i++) {
        if (_t.members[i].hp > 0) array_push(_live,_t.members[i]);
    }
    var _m = _live[irandom(array_length(_live)-1)];
    var _hit = ceil(_m.maxhp * random_range(0.24,0.58) * _risk / _t.bond);
    _m.hp = max(0,_m.hp - _hit);
    strike_refresh(_t);
    _op.log = _t.title + (_m.hp > 0 ? " took fire." : " lost a Marine.");
}

// Move, attack, interact and overwatch all spend the same AP in both modes.
function strike_action(_op,_t,_act,_to) {
    if (_op.scene != "" || _op.finished || _t.alive <= 0 || _t.ap <= 0) return false;
    var _at = _t.cell;
    var _near = array_contains(_op.links[_at],_to);
    if (_act == "Move") {
        if (!_near || _op.guards[_at] > 0 || ((_op.kind == 0 || _op.kind == 3 || _op.kind == 5 || _op.kind == 7) && _to == 5 && !_op.intel)) return false;
        _t.cell = _to;
        if (_to == 5 && _op.duel == "" && (_op.started || _op.delegated)) {
            strike_encounter(_op,_t);
            if (_op.delegated) {
                strike_captain_challenge(_op);
                _op.scene = "";
            }
        }
        if (_op.extraction && _op.carrier == _t && _to == 0) _op.won = true;
        _op.log = _t.title + " advanced to " + _op.zones[_to];
        if (_op.kind == 0 && !_op.intel && !_t.scouts && !_t.psy && random(1) < 0.5) strike_hit(_op,_t,1);
    } else if (_act == "Fire") {
        if ((_to != _at && (!_near || _op.guards[_at] > 0)) || _op.guards[_to] <= 0) return false;
        if (_to == 5 && _to != _at) return false;
        var _skill = _t.power + (_at == _to ? _t.shock : _t.heavy);
        var _damage = max(1,round(_skill * random_range(0.4,0.8)));
        _op.guards[_to] = max(0,_op.guards[_to]-_damage);
        _op.log = _t.title + " struck " + _op.zones[_to] + " for " + string(_damage);
        if (_to == 5 && (_op.kind < 2 || _op.kind == 5) && !_op.guards[5]) _op.won = true;
    } else if (_act == "Use") {
        if (_op.guards[_at] > 0) return false;
        if (_op.kind == 7) {
            if ((_at == 3 || _at == 4) && !_op.poisoned[_at]) {
                _op.poisoned[_at] = true;
                _op.intel = _op.poisoned[3] && _op.poisoned[4];
                _op.log = _op.intel ? "Both feeders poisoned. The Heart is exposed." : "One feeder poisoned. Cross to the other feeder.";
            } else if (_at == 5 && _op.intel) {
                _op.charges = min(2,_op.charges + (_t.medic ? 2 : 1));
                _op.won = _op.charges == 2;
                _op.log = _op.won ? "The tower collapses." : "One dose delivered. Deliver the final dose.";
            } else return false;
        } else if (_op.kind == 5 && (_at == 3 || _at == 4) && !_op.severed[_at]) {
            _op.severed[_at] = true;
            _op.intel = true;
            _op.guards[5] = max(1,_op.guards[5]-4);
            _op.log = "Synapse severed. Spire guard reduced by four.";
        } else if (_op.kind == 6 && !_op.blessed && !_op.intel && (_at == 3 || _at == 4)) {
            _op.blessed = true;
            _op.log = "Shrine reconsecrated. The bearer is protected.";
        } else if (_op.extraction && !is_struct(_op.carrier) && _at == _op.cargo_cell) {
            _op.carrier = _t;
            if (!_op.intel) {
                _op.intel = true;
                if (_op.kind == 4) {
                    _op.guards[1] += 3;
                    _op.guards[2] += 3;
                } else {
                    _op.guards[1] += 2;
                    _op.guards[2] += 2;
                }
            }
            _op.log = _t.title + (_op.kind == 6 ? " has the relic." : " has the cipher.") + " Return to Landing.";
        } else if (_op.kind == 0 && !_op.intel && _at > 0) {
            _op.intel = true;
            _op.log = "Cult leader located. The nest is accessible.";
        } else if (_op.kind == 1 && _at == 4 && !_op.intel) {
            _op.intel = true;
            _op.guards[5] = max(1,_op.guards[5]-6);
            _op.log = "Fuel dump destroyed. The guns fall silent.";
        } else if (_op.kind == 3 && !_op.intel && (_at == 3 || _at == 4)) {
            _op.intel = true;
            _op.log = "Reanimation offline. The core is open.";
        } else if (_op.kind == 3 && _at == 5 && _op.intel) {
            _op.charges = min(2,_op.charges + (_t.tech ? 2 : 1));
            _op.won = _op.charges == 2;
            _op.log = "Core locks sealed " + string(_op.charges) + "/2";
        } else if (_op.kind == 2 && _at == 5) {
            _op.charges = min(3,_op.charges + ((_t.tech || _t.psy) ? 2 : 1));
            _op.log = "Charges armed " + string(_op.charges) + "/3";
            _op.won = _op.charges >= 3;
        } else return false;
        if (_op.deed == "") {
            _op.late_deed = _op.duel != "";
            strike_record_deed(_op,_t);
        }
    } else if (_act == "Guard" && !_t.guard) {
        _t.guard = true;
        _op.log = _t.title + " covering the approach.";
    } else return false;
    _t.fought = true;
    _t.ap--;
    if (_op.won) _op.finished = true;
    return true;
}

function strike_round(_op) {
    if (_op.scene != "" || _op.finished) return;
    var _alive = 0;
    if (_op.kind == 3 && !_op.intel) _op.guards[5]++;
    if (_op.kind == 5 && !_op.intel) _op.guards[5]++;
    if (_op.kind == 2) _op.guards[5] += 2;
    for (var i = 0; i < array_length(_op.teams); i++) {
        var _t = _op.teams[i];
        if (!_t.alive) continue;
        if (_t.guard) _op.guards[_t.cell] = max(_t.cell == 5 && (_op.kind < 2 || _op.kind == 5) ? 1 : 0,_op.guards[_t.cell]-2);
        // An isolated carrier is tracked by drones even in cleared zones.
        var _tracked = _op.kind == 4 && _op.carrier == _t;
        if (_tracked) {
            for (var j = 0; j < array_length(_op.teams); j++) {
                var _escort = _op.teams[j];
                if (_escort != _t && _escort.alive > 0 && _escort.cell == _t.cell) _tracked = false;
            }
        }
        if (!_t.guard && (_tracked || _op.guards[_t.cell] > 0 || (_op.kind == 1 && !_op.intel && _t.cell > 0))) {
            strike_hit(_op,_t,1);
        }
        if (_op.kind == 2 && _t.cell > 0 && !_t.psy && !is_struct(_t.preacher)) {
            if (random(1) < 0.45) strike_hit(_op,_t,0.6);
            _t.exposure_turns++;
        }
        if (_op.kind == 6 && !_op.blessed && _op.carrier == _t && !_t.psy && !is_struct(_t.preacher)) _t.exposure_turns++;
        if (_op.extraction && !_t.alive && _op.carrier == _t) {
            _op.carrier = undefined;
            _op.cargo_cell = _t.cell;
            _op.log = "Carrier lost. Recover the objective at " + _op.zones[_t.cell] + ".";
        }
        _alive += _t.alive;
        _t.guard = false;
        _t.ap = 2;
    }
    _op.round++;
    if (!_alive || _op.round > 6) _op.finished = true;
}

function strike_delegate(_op) {
    if (!array_length(_op.teams)) {
        for (var i = 0; i < min(2,array_length(_op.pool)); i++) array_push(_op.teams,_op.pool[i]);
    }
    _op.delegated = true;
    if (array_length(_op.teams) && _op.approach == "") {
        strike_opening(_op);
        strike_approach(_op,_op.scouted || _op.feat.strike_policy != 1);
    }
    while (!_op.finished) {
        for (var i = 0; i < array_length(_op.teams); i++) {
            var _t = _op.teams[i];
            while (_t.ap > 0 && _t.alive > 0 && !_op.finished) {
                var _at = _t.cell;
                if (_op.guards[_at] > 0) strike_action(_op,_t,"Fire",_at);
                else if (strike_action(_op,_t,"Use",_at)) continue;
                else if (_op.kind == 7) {
                    // Split on insertion. Either team can cross over if its partner falls behind.
                    var _step = 5;
                    if (_at == 0) _step = i == 0 ? 2 : 1;
                    else if (_at == 1) _step = 3;
                    else if (_at == 2) _step = 4;
                    else if (!_op.intel) _step = _at == 4 ? 3 : 4;
                    if (!strike_action(_op,_t,"Move",_step)) break;
                }
                else if (_op.kind == 5) {
                    var _dest = 5;
                    if (_at == 0) _dest = (i == 1 ? 1 : 2);
                    else if (_at == 1) _dest = 3;
                    else if (_at == 2) _dest = 4;
                    else if (_at == 4 && !_op.severed[3] && array_length(_op.teams) == 1 && _op.round <= 4) _dest = 3;
                    if (!strike_action(_op,_t,"Move",_dest)) break;
                }
                else if (_op.extraction) {
                    // Delegated squads share the trench route, including retrieval after a loss.
                    var _route = [0,2,4,5];
                    var _goal = is_struct(_op.carrier) ? 0 : _op.cargo_cell;
                    if (_at == _goal) break;
                    var _next = array_get_index(_route,_at) + sign(_goal - _at);
                    if (!strike_action(_op,_t,"Move",_route[_next])) break;
                }
                else if (!strike_action(_op,_t,"Move", _at == 0 ? 2 : (_at == 2 ? 4 : 5))) break;
            }
        }
        strike_round(_op);
    }
}

// Resolve the receiving ship at extraction, since the fleet can change during a strike.
function strike_return_relic(_op) {
    var _ship = -1;
    if (_op.feat.strike_captain != "") {
        var _captain = fetch_unit_uid(_op.feat.strike_captain);
        if (is_struct(_captain) && _captain.ship_location >= 0) {
            var _index = _captain.ship_location;
            var _loc = obj_ini.ship_location[_index];
            if (obj_ini.ship_hp[_index] > 0 && (_loc == _op.star.name || (_loc == "home" && obj_ini.home_name == _op.star.name))) _ship = _index;
        }
    } else _ship = get_valid_player_ship(_op.star.name);
    var _place = _ship >= 0 ? obj_ini.ship[_ship] : "";
    var _id = scr_add_artifact("good","chapter_relic",0,_place,_ship);
    var _item = fetch_artifact(_id);
    _item.set_custom_name(_op.feat.relic_name);
    _item.set_custom_description("Recovered by " + global.chapter_name + " from the reliquary on " + _op.star.name + " " + scr_roman(_op.p) + ".");
    return _op.feat.relic_name + " (" + _item.get_type_name() + ") | " + _item.get_location_string();
}

function strike_settle(_op) {
    var _s = _op.star;
    var _p = _op.p;
    var _feat = _op.feat;
    if (_feat.strike_due < 0) return;
    var _c = _op.commander;
    _feat.strike_due = -1;
    _feat.strike_party = [];
    var _dead = [];
    var _wounds = 0;
    var _names = "";
    var _honoured = [];
    ground_bonds(_op.teams,_op.won);
    for (var i = 0; i < array_length(_op.teams); i++) {
        var _t = _op.teams[i];
        _names += " / " + _t.title;
        if (_op.won && _t.fought && is_struct(_t.squad) && !array_contains(_honoured,_t.squad)) {
            array_push(_honoured,_t.squad);
            if (!struct_exists(_t.squad,"strike_honours")) _t.squad.strike_honours = [];
            array_push(_t.squad.strike_honours,_op.title + " / " + strike_commander_label(_c) + " at " + _s.name + " " + scr_roman(_p));
        }
        var _save = _op.won && _t.medic;
        for (var j = 0; j < array_length(_t.members); j++) {
            var _m = _t.members[j];
            var _u = _m.unit;
            if (_m.hp <= 0 && _save) {
                _m.hp = 1;
                _save = false;
            }
            if (_m.hp <= 0) {
                if (_op.loss == "") _op.loss = " " + _u.name_role(false) + " was among the fallen.";
                array_push(_dead,_u.uid);
                continue;
            }
            if (_m.hp < _m.start) {
                _u.add_or_sub_health(_m.hp - _m.start);
                specialist_wound(_u);
                _wounds++;
            }
            if (struct_exists(_m,"backlash") && _m.backlash) _u.edit_corruption(2);
            if (_t.exposure_turns > 0) _u.edit_corruption(_t.exposure_turns);
            if (_t.fought) _u.add_exp(_op.won ? 3 : 1);
        }
    }
    for (var c = 0; c <= obj_ini.companies && array_length(_dead); c++) {
        for (var j = company_length(c)-1; j >= 0; j--) {
            var _u = fetch_unit([c,j]);
            if (!is_struct(_u) || !array_contains(_dead,_u.uid)) continue;
            _s.p_player[_p] = max(0,_s.p_player[_p]-_u.get_unit_size());
            _u.kill(true,true);
        }
    }
    _c.last_strike = obj_controller.turn;
    _c.kills += array_length(_dead);
    if (_op.won) {
        _c.status = _c.rank == "Herald" ? "Banished" : "Slain";
        if (_op.kind == 7) {
            _c.status = "Routed";
            delete_features(_s.p_feature[_p],eP_FEATURES.CAPILLARY_TOWERS);
            delete_features(_s.p_feature[_p],eP_FEATURES.RECLAMATION_POOLS);
            _s.p_influence[_p][eFACTION.TYRANIDS] = 0;
            if (_feat.strike_purge) detachment_cleanse(_s,eFACTION.TYRANIDS);
        } else if (_op.kind == 5) {
            delete_features(_s.p_feature[_p],eP_FEATURES.SYNAPSE_NEST);
            _s.p_influence[_p][eFACTION.TYRANIDS] = 0;
            if (_feat.strike_purge) detachment_cleanse(_s,eFACTION.TYRANIDS);
        } else if (_op.kind == 6) {
            _c.status = "Routed";
            _op.recovered = strike_return_relic(_op);
            delete_features(_s.p_feature[_p],eP_FEATURES.RELIC_VAULT);
            if (_feat.strike_purge) detachment_cleanse(_s,eFACTION.CHAOS);
        } else if (_op.kind == 4) {
            _c.status = "Routed";
            delete_features(_s.p_feature[_p],eP_FEATURES.TAU_COMMAND_POST);
            _s.p_influence[_p][eFACTION.TAU] = 0;
            if (_feat.strike_purge) detachment_cleanse(_s,eFACTION.TAU);
        } else if (_op.kind == 3) {
            _c.status = "Entombed";
            seal_tomb_world(_s.p_feature[_p]);
        } else if (_op.kind == 0) {
            delete_features(_s.p_feature[_p],eP_FEATURES.GENE_STEALER_CULT);
            _s.p_influence[_p][eFACTION.TYRANIDS] = 0;
            _s.p_influence[_p][eFACTION.GENESTEALER] = 0;
        } else if (_op.kind == 1) {
            var _boss = strike_feature(_s,_p,eP_FEATURES.ORKWARBOSS);
            // A stronghold commander is never the faction leader, even if
            // the Warboss moves here between the battle and the strike.
            if (_c.primary && is_struct(_boss) && _boss == _feat && _boss.name == _c.name) {
                with (_boss) kill_warboss();
                obj_controller.faction_defeated[eFACTION.ORK] = 1;
            }
            delete_features(_s.p_feature[_p],eP_FEATURES.ORKSTRONGHOLD);
        } else delete_features(_s.p_feature[_p],eP_FEATURES.CHAOS_GATE);
        if (_feat.strike_purge && (_op.kind == 0 || _op.kind == 2)) detachment_cleanse(_s,_op.kind == 2 ? eFACTION.CHAOS : eFACTION.TYRANIDS);
    } else {
        _c.status = "Escaped";
        _c.escapes++;
        if (_op.kind == 5 || _op.kind == 7) _s.p_tyranids[_p] = max(2,_s.p_tyranids[_p]);
        if (_op.kind == 6) _s.p_traitors[_p] = max(1,_s.p_traitors[_p]);
        if (_op.kind == 4) _s.p_tau[_p] = max(1,_s.p_tau[_p]);
        if (_op.kind == 3) _s.p_necrons[_p] = max(3,_s.p_necrons[_p]);
        if (_op.kind == 0) _s.p_tyranids[_p] = max(1,_s.p_tyranids[_p]);
        if (_op.kind == 1) _s.p_orks[_p] = max(1,_s.p_orks[_p]);
        if (_op.kind == 2) {
            if (_feat.summons == "Daemons") _s.p_demons[_p] = max(1,_s.p_demons[_p]);
            else _s.p_traitors[_p] = max(1,_s.p_traitors[_p]);
        }
    }
    var _target = " / " + strike_command_history(_c) + " | " + _c.status;
    var _outcome = " | Enemy regrouped";
    if (_op.won) {
        _outcome = " | Objective destroyed";
        if (_op.kind == 3) _outcome = " | Tomb sealed";
        if (_op.kind == 7) _outcome = " | Capillary network poisoned, local Tyranid influence cleared";
        if (_op.kind == 5) _outcome = " | Hive Tyrant slain, synapse broken";
        if (_op.kind == 6) _outcome = " | Recovered " + _op.recovered;
        if (_op.kind == 4) _outcome = " | Cipher extracted, local Tau influence cleared";
    }
    var _report = "Strike | " + _s.name + " " + scr_roman(_p) + " | " + _op.title + _target
        + _outcome + " | " + _feat.strike_command + _names
        + " | Killed " + string(array_length(_dead)) + " | Wounded " + string(_wounds);
    _op.account = strike_chronicle(_op);
    battle_report_add(_report + "\n" + _op.account,obj_controller.turn,obj_ini.sector_handler.date());
    _op.log = _report;
}

// The queue is built once, after both turn-end combat loops, before purge cleanup.
function strike_collect() {
    var _pending = [];
    with (obj_star) {
        for (var p = 1; p <= planets; p++) {
            for (var j = 0; j < array_length(p_feature[p]); j++) {
                var _feat = p_feature[p][j];
                if (!struct_exists(_feat,"strike_due") || _feat.strike_due < 0 || _feat.strike_due > obj_controller.turn) continue;
                if (p_type[p] == "Dead" || (_feat.f_type == eP_FEATURES.TAU_COMMAND_POST && p_tau[p] > 0)
                    || (_feat.f_type == eP_FEATURES.NECRON_TOMB && (_feat.sealed || !_feat.awake)) || (array_contains([eP_FEATURES.CHAOS_GATE,eP_FEATURES.RELIC_VAULT],_feat.f_type) && p_chaos[p]+p_traitors[p]+p_demons[p] > 0)
                    || (array_contains([eP_FEATURES.GENE_STEALER_CULT,eP_FEATURES.SYNAPSE_NEST,eP_FEATURES.CAPILLARY_TOWERS,eP_FEATURES.RECLAMATION_POOLS],_feat.f_type) && p_tyranids[p] > 0)
                    || (array_contains([eP_FEATURES.ORKSTRONGHOLD,eP_FEATURES.ORKWARBOSS],_feat.f_type) && p_orks[p] > 0)) {
                    _feat.strike_due = -1;
                    continue;
                }
                array_push(_pending,{star:id,p:p,feat:_feat});
            }
        }
    }
    return _pending;
}

/// @self Id.Instance.obj_turn_end
function strike_next() {
    if (is_undefined(strike_queue)) strike_queue = strike_collect();
    while (array_length(strike_queue)) {
        var _pending = array_pop(strike_queue);
        var _op = strike_create(_pending.star,_pending.p,_pending.feat);
        if (_op.auto_run || obj_controller.turn > _op.feat.strike_limit) {
            if (_op.auto_run) strike_delegate(_op);
            strike_settle(_op);
        } else {
            strike_current = _op;
            return true;
        }
    }
    return false;
}

function strike_button(_x,_y,_w,_label,_selected = false) {
    var _over = point_in_rectangle(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0),_x,_y,_x+_w,_y+42);
    var _ink = _selected ? $83d2eb : $add1be;
    field_box(_x,_y,_w,42,_over ? $424739 : (_selected ? $2a382d : $201f19));
    field_box(_x,_y,_w,42,_over ? c_white : _ink,true);
    field_text(_x+12,_y+9,_label,_w-24,_ink,1.05);
    return _over && mouse_check_button_pressed(mb_left);
}

function strike_passage(_text,_y,_h) {
    draw_set_color(c_white);
    var _scale = min(1.15,_h / max(1,string_height_ext(_text,25,1170)));
    draw_text_ext_transformed(112,_y,_text,25,1170,_scale,_scale,0);
}

function strike_scene_draw(_op) {
    var _gold = $83d2eb;
    field_box(88,238,1400,506,$201f19);
    field_box(88,238,1400,506,$574837,true);
    if (_op.scene == "entry") {
        field_text(112,264,"I     /     THE APPROACH",1200,_gold,1.4);
        strike_passage(_op.opening,326,132);
        strike_passage(_op.guide + " can take a side passage to the " + _op.zones[4] + ". The alternative is to keep the formation tight.",475,85);
        field_text(112,602,"Flank     /     Remove " + string(_op.scouted ? 3 : 2) + " guards at the " + _op.zones[4] + (_op.scouted ? " with Scout guidance." : "."),1280,_gold);
        field_text(112,650,"Close ranks     /     Prevent the first hit from enemy fire or an ambush.",1280,_gold);
        if (strike_button(88,795,470,"Take the side passage")) strike_approach(_op,true);
        else if (strike_button(580,795,470,"Close ranks")) strike_approach(_op,false);
    } else if (_op.scene == "challenge") {
        var _e = _op.encounter;
        var _spec = _e.discipline >= 0;
        var _title = _spec ? _e.role_name + "   /   " + _e.card[0] : "Single combat";
        field_text(112,264,"II   /   " + _op.zones[5] + "   /   " + _title,1300,_gold,1.4);
        field_text(112,315,_e.hero + "     /     " + _e.team.title + (_e.weapon == "" ? "" : "     /     " + _e.weapon),1320,_gold);
        var _prompt = _spec ? _e.card[1] : "At the " + _op.zones[5] + ", " + _e.foe + " steps into the squad's path. Will you meet the challenge?";
        strike_passage(_prompt,362,90);
        var _support = is_struct(_e.second) ? _e.second.unit.name_role(false) + " can take command of the objective." : "He stands alone.";
        strike_passage(_support,456,58);
        var _benefit = _op.kind == 2 && is_struct(_e.second) ? " and arm one charge" : "";
        if (_spec && _e.protect) _benefit += " and block the next ordinary hit";
        if (_spec && _e.extra_ap) _benefit += " and gain one action";
        field_text(112,501,strike_test_text(_op,_e),1320,c_white);
        field_text(112,538,string(_e.odds) + "% to break up to " + string(_spec ? _e.cut : 4) + " guards" + _benefit + ".",1320,_gold);
        var _risk = _spec ? "25%" : "35%";
        field_text(112,579,"Failure costs up to " + _risk + " of maximum health." + (_e.discipline == 0 ? " Psychic backlash adds 2 corruption before wards." : ""),1320,c_white);
        field_text(112,625,"Hold formation to drive back one guard without a test. Commanders must still be slain in battle.",1320,_gold);
        if (array_length(_op.options) > 1) {
            field_text(112,680,"Approach " + string(_op.option_index+1) + " of " + string(array_length(_op.options)) + "     /     Choose a brother from the squad at the objective.",1300,c_white);
            if (strike_button(1080,795,190,"Previous")) strike_select_challenge(_op,_op.option_index-1);
            else if (strike_button(1290,795,198,"Next brother")) strike_select_challenge(_op,_op.option_index+1);
        }
        if (strike_button(88,795,470,_spec ? _e.card[0] : "Accept the challenge")) strike_answer(_op,true);
        else if (strike_button(580,795,470,"Hold formation")) strike_answer(_op,false);
    } else {
        field_text(112,264,"II     /     " + _op.zones[5],1200,_gold,1.4);
        strike_passage(_op.duel,335,220);
        field_text(112,597,_op.roll_text,1280,_gold);
        field_text(112,653,_op.effect,1280,c_white);
        if (strike_button(88,795,470,"Return to the strike")) _op.scene = "";
    }
}

/// @self Id.Instance.obj_turn_end
function strike_draw(_op) {
    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_font(fnt_40k_14b);
    var _gold = $83d2eb;
    var _green = $add1be;
    var _red = $798fea;
    field_box(0,0,1600,900,$110f0c);
    field_box(48,36,1504,832,$574837,true);
    field_text(88,70,"STRIKE OPERATIONS     /     " + _op.star.name + " " + scr_roman(_op.p),1200,_green);
    field_text(88,109,_op.title,1400,_gold,1.8);
    field_text(88,146,_op.intel_line,1410,_green);
    field_text(88,177,_op.brief,1410,c_white,1.1);
    if (!_op.finished && _op.scene != "") {
        strike_scene_draw(_op);
        return;
    }
    if (!_op.finished) field_text(88,736,_op.log,1410,_gold,1.1);
    if (_op.finished) {
        var _success = ["CULT BROKEN","COMMANDER SLAIN","GATE DESTROYED","TOMB SEALED","CIPHER EXTRACTED","HIVE TYRANT SLAIN","RELIC RECOVERED","CAPILLARIES POISONED"];
        field_text(88,251,_op.won ? _success[_op.kind] : "ENEMY REGROUPING",1400,_op.won ? _green : _red,1.7);
        strike_passage(_op.account,317,277);
        strike_passage(_op.log,615,122);
        if (strike_button(88,795,280,"Continue")) {
            strike_current = undefined;
            alarm[1] = 1;
        }
        return;
    }
    var _line = _op.teams;
    if (!_op.started) {
        var _total = array_length(_op.pool);
        field_text(88,219,"AVAILABLE ON THE SURFACE     /     " + string(array_length(_line)) + " of 2 selected     /     "
            + string(max(0,_op.feat.strike_limit-obj_controller.turn)) + " turns to postpone",1350,_green);
        if (!_total) field_text(88,320,"No eligible Marines here. Postpone and land reinforcements, or abandon the objective.",1400,_red);
        for (var i = 0; i < 8; i++) {
            var _index = _op.page * 8 + i;
            if (_index >= _total) break;
            var _t = _op.pool[_index];
            var _pos = array_get_index(_line,_t);
            var _desc = (_pos >= 0 ? "[X]   " : "[   ]   ") + _t.title + "     /     " + string(_t.alive) + " Marines"
                + "     /     " + string(ceil(_t.hp)) + " HP"
                + (is_struct(_t.squad) ? "     /     Cohesion " + string(_t.squad.cohesion) : "")
                + (_t.tech ? "     Techmarine" : "") + (_t.psy ? "     Librarian" : "") + (_t.medic ? "     Apothecary" : "")
                + (is_struct(_t.preacher) ? "     Chaplain" : "") + (_t.scouts ? "     Scouts" : "");
            if (strike_button(88,264+i*50,1400,_desc,_pos >= 0)) {
                if (_pos >= 0) array_delete(_line,_pos,1);
                else if (array_length(_line) < 2) array_push(_line,_t);
            }
        }
        if (_op.page > 0 && strike_button(88,675,160,"Previous")) _op.page--;
        if ((_op.page+1)*8 < _total && strike_button(270,675,160,"Next")) _op.page++;
        if (array_length(_line) && strike_button(88,795,270,"Lead strike",true)) {
            _op.started = true;
            strike_opening(_op);
            _op.scene = "entry";
            return;
        }
        if (_total && strike_button(374,795,360,array_length(_line) ? "Delegate selected squads" : "Delegate selection and strike")) {
            strike_delegate(_op);
            strike_settle(_op);
        }
        if (obj_controller.turn < _op.feat.strike_limit && strike_button(975,795,240,"Postpone")) {
            _op.feat.strike_due = obj_controller.turn + 1;
            strike_current = undefined;
            alarm[1] = 1;
        }
        if (strike_button(1230,795,258,"Abandon")) {
            _op.finished = true;
            strike_settle(_op);
        }
        return;
    }
    field_text(88,223,"ROUND " + string(_op.round) + " / 6     |     Two actions per squad. Click a linked zone to advance or fire.",1300,_green);
    var _x = [90,370,370,650,650,930];
    var _y = [437,303,572,303,572,437];
    draw_set_color($776e5b);
    for (var i = 0; i < 6; i++) {
        for (var j = 0; j < array_length(_op.links[i]); j++) {
            var _n = _op.links[i][j];
            draw_line_width(_x[i]+105,_y[i]+42,_x[_n]+105,_y[_n]+42,3);
        }
    }
    for (var i = 0; i < array_length(_line); i++) {
        var _t = _line[i];
        if (strike_button(1175,280+104*i,318,string(i+1)+"  "+_t.title,i == _op.active)) _op.active = i;
        field_text(1176,330+104*i,string(_t.alive)+" alive   |   "+string(_t.ap)+" AP   |   "+_op.zones[_t.cell],312,_green);
    }
    var _unit = _line[_op.active];
    for (var i = 0; i < 6; i++) {
        var _here = _unit.cell == i;
        var _tag = "";
        for (var j = 0; j < array_length(_line); j++) {
            if (_line[j].cell == i && _line[j].alive > 0) _tag += " [" + string(j+1) + "]";
        }
        var _foes = _op.guards[i];
        var _label = _op.zones[i] + _tag;
        if (strike_button(_x[i],_y[i],210,_label,_here)) {
            var _act = _here || (_foes && i != 5) ? "Fire" : "Move";
            if (!strike_action(_op,_unit,_act,i)) _op.log = _op.kind == 3 ? "Clear a relay and disable it before entering the core. Check AP and route." : "Check AP and route. Clear your zone before moving.";
        }
        field_box(_x[i],_y[i]+42,210,38,$201f19);
        field_text(_x[i]+12,_y[i]+48,_foes ? "Hostiles  "+string(_foes) : "Clear",186,_foes ? _red : _green);
    }
    var _hint = "Click your own zone to assault. Guard blocks one round of enemy fire. Switch squads using the roster.";
    var _cipher_action = "Seize cipher";
    if (_op.kind == 4) {
        if (is_struct(_op.carrier)) {
            _hint = "Cipher carrier: " + _op.carrier.title + " at " + _op.zones[_op.carrier.cell] + ". Return to Landing. Guard or keep an escort in the same zone to avoid drone fire.";
            _cipher_action = "Cipher secured";
        } else {
            _hint = "Cipher at " + _op.zones[_op.cargo_cell] + ". Clear the zone and spend one action to collect it.";
            if (_op.intel) _cipher_action = "Recover cipher";
        }
    }
    var _relic_action = "Retrieve relic";
    var _dose = "Poison feeder";
    if (_op.kind == 7) {
        _hint = "West " + (_op.poisoned[3] ? "poisoned" : "active") + "   /   East " + (_op.poisoned[4] ? "poisoned" : "active");
        _hint += _op.intel ? "   /   Heart exposed. Doses " + string(_op.charges) + "/2. An Apothecary delivers both." : "   /   Clear and poison both feeders before entering the Heart.";
        if (_unit.cell == 5) _dose = "Dose Heart " + string(_op.charges) + "/2";
    } else if (_op.kind == 5) {
        _hint = "West node: " + (_op.severed[3] ? "severed" : "active") + "  |  East node: " + (_op.severed[4] ? "severed" : "active")
            + (_op.intel ? "  |  Spire exposed" : "  |  Spire gains one guard each round until a node falls.");
    } else if (_op.kind == 6) {
        if (!_op.intel && !_op.blessed && (_unit.cell == 3 || _unit.cell == 4)) _relic_action = "Consecrate shrine";
        _hint = "Relic at " + _op.zones[_op.cargo_cell] + ". Clear the zone and retrieve it.";
        if (is_struct(_op.carrier)) _hint = "Bearer: " + _op.carrier.title + ". Return to Landing.";
        _hint += _op.blessed ? " Shrine consecrated." : " A Chaplain or Librarian protects the bearer squad from corruption.";
    }
    field_text(88,686,_hint,1400,c_white);
    var _use = ["Search for trail","Sabotage fuel dump","Arm charges  " + string(_op.charges)+"/3", _op.intel ? "Seal locks  " + string(_op.charges) + "/2" : "Disable relay",_cipher_action,"Sever node",_relic_action,_dose];
    if (_op.extraction && is_struct(_op.carrier)) {
        field_text(94,804,"Return to Landing",310,_green);
    } else if (strike_button(88,795,310,_use[_op.kind],true) && !strike_action(_op,_unit,"Use",_unit.cell)) _op.log = "Clear the required zone and spend one AP there.";
    if (strike_button(418,795,195,"Guard")) strike_action(_op,_unit,"Guard",_unit.cell);
    if (strike_button(967,795,245,"End round")) strike_round(_op);
    if (strike_button(1230,795,258,"Withdraw")) _op.finished = true;
    if (_op.finished) strike_settle(_op);
}
