// The recovery line is also present in older saves. Keep the stored description
// intact and use the saved ID so the same relic always has the same history.
function librarium_artifact_description(_item) {
    var _text = _item.get_description();
    if (!string_starts_with(_text,"Recovered by ") || string_pos(" from the reliquary on ",_text) == 0) return _text;

    var _type = _item.get_type_name();
    var _lore;
    switch (_type) {
        case "Relic Blade":
            _lore = [
                "Each notch in the guard marks a brother avenged.",
                "Its last bearer died standing, both hands still locked around the hilt.",
                "The names of seven fallen duellists run the length of the fuller."
            ];
            break;
        case "Plasma Gun":
            _lore = [
                "Its coils still bear the white scars of the last stand at the breach.",
                "A Techmarine etched a litany of cooling beneath each vent.",
                "The casing bears a handprint fused into the metal by a final volley."
            ];
            break;
        case "Rosarius":
            _lore = [
                "A bolt meant for a Chaplain lies flattened against its silver seal.",
                "Its field hums the opening note of the Litany of Hate.",
                "Each link of its chain came from the armour of a fallen brother."
            ];
            break;
        case "Terminator Armour":
            _lore = [
                "The helm still plays its last wearer's orders when the seals close.",
                "The names of the first squad through the breach line the gorget.",
                "A shattered boarding shield was reforged into its left pauldron."
            ];
            break;
        default:
            return _text;
    }
    return _type + "\n" + _lore[real(_item.artifact_id) mod 3] + "\n\n" + _text;
}

/// @self Id.Instance.obj_controller
function set_chapter_arti_data() {
    menu_artifact = -1;
    unused_artifacts = 0;
    var _artifacts = build_sorted_artifact_ids();
    for (var _i = 0; _i < array_length(_artifacts); _i++) {
        var _arti = obj_ini.artifact_map[$ _artifacts[_i]];
        if (menu_artifact == -1) {
            menu_artifact = _arti.artifact_id;
        }
        if (!_arti.is_equipped()) {
            unused_artifacts++;
        }
    }
}

/// @self Id.Instance.obj_controller
function scr_librarium_gui() {
    add_draw_return_values();
    if (artifact_count() == 0) {
        draw_text(622, 440, "[No Artifacts]");
        artifact_destroy.draw_shutter(765, 740, "DESTROY", 0.3, false);
        artifact_equip.draw_shutter(385, 740, "EQUIP", 0.3, false);
        artifact_gift.draw_shutter(575, 740, "GIFT", 0.3, false);
        pop_draw_return_values();
        exit;
    }
    /// @type {Struct.ArtifactStruct}
    var cur_arti = fetch_artifact(menu_artifact);
    var artif_descr = $"This artifact is an unidentified {cur_arti.get_type_name()}.##It is stored on {cur_arti.get_ship_id() > -1 ? "the ship" : ""} '{cur_arti.get_location_string()}'.";
    var artif_timer = cur_arti.get_identification_timer();

    draw_set_color(#5F730D);

    if (artif_timer > 0) {
        if (!cur_arti.is_identifiable()) {
            artif_descr += $"#To be identified it must be brought to a fleet with a Battle Barge or your Homeworld.";
        } else {
            artif_descr += $"##It will be identified in {artif_timer} turns. #You may spend 150 Requisition to identify it immediately.";

            //TODO solidify following button into a proper styled struct button
            var ident_button = draw_unit_buttons([532, 765], "IDENTIFY NOW", [1, 1], c_black,, fnt_40k_14b,, 1, c_gray);
            if (point_and_click(ident_button)) {
                if (requisition >= 150) {
                    cur_arti.set_identification_timer(0);
                    requisition -= 150;
                    global.audio_manager.play_sfx(SFX_IDENTIFY);
                }
            }
        }
    } else if (artif_timer < 1) {
        artif_descr = librarium_artifact_description(cur_arti);
        var _bearer_text = cur_arti.get_bearer_text();
        if (_bearer_text != "") {
            artif_descr += $"\n\n{_bearer_text}";
        }

        var _can_equip = cur_arti.is_equippable();
        if (_can_equip) {
            if (!cur_arti.is_equipped()) {
                if (artifact_equip.draw_shutter(385, 770, "EQUIP", 0.3, true)) {
                    if (!instance_exists(obj_popup)) {
                        equip_artifact_popup_setup();
                    }
                }
            } else {
                if (artifact_equip.draw_shutter(385, 770, "UNEQUIP", 0.3, true)) {
                    cur_arti.unequip_from_unit();
                }
            }
        }

        if (artifact_gift.draw_shutter(575, 770, "GIFT", 0.3, true)) {
            setup_gift_artifact_popup();
        }

        if (artifact_destroy.draw_shutter(765, 770, "DESTROY", 0.3, true)) {
            // Below here cleans up the artifacts
            cur_arti.destroy_artifact();

            //TODO centralise into function
            for (var e = 0, elen = array_length(obj_controller.recent_keyword); e < elen; e++) {
                if ((obj_controller.recent_type[e] == "artifact_acquired") && (obj_controller.recent_number[e] == cur_arti.artifact_id)) {
                    with (obj_controller) {
                        array_delete(recent_keyword, e, 1);
                        array_delete(recent_type, e, 1);
                        array_delete(recent_turn, e, 1);
                        array_delete(recent_number, e, 1);
                    }
                    break;
                }
            }
            scr_recent("artifact_destroyed", string(cur_arti.get_tags()), 2);
            scr_recent("", "", 0);
            delete_artifact(menu_artifact);
        }
    } else {
        artifact_destroy.draw_shutter(765, 740, "DESTROY", 0.3, false);
        artifact_equip.draw_shutter(385, 740, "EQUIP", 0.3, false);
        artifact_gift.draw_shutter(575, 740, "GIFT", 0.3, false);
    }

    artifact_slate.body_text = artif_descr;
    artifact_slate.draw_with_dimensions();

    pop_draw_return_values();
}

/// @self Id.Instance.obj_controller
function scr_librarium() {
    add_draw_return_values();
    var blurp = "";
    var xx = camera_get_view_x(view_camera[0]);
    var yy = camera_get_view_y(view_camera[0]);
    draw_sprite(spr_rock_bg, 0, xx, yy);

    draw_set_alpha(0.75);
    draw_set_color(c_black);
    draw_rectangle(xx + 342, yy + 66, xx + 903, yy + 818, 0);
    draw_set_alpha(1);
    draw_set_color(c_gray);
    draw_rectangle(xx + 342, yy + 66, xx + 903, yy + 818, 1); // Center librarium box
    draw_line(xx + 342, yy + 426, xx + 903, yy + 426);
    draw_set_alpha(0.75);
    draw_set_color(c_black);
    draw_rectangle(xx + 945, yy + 66, xx + 1580, yy + 818, 0);
    draw_set_alpha(1);
    draw_set_color(c_gray);
    draw_rectangle(xx + 945, yy + 66, xx + 1580, yy + 818, 1); // Right librarium box
    if (!instance_exists(obj_popup)) {
        if (!variable_instance_exists(id,"psychic_watch_view") || !is_struct(psychic_watch_view) || psychic_watch_view.turn != obj_controller.turn) {
            psychic_watch_view = cult_watch_view(1);
        }
        cult_watch_panel(xx+970,yy+92,psychic_watch_view);
    }

    var _head = get_department_head(eCHAPTER_DEPARTMENTS.LIB);
    var _head_found = is_struct(_head);
    if (_head_found) {
        if (struct_exists(obj_ini.custom_advisors, "librarian")) {
            scr_image("advisor/splash", obj_ini.custom_advisors.librarian, xx + 16, yy + 43, 310, 828);
        } else {
            scr_image("advisor/splash", 4, xx + 16, yy + 43, 310, 828);
        }
        draw_set_halign(fa_left);
        draw_set_color(c_gray);
        draw_set_font(fnt_40k_30b);
        draw_text_transformed(xx + 352, yy + 66, "Librarium", 1, 1, 0);
        draw_text_transformed(xx + 352, yy + 100, _head.name_role(), 0.6, 0.6, 0);
        draw_set_font(fnt_40k_14);
    }
    if (menu_adept == 1) {
        scr_image("advisor/splash", 1, xx + 16, yy + 43, 310, 828);
        draw_set_halign(fa_left);
        draw_set_color(c_gray);
        draw_set_font(fnt_large);
        draw_text_transformed(xx + 352, yy + 66, "Librarium", 1, 1, 0);
        draw_text_transformed(xx + 352, yy + 100, $"Adept {obj_controller.adept_name}", 0.6, 0.6, 0);
        draw_set_font(fnt_40k_14);
    }

    // Set pace of recruitment based on training psyker value
    if (training_psyker >= 0 && training_psyker <= 6) {
        var _recruit_pace = global.recruitment_pace_descriptions;
        blurp += _recruit_pace[training_psyker];
    }

    var artif = "";

    if (unused_artifacts == 0) {
        artif = "no unused artifacts.";
    } else if (unused_artifacts == 1) {
        artif = "one unused artifact.";
    } else if (unused_artifacts > 1) {
        artif = string(unused_artifacts) + " unused artifacts.";
    }

    // Greetings message
    if (_head_found) {
        var _cm = cm_obj().get_struct();
        draw_text_ext(xx + 352, yy + 130, string_hash_to_newline($"{_cm.name_role()}, greetings.#I assume you've come for the report?  The Chapter currently possesses {temp[36]} Epistolaries, {temp[37]} Codiceries, and {temp[38]} Lexicanum.  We are working to identify additional warp-sensitive brothers before they cause harm, and the training is {blurp}.##We could likely speed up the identification and application of appropriate training, but we would need more resources...I don't suppose we can spare some?##Our Chapter has {artif}"), -1, 536);
    } else {
        draw_text_ext(xx + 352, yy + 130, string_hash_to_newline($"Your Chapter contains {temp[36]} {obj_ini.player_role_data[eROLE.LIBRARIAN].role}s, {temp[37]} Codiceries, and {temp[38]} Lexicanum.##Training of more {obj_ini.player_role_data[eROLE.LIBRARIAN].role}s is {blurp}.##Your chapter has {artif}"), -1, 536);
    }

    draw_set_color(#5F730D);
    draw_set_halign(fa_center);

    if (artifact_count() > 0) {
        var usey = 0;
        var _sorted_ids = get_sorted_artifact_ids();
        for (var i = 0, ilen = array_length(_sorted_ids); i < ilen; i++) {
            usey++;
            if (real(_sorted_ids[i]) == menu_artifact) {
                break;
            }
        }
        draw_text(xx + 622, yy + 440, $"[Artifact {usey} of {artifact_count()}]");

        if (scr_hit(xx + 342, yy + 426, xx + 903, yy + 818)) {
            var arrow_hovered = false;
            var scroll_engaged = false;
            var arrow = [
                xx + 400,
                yy + 437,
                xx + 445,
                yy + 461,
            ];
            if (scr_hit(arrow[0], arrow[1], arrow[2], arrow[3])) {
                arrow_hovered = true;
                if (mouse_button_clicked()) {
                    scroll_engaged = true;
                }
            }
            if (mouse_wheel_down()) {
                scroll_engaged = true;
            }

            if (scroll_engaged) {
                artifact_namer.allow_input = false;
                artifact_equip = new ShutterButton();
                artifact_gift = new ShutterButton();
                artifact_destroy = new ShutterButton();
                menu_artifact = get_adjacent_artifact_id(menu_artifact, -1);
            }
            if (arrow_hovered) {
                tooltip_draw("Click here or use mouse wheel to scroll the artifact list.");
            }

            arrow_hovered = false;
            scroll_engaged = false;
            arrow = [
                xx + 790,
                yy + 437,
                xx + 832,
                yy + 461,
            ];
            if (scr_hit(arrow[0], arrow[1], arrow[2], arrow[3])) {
                arrow_hovered = true;
                if (mouse_button_clicked()) {
                    scroll_engaged = true;
                }
            }
            if (mouse_wheel_up()) {
                scroll_engaged = true;
            }

            if (scroll_engaged) {
                artifact_namer.allow_input = false;
                artifact_equip = new ShutterButton();
                artifact_gift = new ShutterButton();
                artifact_destroy = new ShutterButton();
                menu_artifact = get_adjacent_artifact_id(menu_artifact, 1);
            }
            if (arrow_hovered) {
                tooltip_draw("Click on this arrow or use mouse wheel to scroll the artifact list.");
            }
        }

        var _cur_arti_for_name = fetch_artifact(menu_artifact);
        var artifact_name = _cur_arti_for_name.get_display_name();
        _cur_arti_for_name.set_custom_name(artifact_namer.draw(artifact_name));
        draw_sprite(spr_arrow, 0, xx + 403, yy + 433);
        draw_sprite(spr_arrow, 1, xx + 795, yy + 433);
    }

    pop_draw_return_values();
}

/// @desc Rebuilds the cached sorted artifact ID list (obj_controller.sorted_artifact_ids).
/// @returns {Array<String>} Sorted artifact IDs as strings
function build_sorted_artifact_ids() {
    var names = struct_get_names(obj_ini.artifact_map);
    array_sort(names, function(a, b) {
        return real(a) - real(b);
    });
    obj_controller.sorted_artifact_ids = names;
    return names;
}

/// @returns {Array<String>} Sorted artifact IDs as strings
function get_sorted_artifact_ids() {
    if (obj_controller.sorted_artifact_ids == undefined) {
        build_sorted_artifact_ids();
    }
    return obj_controller.sorted_artifact_ids;
}

function get_adjacent_artifact_id(current_id, direction) {
    var ids = get_sorted_artifact_ids();
    var pos = array_get_index(ids, string(current_id));

    if (direction == -1 && pos > 0) {
        return real(ids[pos - 1]);
    } else if (direction == 1 && pos < array_length(ids) - 1) {
        return real(ids[pos + 1]);
    }

    if (direction == -1) {
        return real(ids[array_length(ids) - 1]);
    } else {
        return real(ids[0]);
    }
}

function equip_artifact_popup_setup() {
    instance_destroy(obj_popup);
    /// @type {Asset.GMObject.obj_popup}
    var pop = instance_create(0, 0, obj_popup);
    pop.type = ePOPUP_TYPE.ARTIFACT_EQUIP;
    pop.cooldown = 8;
    with (pop) {
        target_company_radio(10000);
        main_slate = new DataSlate({
            style: "decorated",
            XX: 945,
            YY: 66,
            set_width: true,
            width: 635,
            height: 400,
        });
        companies_select.current_selection = -1;
        companies_select.YY = 110;
        cancel_button = new UnitButtonObject({
            x1: 945,
            y1: main_slate.YY + main_slate.height,
            style: "pixel",
            label: "Cancel",
        });
        var _weapon_slot_options = [
            {
                str1: "Weapon One",
                font: fnt_40k_14b,
                val: 0,
            },
            {
                str1: "Weapon Two",
                font: fnt_40k_14b,
                val: 0,
            },
        ];
        weapon_slot_select = new RadioSet(_weapon_slot_options, "Weapon slot", {
            max_width: 580,
            x1: 1200,
            y1: 130,
        });
        weapon_slot_select.current_selection = 0;
    }
}

/// @self Asset.GMObject.obj_popup
function equip_artifact_popup_draw() {
    var arti = fetch_artifact(obj_controller.menu_artifact);
    main_slate.draw_with_dimensions();
    draw_set_color(CM_GREEN_COLOR);
    draw_set_font(fnt_40k_14b);
    draw_set_halign(fa_center);
    draw_text(951 + 312, 48 + 26, $"Equip Artifact ({arti.get_display_name()})");
    draw_set_font(fnt_40k_12);
    draw_set_halign(fa_left);
    if (arti.get_type() == "weapon") {
        weapon_slot_select.draw();
    }

    companies_select.draw();
    if (companies_select.changed) {
        var _company_marines = collect_role_group("all", "", false, {companies: companies_select.current_selection});
        var _selec_data = {
            purpose_code: "artifact_equip",
            number: 1,
            purpose: $"Equip Artifact ({arti.get_type_name()})",
            artifact: obj_controller.menu_artifact,
            slot: weapon_slot_select.current_selection,
        };
        group_selection(_company_marines, _selec_data);
        instance_destroy();
    }

    if (cancel_button.draw()) {
        instance_destroy();
    }
}

// Watch orders live in each Marine's existing saved spirit record.
// 0 Watch, 1 Investigate (priority over ministry), 2 Stand down.
function cult_watch_role(_u) {
    if (_u.has_role(eROLE.LIBRARIAN) || _u.has_role(eROLE.CHIEFLIBRARIAN)
        || _u.has_role(eROLE.CODICIERY) || _u.has_role(eROLE.LEXICANUM)) return 1;
    if (_u.has_role(eROLE.CHAPLAIN) || _u.has_role(eROLE.MASTERCHAPLAIN)) return 2;
    return 0;
}

function cult_watch_orders(_u) {
    var _p = chapel_state(_u);
    if (!struct_exists(_p,"cult_watch") || !is_struct(_p.cult_watch)) {
        _p.cult_watch = {mode:0,system:"",planet:0,missions:0};
    }
    return _p.cult_watch;
}

function cult_watch_star(_u) {
    if (_u.planet_location > 0) {
        if (!instance_exists(obj_star)) return noone;
        return find_star_by_name(_u.location_string == "home" ? obj_ini.home_name : _u.location_string);
    }
    if (_u.ship_location < 0) return noone;
    for (var i = 0; i < instance_number(obj_p_fleet); i++) {
        var _fleet = instance_find(obj_p_fleet,i);
        if (_fleet.action != "" || !instance_exists(_fleet.orbiting) || array_length(_fleet.complex_route)) continue;
        if (array_contains(_fleet.full_ship_array(),_u.ship_location)) return _fleet.orbiting;
    }
    return noone;
}

function cult_watch_site(_site) {
    if (!struct_exists(_site,"disruption")) _site.disruption = 0;
    if (!struct_exists(_site,"delayed")) _site.delayed = false;
}

// A single action per discipline per planet. Work on the closest deadline
// first. A focus set in orbit applies only while still at that system.
function cult_watch_target(_u,_role,_orders,_star,_used) {
    var _land = _u.planet_location;
    if (_role == 2 && _land <= 0) return 0;
    var _focus = _land > 0 ? _land : (_orders.system == _star.name ? _orders.planet : 0);
    var _pick = 0;
    var _best = 0;
    for (var p = 1; p <= _star.planets; p++) {
        if (_focus > 0 && _focus != p) continue;
        if (array_contains(["Dead","Space Hulk","Daemon"],_star.p_type[p])) continue;
        if (struct_exists(_used,_star.name + "/" + string(p) + "/" + string(_role))) continue;
        var _site = strike_feature(_star,p,eP_FEATURES.CHAOS_SHRINE);
        var _score = 0;
        if (is_struct(_site) && _star.p_chaos[p] > 0) {
            _score = (_site.chanting ? 600 : 400) - clamp(_site.ritual_at-obj_controller.turn,0,10);
        } else if (_orders.mode == 1 && !strike_support(_star,p,eFACTION.CHAOS)) {
            _score = _role == 1 ? _star.p_heresy_secret[p] : _star.p_heresy[p];
        }
        if (_score > _best) {
            _pick = p;
            _best = _score;
        }
    }
    return _pick;
}

function cult_watch_act(_u,_role,_orders,_star,_p) {
    var _site = strike_feature(_star,_p,eP_FEATURES.CHAOS_SHRINE);
    var _place = _star.name + " " + scr_roman(_p);
    var _line = "";
    var _alert = false;
    var _lib = _role == 1;
    if (is_struct(_site) && _star.p_chaos[_p] > 0) {
        cult_watch_site(_site);
        if (_site.player_hidden) {
            _site.player_hidden = 0;
            _site.planet_display = "Exposed Shrine";
            _line = _lib ? "Located a hidden shrine by psychic divination." : "Uncovered a shrine among the faithful.";
            _alert = true;
        } else {
            var _power = _lib ? (_u.planet_location > 0 ? 2 : 1) : 2;
            _site.disruption = min(5,_site.disruption + _power);
            if (_site.disruption >= 5) {
                delete_features(_star.p_feature[_p],eP_FEATURES.CHAOS_SHRINE);
                // The planetary AI rolls for new shrines later in this same turn.
                if (!variable_instance_exists(_star,"cult_ward")) _star.cult_ward = {};
                _star.cult_ward[$ string(_p)] = obj_controller.turn;
                _line = "Shrine destroyed. The summoning was prevented.";
                _alert = true;
            } else {
                _line = (_lib ? "Psychic interdiction " : "Rites of purification ") + string(_site.disruption) + "/5.";
                if (_lib && _site.chanting && !_site.delayed) {
                    _site.delayed = true;
                    _site.ritual_at++;
                    _line += " Breach delayed one turn.";
                    _alert = true;
                }
            }
        }
    } else if (_lib) {
        var _hidden = _star.p_heresy_secret[_p];
        _star.p_heresy_secret[_p] = max(0,_hidden-4);
        _line = "Hidden heresy " + string(_hidden) + "% to " + string(_star.p_heresy_secret[_p]) + "%.";
    } else {
        var _visible = _star.p_heresy[_p];
        _star.p_heresy[_p] = max(0,_visible-5);
        _line = "Public heresy " + string(_visible) + "% to " + string(_star.p_heresy[_p]) + "%.";
    }
    _orders.missions++;
    var _report = _place + " | " + _u.name_role() + " | " + _line;
    marine_record_downtime(_u,_place + " / " + _line,false);
    array_insert(obj_ini.cult_reports,0,"T" + string(obj_controller.turn) + "  " + _report);
    if (array_length(obj_ini.cult_reports) > 60) array_resize(obj_ini.cult_reports,60);
    if (_alert) scr_event_log("green",_report,_star.name);
}

function cult_watch_turn() {
    var _used = {};
    var _agents = [];
    for (var c = 0; c <= obj_ini.companies; c++) {
        for (var i = 0; i < company_length(c); i++) {
            var _u = fetch_unit([c,i]);
            if (!is_struct(_u) || _u.base_group != "astartes") continue;
            var _role = cult_watch_role(_u);
            if (!_role || !marine_can_relax(_u) || _u.assignment() != "none") continue;
            var _orders = cult_watch_orders(_u);
            if (_orders.mode == 2 || (_role == 2 && _orders.mode == 0 && chapel_state(_u).duty != 0)) continue;
            var _star = cult_watch_star(_u);
            if (!instance_exists(_star)) continue;
            // Resolve local librarians before orbital support, then chaplains.
            var _priority = _role == 2 ? 2 : (_u.planet_location > 0 ? 0 : 1);
            array_push(_agents,{person:_u,role:_role,orders:_orders,star:_star,priority:_priority});
        }
    }
    array_sort(_agents,function(_a,_b){return _a.priority - _b.priority;});
    for (var i = 0; i < array_length(_agents); i++) {
        var _a = _agents[i];
        var _p = cult_watch_target(_a.person,_a.role,_a.orders,_a.star,_used);
        if (_p <= 0) continue;
        _used[$ _a.star.name + "/" + string(_p) + "/" + string(_a.role)] = true;
        cult_watch_act(_a.person,_a.role,_a.orders,_a.star,_p);
    }
}

function cult_watch_view(_role) {
    var _view = {role:_role,turn:obj_controller.turn,officers:[],index:0,page:0};
    for (var c = 0; c <= obj_ini.companies; c++) {
        for (var i = 0; i < company_length(c); i++) {
            var _u = fetch_unit([c,i]);
            if (!is_struct(_u) || _u.base_group != "astartes" || _u.allegiance != global.chapter_name) continue;
            if (cult_watch_role(_u) == _role) array_push(_view.officers,_u);
        }
    }
    return _view;
}

function cult_watch_panel(_x,_y,_view) {
    var _gold = make_color_rgb(231,196,130);
    var _lib = _view.role == 1;
    var _n = array_length(_view.officers);
    draw_set_font(cjk_font(fnt_40k_14b));
    draw_set_halign(fa_left);
    draw_set_color(_gold);
    field_text(_x,_y,_lib ? "LIBRARIUM    /    Psychic watch" : "RECLUSIAM    /    Cult watch",575,_gold,1.15);
    if (!_n) {
        field_text(_x,_y+58,_lib ? "No trained Librarians in service." : "No ordained Chaplains in service.",580,c_gray);
    } else {
        if (chapel_button(_x,_y+42,"<",36)) _view.index = (_view.index+_n-1) % _n;
        if (chapel_button(_x+549,_y+42,">",36)) _view.index = (_view.index+1) % _n;
        var _u = _view.officers[_view.index];
        var _o = cult_watch_orders(_u);
        var _star = cult_watch_star(_u);
        var _land = _u.planet_location;
        var _station = "In transit or unavailable";
        if (instance_exists(_star)) {
            _station = _star.name + (_land > 0 ? " " + scr_roman(_land) : " / In orbit");
        }
        field_text(_x+48,_y+46,string(_view.index+1)+"/"+string(_n)+"   "+_u.name_role(),490,c_white);
        field_text(_x,_y+85,_station+"     /     Actions completed  "+string(_o.missions),580,c_gray);
        var _modes = ["Watch","Investigate","Stand down"];
        for (var i = 0; i < 3; i++) {
            if (chapel_button(_x+198*i,_y+120,(_o.mode == i ? "> " : "")+_modes[i],188)) _o.mode = i;
        }
        var _state = "Watch for shrines. Other duties continue on quiet turns.";
        if (_o.mode == 1) _state = _lib ? "Also reduce hidden heresy by up to 4 points." : "Also reduce public heresy by up to 5 points. Takes priority over ministry.";
        if (_o.mode == 2) _state = "No investigations. Normal duties continue.";
        if (!_lib && _o.mode == 0 && chapel_state(_u).duty != 0) _state = "Assigned ministry duty takes priority. Select Investigate to override.";
        field_text(_x,_y+164,_state,585,_gold);
        if (_lib && _land <= 0 && instance_exists(_star)) {
            var _p = _o.system == _star.name ? _o.planet : 0;
            if (chapel_button(_x,_y+204,_p == 0 ? "Focus   /   Most urgent" : "Focus   /   "+_star.name+" "+scr_roman(_p),289)) {
                _o.system = _star.name;
                _o.planet = (_p+1) % (_star.planets+1);
            }
            field_text(_x+305,_y+208,"Click to cycle planets",280,c_gray);
        } else {
            field_text(_x,_y+210,_land > 0 ? "Working on the local planet only." : (_lib ? "Enter orbit to begin surveillance." : "Deploy to a planet to investigate."),585,c_white);
        }
    }
    field_text(_x,_y+257,"Expose the shrine first. At 5 disruption the ritual fails.",585,c_white);
    field_text(_x,_y+286,_lib ? "Orbit +1   /   Surface +2   /   Delay chanting once per shrine." : "Surface +2   /   Work with a Librarian to stop an imminent breach.",585,c_gray);
    field_box(_x,_y+330,585,1,_gold);
    field_text(_x,_y+346,"Joint investigation reports",585,_gold);
    var _reports = obj_ini.cult_reports;
    var _pages = max(1,ceil(array_length(_reports)/4));
    _view.page = min(_view.page,_pages-1);
    if (!array_length(_reports)) field_text(_x,_y+390,"No findings yet. Reports arrive at turn end.",580,c_gray);
    for (var i = 0; i < 4; i++) {
        var _index = _view.page*4+i;
        if (_index >= array_length(_reports)) break;
        var _row = _reports[_index];
        var _split = string_last_pos(" | ",_row);
        field_text(_x,_y+385+i*60,string_copy(_row,1,_split-1),580,c_white);
        field_text(_x,_y+411+i*60,string_delete(_row,1,_split+2),580,c_gray);
    }
    if (chapel_button(_x,_y+638,"Previous",130)) _view.page = max(0,_view.page-1);
    if (chapel_button(_x+455,_y+638,"Next",130)) _view.page = min(_pages-1,_view.page+1);
    field_text(_x+255,_y+642,string(_view.page+1)+" / "+string(_pages),155,c_gray);
}
