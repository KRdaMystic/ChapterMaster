/// @param {Struct.PlanetFeature|Struct.PlayerForge} _feature
function FeatureSelected(_feature, _system, _planet) constructor {
    feature = _feature;
    main_slate = new DataSlateMKTwo();
    exit_sequence = false;
    entrance_sequence = true;
    remove = false;
    destroy = false;
    exit_count = 0;
    enter_count = 18;
    planet_data = _system.get_planet_data(_planet);

    if (feature.f_type == eP_FEATURES.FORGE) {
        var _worker_caps = [
            2,
            4,
            8,
        ];
        worker_capacity = _worker_caps[feature.size - 1];
        techs = collect_role_group(SPECIALISTS_TECHS, obj_star_select.target.name);
        feature.techs_working = 0;
        for (var i = 0; i < array_length(techs); i++) {
            var _cur_tech = techs[i];
            if (_cur_tech.assignment() == "forge") {
                if (_cur_tech.job.planet == planet_data.planet) {
                    feature.techs_working++;
                    if (feature.techs_working == worker_capacity) {
                        break;
                    }
                }
            }
        }
    }

    draw_planet_features = function(xx, yy) {
        draw_set_halign(fa_center);
        draw_set_font(fnt_40k_14);
        if (exit_sequence) {
            xx -= 25 * exit_count;
            main_slate.draw(xx, yy, 1.38, 1.38);
            exit_count++;
            if (xx - 25 <= obj_star_select.main_data_slate.XX) {
                remove = true;
            }
        } else if (entrance_sequence) {
            enter_count--;
            xx -= 25 * enter_count;
            if (enter_count == 1) {
                entrance_sequence = false;
            }
            main_slate.draw(xx, yy, 1.38, 1.38);
        } else {
            main_slate.draw(xx, yy, 1.4, 1.4);
        }
        var area_width = main_slate.width;
        var generic = false;
        var title = "";
        var body = "";
        var _button_tooltip = "";
        draw_set_color(c_green);
        if (point_and_click(draw_unit_buttons([xx + 12, yy + 20], "<---", [1, 1], c_red))) {
            exit_sequence = true;
        }
        switch (feature.f_type) {
            case eP_FEATURES.FORGE:
                draw_text_transformed(xx + (area_width / 2), yy + 10, "Chapter Forge", 2, 2, 0);
                draw_set_halign(fa_left);
                draw_set_color(c_gray);

                draw_text(xx + 10, yy + 50, $"Working Techs : {feature.techs_working}/{worker_capacity}");
                if (point_and_click(draw_unit_buttons([xx + 10, yy + 70], "Assign To Forge", [1, 1], c_red))) {
                    obj_controller.unit_profile = false;
                    obj_controller.view_squad = false;
                    group_selection(techs, {purpose: "Forge Assignment", purpose_code: "forge_assignment", number: worker_capacity, system: planet_data.system, feature: feature, planet: planet_data.planet, selections: []});
                }
                //TODO move over to using the draw button object ot streamline this
                var next_position = [
                    xx + 10,
                    yy + 95,
                ];
                if (feature.size < 3) {
                    var upgrade_cost = 2000 * feature.size;
                    var last_button = draw_unit_buttons(next_position, $"Upgrade Forge ({upgrade_cost} req)", [1, 1], c_red);
                    next_position = [
                        last_button[0],
                        last_button[3],
                    ];
                    if (point_and_click(last_button) && obj_controller.requisition >= upgrade_cost) {
                        obj_controller.requisition -= upgrade_cost;
                        feature.size++;
                        worker_capacity *= 2;
                    }
                }
                if (feature.size > 1 && !feature.vehicle_hanger) {
                    var upgrade_cost = 3000;
                    var build_coords = draw_unit_buttons(next_position, $"Build Vehicle Hanger({upgrade_cost} req)", [1, 1], c_red);
                    if (scr_hit(build_coords)) {
                        tooltip_draw("Required to Build Vehicles in the Forge");
                    }
                    if (point_and_click(build_coords) && obj_controller.requisition >= upgrade_cost) {
                        feature.vehicle_hanger = 1;
                        obj_controller.requisition -= upgrade_cost;
                        array_push(obj_controller.player_forge_data.vehicle_hanger, [obj_controller.selected.name, planet_data.planet]);
                    }
                } else if (feature.vehicle_hanger) {
                    draw_text(next_position[0], next_position[1], "Forge has a vehicle hanger");
                    //TODO somthing if the forge has a hanger
                }
                break;
            case eP_FEATURES.NECRON_TOMB:
                generic = true;
                if (feature.awake == 0 && feature.sealed == 0) {
                    title = "Dormant Necron Tomb";
                    body = "Scans indicate a Necron Tomb lies hidden under the surface of the planet, all signs indicate the tombis dormant as we must hope it remains";
                } else if (feature.sealed) {
                    title = "Sealed Necron Tomb";
                    body = "Exterminatus and standard imperial armaments are no proof against the Necron Scourge with any luck those sealed within this tomb will remain there";
                } else if (feature.awake) {
                    title = "Awake Tomb";
                    body = "Reduce Necron strength below 3 to launch a tomb closure strike. A Plasma Bomb can seal it immediately in manual combat.";
                }
                break;
            case eP_FEATURES.ARTIFACT:
                generic = true;
                title = "Unknown Artifact";
                body = "Unload Marines onto the planet to search for the artifact";
                break;
            case eP_FEATURES.ANCIENT_RUINS:
                generic = true;
                title = "Ancinet Ruins";
                body = "Unload Marines onto the planet to explore the ruins";
                break;
            case eP_FEATURES.STC_FRAGMENT:
                generic = true;
                title = "STC Fragment";
                body = $"Unload a {obj_ini.player_role_data[eROLE.TECHMARINE].role} and whatever entourage you deem necessary to recover the STC Fragment";
                break;
            case eP_FEATURES.GENE_STEALER_CULT:
                generic = true;
                var cult_control = planet_data.population_influences[eFACTION.TYRANIDS];
                title = $"Cult of {feature.name}";
                var control_string = "";
                if (cult_control < 25) {
                    control_string = "currently has limited influence on the planet but is fast gaining speed";
                } else if (cult_control < 50) {
                    control_string = "Is rapidly gaining momentum with the planets populace and will soon sieze control of the planet if left unchecked";
                } else if (cult_control < 75) {
                    control_string = "Has managed to galvanise the populace to overcome the former governor of the planet turning much of the local pdf to it's cause, it must be stopped, lest it spread.";
                } else {
                    control_string = "The cult’s rot and control of the planet is complete; even if the cult can be dismantled, the corruption is great and the population will need significant purging and monitoring to remove the taint";
                }
                body = $"The Cult of {feature.name} {control_string}";
                break;
            case eP_FEATURES.VICTORY_SHRINE:
                draw_text_transformed(xx + (area_width / 2), yy + 10, "Victory Shrine", 2, 2, 0);
                draw_set_halign(fa_left);
                draw_set_color(c_gray);
                break;
            case eP_FEATURES.MONASTERY:
                fortress_panel(self, xx, yy, area_width);
                break;
            case eP_FEATURES.CAPILLARY_TOWERS:
            case eP_FEATURES.RECLAMATION_POOLS:
                title = feature.f_type == eP_FEATURES.CAPILLARY_TOWERS ? "Capillary Towers" : "Reclamation Pools";
                generic = true;
                body = "Defeat the surface swarm to launch Poison the Capillaries. Send an Apothecary to help destroy the feeding network.";
                break;
            case eP_FEATURES.SYNAPSE_NEST:
                title = feature.planet_display;
                generic = true;
                body = "Defeat the swarm and sever the synapse nodes to hunt its Hive Tyrant.";
                break;
            case eP_FEATURES.RELIC_VAULT:
                title = feature.planet_display;
                generic = true;
                body = "Defeat the remaining Chaos forces to recover " + feature.relic_name + ".";
                break;
            case eP_FEATURES.TAU_COMMAND_POST:
                title = feature.planet_display;
                generic = true;
                body = "Defeat the defenders and extract the command cipher to dismantle the local Tau network.";
                break;
            case eP_FEATURES.CHAOS_SHRINE:
                title = feature.planet_display;
                generic = true;
                body = feature.chanting ? "Heretics are calling " + feature.summons + ". Turns until the breach " + string(max(0,feature.ritual_at - obj_controller.turn)) + ". Destroy the mortal force to interrupt the ritual." : "A concealed altar. Eliminate the heretics before they can begin their ritual.";
                cult_watch_site(feature);
                body += " Disruption " + string(feature.disruption) + "/5.";
                if (feature.delayed) body += " A Librarian has delayed this ritual.";
                break;
            case eP_FEATURES.CHAOS_GATE:
                title = "Chaos Gate";
                generic = true;
                body = "The gate summons " + feature.summons + ". Defeat all Chaos forces and send a strike force to destroy the shrine. Reinforcements in " + string(max(0, feature.next_wave - obj_controller.turn)) + " turns.";
                break;
            case eP_FEATURES.ORKSTRONGHOLD:
                title = "Ork Stronghold";
                generic = true;
                if (planet_data.planet_forces[eFACTION.ORK]) {
                    body = $"For as long as this Stronghold stands the orks here will continue to fortify it. The larger it gets the greater the capacity of this planet to produce orkish machines of war and ships and the better protected the ork forces will be from bombardment";
                } else {
                    body = "Without a force of orks to hold it together the fortress is slowly pulled apart from within by the inhabitants, It's capabilities will constantly decrease until soon there will be nothing left";
                }
                break;
            case eP_FEATURES.RECRUITING_WORLD:
                generic = true;
                var _planet = planet_data.planet;
                var _star = obj_star_select.target;
                var p_data = _star.get_planet_data(_planet);
                var _recruit_world = p_data.get_features(eP_FEATURES.RECRUITING_WORLD)[0];
                var _spare_apoth_points = p_data.get_local_apothecary_points();
                title = "Marine Recruitment";
                body = $"There are {_spare_apoth_points} apothecary rescource points available for recruit screening,\n\n";
                var _recruit_find_chance = find_recruit_success_chance(_spare_apoth_points, _star, _planet, 1);

                body += $"There is a {_recruit_find_chance * 100}% of producing a successful recruit this month on the basis of the available apothecary time to screen candidates and the chances of the aspirants passing their trials to an acceptable standard,\n\n";

                if ((obj_controller.faction_status[p_data.current_owner] == "War" || obj_controller.faction_status[p_data.current_owner] == "Antagonism") && (p_data.player_disposition <= 50)) {
                    // TODO LOW RECRUITING_DIALOG // Make this more dynamic.
                    if (_recruit_world.recruit_type == 0) {
                        body += "Since our relations with the populations' faction are... strained, we are having to do our recruiting operation covertly,\n\n";
                    } else {
                        body += "Since our relations with the populations' faction are... strained, we are having to do our recruiting operation covertly,";
                        body += " our brothers are authorized to use more extreme methods of recruitment,\n\n";
                    }
                } else if (obj_controller.faction_status[p_data.current_owner] == "War" || obj_controller.faction_status[p_data.current_owner] == "Antagonism") {
                    if (_recruit_world.recruit_type == 0) {
                        body += "The population has grown accustomed to us and their Governor has given us the clear to openly recruit,\n\n";
                    } else {
                        body += "The population has grown accustomed to us and their Governor has given us the clear to openly recruit,";
                        body += " however our brothers are still authorized to use more extreme methods of recruitment regardless,\n\n";
                    }
                } else if (_recruit_world.recruit_type == 1) {
                    body += "We've authorized our brothers to use more extreme methods of recruitment, should we really allow this Milord?\n\n";
                }

                if (p_data.player_disposition < 100) {
                    body += "To increase recruit success chance more apothecaries will be required on the planet surface, we could also deploy garrisons to make the population more friendly to our chapter.";
                } else {
                    body += "To increase recruit success chance more apothecaries will be required on the planet surface.";
                }
                break;
            case eP_FEATURES.MISSION:
                feature.draw_data = {
                    x1: xx,
                    y1: yy,
                    w: area_width,
                };
                feature.planet_draw_feature_selected();
        }
        if (generic) {
            if (struct_exists(feature,"commander") && is_struct(feature.commander)) {
                body = strike_command_history(feature.commander) + "\n\n" + body;
            }
            draw_text_ext_transformed(xx + (area_width / 2), yy + 5, title, -1, area_width - 20, 2, 2, 0);

            draw_set_halign(fa_left);
            draw_set_color(c_gray);
            draw_text_ext(xx + 10, yy + 40, body, -1, area_width - 20);
        }
        return "done";
    };
}

// The feature slate is 511 x 350 when open. Keep all input within its hit box.
function fortress_button(_x, _y, _width, _text, _enabled) {
    var _hot = _enabled && scr_hit(_x, _y, _x + _width, _y + 30);
    field_box(_x, _y, _width, 30, _hot ? make_color_rgb(85, 65, 35) : make_color_rgb(23, 35, 37));
    field_box(_x, _y, _width, 30, _enabled ? c_gray : c_dkgray, true);
    field_text(_x + 8, _y + 5, _text, _width - 16, _enabled ? c_white : c_gray);
    return _enabled && point_and_click([_x, _y, _x + _width, _y + 30], 12);
}

function fortress_panel(_view, _x, _y, _width) {
    if (_view.entrance_sequence || _view.exit_sequence) return;
    var _world = _view.planet_data;
    if (_world.planet != obj_controller.selecting_planet || _world.system != obj_star_select.target) return;
    if (!struct_exists(_view, "fortress_choice")) {
        _view.fortress_choice = -1;
        _view.fortress_note = "";
        _view.fortress_seat = fortress_other_seat(_world);
    }
    var _keep = fortress_site(_world);
    var _gold = make_color_rgb(235, 198, 126);
    var _pale = make_color_rgb(178, 206, 207);
    var _w = _width - 40;
    var _left = _x + 20;
    var _plans = fortress_plans();
    var _job = obj_ini.fortress_project;
    var _req = obj_controller.requisition;
    draw_set_halign(fa_left);
    draw_set_font(cjk_font(fnt_40k_14b));
    field_text(_left + 65, _y + 15, is_struct(_keep) ? _keep.name : "Fortress Monastery", _w - 208, _gold, 1.2);
    field_text(_left + _w - 135, _y + 16, string(_req) + " req", 135, c_white);
    var _where = _world.system.name + " " + scr_roman(_world.planet);
    field_text(_left, _y + 52, _where + "    /    " + string(_world.player_forces) + " deployed    /    Fortification " + string(_world.fortification_level) + "/6", _w, _pale);
    if (is_struct(_job)) {
        var _plan = _plans[_job.kind];
        field_text(_left, _y + 96, _plan.label + "    /    " + _job.star + " " + scr_roman(_job.planet), _w, _gold, 1.12);
        var _done = _job.duration - _job.remaining;
        field_box(_left, _y + 132, _w, 8, c_dkgray);
        field_box(_left, _y + 132, _w * _done / _job.duration, 8, _gold);
        field_text(_left, _y + 154, string(_job.remaining) + " turns remaining    /    " + string(_job.paid) + " req committed", _w, c_white);
        field_text(_left, _y + 190, _job.pause == "" ? "Construction underway" : "Paused    " + _job.pause, _w, _pale);
        field_text(_left, _y + 222, _plan.effect, _w, c_gray);
        var _cancel = _view.fortress_choice == -2;
        var _refund = floor(_job.paid * _job.remaining / _job.duration);
        if (fortress_button(_left, _y + 278, _w - 105, (_cancel ? "Confirm cancellation" : "Cancel project") + "   /   +" + string(_refund) + " req", true)) {
            if (_cancel) {
                fortress_cancel(_job);
                _view.fortress_choice = -1;
            } else _view.fortress_choice = -2;
        }
        if (_cancel && fortress_button(_left + _w - 95, _y + 278, 95, "Keep", true)) _view.fortress_choice = -1;
        return;
    }
    var _found = !is_struct(_keep);
    var _repair = !_found && (!_keep.player_controlled() || _world.current_owner != eFACTION.PLAYER);
    if (_found || _repair) {
        var _kind = _found ? 0 : 1;
        var _plan = _plans[_kind];
        var _why = fortress_blocker(_world, _keep, _kind);
        if (_view.fortress_seat != "") _why = "Active Chapter seat    /    " + _view.fortress_seat;
        field_text(_left, _y + 94, _plan.label + "    /    " + string(_plan.cost) + " req    /    " + string(_plan.turns) + " turns", _w, _gold);
        field_text(_left, _y + 128, _plan.effect, _w, c_white);
        field_text(_left, _y + 160, "Keep a landing force here until work is complete.", _w, _pale);
        field_text(_left, _y + 190, "Trade and home recalls will use this system.", _w, _pale);
        if (_why == "" && _req < _plan.cost) _why = "Insufficient requisition.";
        field_text(_left, _y + 232, _why == "" ? "Ready for construction" : _why, _w, _gold);
        var _confirm = _view.fortress_choice == _kind;
        if (fortress_button(_left, _y + 274, _w, _confirm ? "Confirm Chapter seat at " + _where : _plan.label, _why == "")) {
            if (_confirm) {
                _view.fortress_note = fortress_start(_world, _kind);
                _view.fortress_choice = -1;
            } else _view.fortress_choice = _kind;
        }
        field_text(_left, _y + 311, _view.fortress_note, _w, c_gray);
        return;
    }
    var _summary = fortress_available(_world, _keep) ? _keep.last_service : "Under siege    /    Services suspended";
    if (_summary == "") _summary = "Chapter seat    /    Select a facility to inspect it.";
    field_text(_left, _y + 79, _summary, _w, c_gray);
    for (var i = 2; i < array_length(_plans); i++) {
        var _plan = _plans[i];
        var _col = (i - 2) % 2;
        var _row = floor((i - 2) / 2);
        var _label = _plan.label + (_keep[$ _plan.key] ? "   /   Built" : "   /   " + string(_plan.cost));
        if (fortress_button(_left + _col * (_w / 2 + 4), _y + 112 + 37 * _row, _w / 2 - 4, _label, true)) {
            _view.fortress_choice = i;
            _view.fortress_note = "";
        }
    }
    var _kind = _view.fortress_choice;
    if (_kind >= 2) {
        var _plan = _plans[_kind];
        var _why = fortress_blocker(_world, _keep, _kind);
        field_text(_left, _y + 234, _plan.effect, _w, _gold);
        if (_why == "" && _req < _plan.cost) _why = "Insufficient requisition.";
        var _build = "Build " + _plan.label + "   /   " + string(_plan.cost) + " req   /   " + (_plan.turns ? string(_plan.turns) + " turns" : "Immediate");
        if (fortress_button(_left, _y + 271, _w, _why == "" ? _build : _why, _why == "")) {
            _view.fortress_note = fortress_start(_world, _kind);
            _view.fortress_choice = -1;
        }
    } else {
        field_text(_left, _y + 237, "Lasers " + string(_world.defence_lasers) + "    /    Missiles " + string(_world.defence_silos)
            + "    /    Defences " + string(_world.ground_defences), _w, _pale);
    }
    field_text(_left, _y + 310, _view.fortress_note, _w, c_gray);
}
