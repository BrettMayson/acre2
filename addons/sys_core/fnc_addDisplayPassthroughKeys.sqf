#include "script_component.hpp"
/*
 * Author: ACRE2Team
 * Adds key handling compatibility to a custom display, which otherwise does not pass through CBA keybinds.
 *
 * Arguments:
 * 0: Display <DISPLAY>
 *
 * Return Value:
 * Successfully added passthrough key handling <BOOL>
 *
 * Example:
 * [display] call acre_sys_core_fnc_addDisplayPassthroughKeys
 *
 * Public: Yes
 */

params ["_display"];

if (isNull _display) exitWith {false};

// Toggle Headset
_display displayAddEventHandler ["KeyDown", {
    params ["", "_key", "_shift", "_ctrl", "_alt"];

    if ([_key, [_shift, _ctrl, _alt]] in ((["ACRE2", "HeadSet"] call CBA_fnc_getKeybind) select 8)) then {
        [] call FUNC(toggleHeadset);
    };

    // Direct push-to-talk (spectators speak through it). Key repeat fires KeyDown again while held.
    if (!GVAR(passthroughDirectPtt) && {[_key, [_shift, _ctrl, _alt]] in ((["ACRE2", "DirectPTTKey"] call CBA_fnc_getKeybind) select 8)}) then {
        GVAR(passthroughDirectPtt) = true;
        ["direct"] call FUNC(pttPressed);
        ["vox:ptt", [true]] call EFUNC(sys_io,ext);
    };

    // Microphone mute
    if ([_key, [_shift, _ctrl, _alt]] in ((["ACRE2", "MicMute"] call CBA_fnc_getKeybind) select 8)) then {
        [!GVAR(micMuted)] call FUNC(setMicMuted);
    };

    false
}];

_display displayAddEventHandler ["KeyUp", {
    params ["", "_key"];

    // Match the key alone: the modifiers may already be released.
    if (GVAR(passthroughDirectPtt) && {_key in (((["ACRE2", "DirectPTTKey"] call CBA_fnc_getKeybind) select 8) apply {_x select 0})}) then {
        GVAR(passthroughDirectPtt) = false;
        ["direct", {["vox:ptt", [false]] call EFUNC(sys_io,ext)}] call FUNC(pttReleased);
    };

    false
}];

// Closing the display while the key is held: release the microphone.
_display displayAddEventHandler ["Unload", {
    if (GVAR(passthroughDirectPtt)) then {
        GVAR(passthroughDirectPtt) = false;
        ["direct", {["vox:ptt", [false]] call EFUNC(sys_io,ext)}] call FUNC(pttReleased);
    };
}];

private _return = true;

// God Mode
if (isClass (configFile >> "CfgPatches" >> "acre_sys_godmode")) then {
    _return = [_display] call EFUNC(sys_godmode,addDisplayPassthroughKeys);
};

_return
