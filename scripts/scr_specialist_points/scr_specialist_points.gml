function unit_apothecary_points_gen(turn_end = false) {
    var _trained_person = IsSpecialist(SPECIALISTS_APOTHECARIES);
    var reasons = {};
    var points = 0;
    if (_trained_person) {
        points = ((technology / 2) + (wisdom / 2) + intelligence) / 8;
        reasons.points = points;
    }
    return [
        points,
        reasons,
    ];
}

function unit_forge_point_generation(turn_end = false) {
    var _trained_person = IsSpecialist(SPECIALISTS_TECHS);
    var crafter = has_trait("crafter");
    var reasons = {};
    var points = 0;
    if (_trained_person) {
        points = technology / 5;
        reasons.trained = points;
    }
    if (job != "none") {
        if (job.type == "forge") {
            if (crafter) {
                points *= 3;
                reasons.at_forge = "x3 (Crafter)";
            } else {
                points *= 2;
                reasons.at_forge = "x2";
            }
            points += 6;
            if (turn_end) {
                add_exp(0.2);
            }
        }
    }
    if (crafter) {
        points += 6;
        reasons.crafter = 6;
    }
    if (has_role(eROLE.FORGEMASTER)) {
        points += 10;
        reasons.master = 10;
    }
    var maintenance = equipment_maintenance_burden();
    points -= maintenance;
    reasons.maintenance = $"-{maintenance}";
    if (has_trait("tinkerer")) {
        reasons.maintenance += "\n    X0.5";
    }
    if (!is_dreadnought()) {
        var _tech_score_mod = 1 / (technology / 30);
        reasons.maintenance += $"\n    tech modifier : X{_tech_score_mod} (lower is better)";
    }
    return [
        points,
        reasons,
    ];
}

/// @param {string} _research_name
function scr_advance_research(_research_name) {
    array_push(obj_controller.technologies_known, _research_name);
}

function research_end() {
    specialist_point_handler.calculate_research_points(true);
    stc_research[$ stc_research.research_focus] += specialist_point_handler.research_points;
    var research_area_limit;
    if (stc_research.research_focus == "vehicles") {
        research_area_limit = stc_vehicles;
    } else if (stc_research.research_focus == "wargear") {
        research_area_limit = stc_wargear;
    } else if (stc_research.research_focus == "ships") {
        research_area_limit = stc_ships;
    }
    if (stc_research[$ stc_research.research_focus] > 5000 * (research_area_limit + 1)) {
        advance_stc_research(stc_research.research_focus, true);
    }
}

function advance_stc_research(_target, _free = false) {
    with (obj_controller) {
        switch (_target) {
            case "wargear":
                if (!_free) {
                    stc_wargear_un--;
                }
                stc_wargear++;
                if (stc_wargear == 2) {
                    stc_bonus[1] = irandom_range(1, 5);
                }
                if (stc_wargear == 4) {
                    stc_bonus[2] = irandom_range(1, 3);
                }
                stc_research.wargear = 0;
                break;
            case "vehicles":
                if (!_free) {
                    stc_vehicles_un--;
                }
                stc_vehicles++;
                if (stc_vehicles == 2) {
                    stc_bonus[3] = irandom_range(1, 5);
                }
                if (stc_vehicles == 4) {
                    stc_bonus[4] = irandom_range(1, 3);
                }
                stc_research.vehicles = 0;
                break;
            case "ships":
                if (!_free) {
                    stc_ships_un--;
                }
                stc_ships++;
                if (stc_ships == 2) {
                    stc_bonus[5] = irandom_range(1, 5);
                }
                if (stc_ships == 4) {
                    stc_bonus[6] = irandom_range(1, 3);
                }
                stc_research.ships = 0;
                break;
            default:
                LOGGER.error($"Unknown target: {_target}");
                break;
        }
    }
}

// Only surviving Chapter Marines enter rehabilitation. A new severe hit
// prolongs an existing case without generating another scar every turn.
function specialist_wound(_u) {
    if (!struct_exists(_u, "recovery_sessions") || _u.base_group != "astartes"
        || _u.allegiance != global.chapter_name || _u.is_dreadnought() || _u.hp() <= 0 || _u.hp_portion() > 0.25) return;
    if (_u.recovery_sessions == 0) _u.battle_scars++;
    _u.recovery_sessions = 3;
}

function specialist_report() {
    return {turn:obj_controller.turn, treated:0, waiting:0, surgery:0, recovered:0,
        watched:0, vehicles:0, restored:0, walkers:0, fp:0, rp:0, maintenance:0, repairs:0,
        notes:[], workshop:obj_ini.specialist_orders.workshop, medical:obj_ini.specialist_orders.medical};
}

function specialist_output(_fp, _rp, _mode) {
    // Convert only whole surplus points. The forge queue consumes the result.
    if (_mode == 2) {
        var _pairs = floor(max(0, _rp) / 8);
        _rp -= 2 * _pairs;
        _fp += _pairs;
    } else if (_mode == 3) {
        var _share = floor(max(0, _fp) / 4);
        _fp -= _share;
        _rp += 2 * _share;
    }
    return {fp:_fp, rp:_rp};
}

function specialist_batch_risk(_stability, _count, _watched) {
    return max(0, 100 - _stability) * _count * (_watched ? 0.5 : 1);
}

function specialist_triage(_patients) {
    // Do not sort the actual company or squad arrays.
    array_sort(_patients, function(_a, _b) {
        if (_a.rank == _b.rank) return _a.slot - _b.slot;
        return sign(_a.rank - _b.rank);
    });
    return _patients;
}

function specialist_patient(_u, _slot, _mode) {
    var _ratio = _u.hp_portion();
    var _priority = _ratio;
    if (_ratio <= 0.25) _priority -= 3;
    else if (_mode == 1 && _u.recovery_sessions > 0) _priority -= 2;
    return {unit:_u, rank:_priority, slot:_slot};
}

function specialist_treat(_u, _pool, _report, _commit) {
    var _wounded = _u.hp() < _u.max_health();
    if (_u.is_dreadnought()) {
        if (_pool.heal >= UNIT_HEAL_SMALL && _pool.forge >= VEHICLE_REPAIR_BIG) {
            _pool.heal -= UNIT_HEAL_SMALL;
            _pool.forge -= VEHICLE_REPAIR_BIG;
            _report.walkers++;
            if (_commit) _u.healing(true);
        } else _report.waiting++;
        return;
    }
    if (_pool.heal < UNIT_HEAL_SMALL) {
        _report.waiting++;
        if (_commit && _wounded) _u.healing(false);
        return;
    }
    _pool.heal -= UNIT_HEAL_SMALL;
    _report.treated++;
    if (_u.recovery_sessions > 0) {
        var _operate = _u.bionic_consent && !_u.in_jail() && _pool.forge >= 3 && _u.bionics < 10 && _pool.implants > 0;
        if (_operate && _commit) _operate = _u.add_bionics();
        if (_operate) {
            _pool.implants--;
            _pool.forge -= 3;
            _report.surgery++;
        }
        if (_commit) {
            _u.recovery_sessions = _operate ? 0 : _u.recovery_sessions - 1;
            if (_u.recovery_sessions == 0) {
                _u.bionic_consent = false;
                _report.recovered++;
                if (array_length(_report.notes) < 5) array_push(_report.notes, _u.name_role() + (_operate ? " received a bionic." : " completed rehabilitation."));
            }
        }
    }
    if (_commit && _wounded) _u.healing(true);
}

function specialist_repair(_vehicle, _pool, _report, _mode, _commit) {
    var _limit = VEHICLE_REPAIR_LIMIT;
    if (_mode == 1) _limit *= 2;
    if (_mode == 2) _limit /= 2;
    var _hp = obj_ini.veh_hp[_vehicle.co][_vehicle.idx];
    if (_hp <= 0 || _hp >= 100) return;
    var _gain = min(_limit, 100 - _hp, floor((_pool.forge + 0.000001) / VEHICLE_REPAIR_SMALL));
    if (_gain <= 0) return;
    _pool.forge = max(0, _pool.forge - _gain * VEHICLE_REPAIR_SMALL);
    _report.vehicles++;
    _report.restored += _gain;
    if (_commit) obj_ini.veh_hp[_vehicle.co][_vehicle.idx] += _gain;
}
