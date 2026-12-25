function scr_add_stc_fragment(_leave_if_full = false) {
    var wik, onk;
    onk = -1;
    for (var i = 0; i < 100; i++) {
        wik = choose(1, 2, 3, 4);
        if ((wik == 4) && (onk <= -1)) {
            if ((obj_controller.stc_wargear > obj_controller.stc_vehicles) && (obj_controller.stc_wargear > obj_controller.stc_ships)) {
                wik = 1;
                onk = 0;
            }
            if ((obj_controller.stc_vehicles > obj_controller.stc_wargear) && (obj_controller.stc_vehicles > obj_controller.stc_ships)) {
                wik = 2;
                onk = 0;
            }
            if ((obj_controller.stc_ships > obj_controller.stc_wargear) && (obj_controller.stc_ships > obj_controller.stc_vehicles)) {
                wik = 3;
                onk = 0;
            }
        }

        // Try each category once, wrapping around without overflowing a full one.
        if (wik == 4 && i < 99) continue;
        if (wik == 4) wik = 1;
        var _space = false;
        for (var j = 0; j < 3; j++) {
            if ((wik == 1 && obj_controller.stc_wargear_un + obj_controller.stc_wargear < MAX_STC_PER_SUBCATEGORY)
                || (wik == 2 && obj_controller.stc_vehicles_un + obj_controller.stc_vehicles < MAX_STC_PER_SUBCATEGORY)
                || (wik == 3 && obj_controller.stc_ships_un + obj_controller.stc_ships < MAX_STC_PER_SUBCATEGORY)) {
                _space = true;
                break;
            }
            wik = wik == 3 ? 1 : wik + 1;
        }
        if (!_space && _leave_if_full) return false;

        if (wik == 1) {
            obj_controller.stc_wargear_un += 1;
            break;
        } else if (wik == 2) {
            obj_controller.stc_vehicles_un += 1;
            break;
        } else if (wik == 3) {
            obj_controller.stc_ships_un += 1;
            break;
        }
    }
    obj_controller.stc_un_total += 1; // found_stc+=1;

    scr_recent("stc", "stc", obj_controller.stc_un_total);
    return true;
}
