if (help != 0 || !instance_exists(obj_controller) || obj_controller.menu != eMENU.EVENT_LOG) exit;
var _xx = camera_get_view_x(view_camera[0]);
var _yy = camera_get_view_y(view_camera[0]);
if (scr_hit(_xx + 25, _yy + 504, _xx + 1575, _yy + 822)) {
    report_top = clamp(report_top - 1, 1, max(1, array_length(battle_reports)));
} else if (scr_hit(_xx + 25, _yy + 122, _xx + 1575, _yy + 492)) {
    top = clamp(top - 1, 1, max(1, array_length(event)));
}
