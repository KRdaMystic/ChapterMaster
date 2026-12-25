function scr_event_log(event_colour, event_text, target = noone) {
    LOGGER.info($"Adding event to log: {event_text}");
    if (instance_exists(obj_event_log)) {
        var new_event = {
            colour: event_colour, // takes green, yellow, red, purple, default GM colorcodes(with c_ prefix), decimal, hexadecimal(with $ prefix, 6 or 8 digits) and CSS(with # prefix)
            turn: obj_controller.turn,
            date: obj_ini.sector_handler.date(),
            text: event_text,
            event_target: target,
        };
        array_insert(obj_event_log.event, 0, new_event);
    }
}

function battle_report_add(_text, _turn, _date) {
    var _row = {text: _text, turn: _turn, date: _date, colour: "yellow", event_target: noone};
    array_insert(obj_event_log.battle_reports, 0, _row);
    obj_event_log.report_top = 1;
}

function event_log_restore(_save) {
    obj_event_log.top = 1;
    obj_event_log.report_top = 1;
    if (struct_exists(_save, "BattleReports") && is_array(_save.BattleReports)) {
        obj_event_log.event = _save.EventLog;
        obj_event_log.battle_reports = _save.BattleReports;
        return;
    }
    // Old saves interleaved these reports with normal events, newest first.
    obj_event_log.event = [];
    obj_event_log.battle_reports = [];
    for (var i = 0; i < array_length(_save.EventLog); i++) {
        var _row = _save.EventLog[i];
        var _s = _row.text;
        if (string_pos(" | Turn ", _s) && (string_pos(" | Ground | ", _s)
            || string_pos(" | Naval | ", _s) || string_pos(" | Boarding | ", _s))) {
            array_push(obj_event_log.battle_reports, _row);
        } else array_push(obj_event_log.event, _row);
    }
}

/// @self Id.Instance.obj_event_log
function event_log_panel(_rows, _first, _left, _upper, _bottom, _reports) {
    var _count = array_length(_rows);
    _first = clamp(_first, 1, max(1, _count));
    var _right = _left + 1550;
    draw_set_color(c_black);
    draw_set_alpha(0.65);
    draw_rectangle(_left, _upper, _right, _bottom, false);
    draw_set_alpha(1);
    draw_set_color(c_gray);
    draw_rectangle(_left, _upper, _right, _bottom, true);
    draw_set_font(fnt_40k_14b);
    var _title = _reports ? "Battle Reports" : "Events";
    draw_text(_left + 14, _upper + 8, _title + "  (" + string(_count) + ")");
    draw_text(_right - 255, _upper + 8, "Scroll to browse");
    if (_count == 0) {
        draw_text(_left + 14, _upper + 48, _reports ? "No detachment battles reported." : "No entries logged.");
        return 1;
    }
    if (point_and_click([_right - 92, _upper, _right, _upper + 32])) _first = 1;
    draw_set_color(CM_GREEN_COLOR);
    draw_text(_right - 86, _upper + 8, "Newest");
    var _y = _upper + 42;
    for (var i = _first - 1; i < _count; i++) {
        var _row = _rows[i];
        if (_row.text == "") continue;
        var _view = !_reports && _row.event_target != noone;
        var _width = _view ? 1330 : 1490;
        var _text = string(_row.date) + "  (Turn " + string(_row.turn) + ")   " + _row.text;
        draw_set_font(fnt_40k_14);
        var _height = max(26, string_height_ext(_text, -1, _width) + 8);
        if (_y + _height > _bottom && i > _first - 1) break;
        set_alert_draw_colour(_row.colour);
        if (_height > _bottom - _y) {
            var _scale = (_bottom - _y) / _height;
            draw_text_ext_transformed(_left + 14, _y, _text, -1, _width, _scale, _scale, 0);
        } else draw_text_ext(_left + 14, _y, _text, -1, _width);
        if (_view && point_and_click(draw_unit_buttons([_left + 1375, _y], "View", [1, 1], c_green,, fnt_40k_14b, 1, true))) {
            var _star = find_star_by_name(_row.event_target);
            if (_star != noone) {
                main_map_defaults();
                obj_controller.x = _star.x;
                obj_controller.y = _star.y;
            }
        }
        _y += _height;
    }
    draw_set_color(c_gray);
    var _track = _bottom - _upper - 74;
    var _thumb = _upper + 40 + _track * (_first - 1) / max(1, _count - 1);
    draw_rectangle(_right - 14, _thumb, _right - 6, _thumb + 28, false);
    return _first;
}
