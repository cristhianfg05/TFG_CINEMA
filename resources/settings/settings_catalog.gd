extends RefCounted

const DEFAULTS := {
	"master": 1.0, "music": 1.0, "effects": 1.0, "ambience": 1.0, "interface": 1.0,
	"window_mode": 0, "resolution": Vector2i(1280, 720), "vsync": true, "fps_limit": 60,
	"brightness": 1.0, "sensitivity": 0.12, "invert_y": false, "fov": 75.0, "camera_bob": 1.0,
}
const RANGES := {
	"master": Vector3(0, 1, 0.001), "music": Vector3(0, 1, 0.001), "effects": Vector3(0, 1, 0.001),
	"ambience": Vector3(0, 1, 0.001), "interface": Vector3(0, 1, 0.001),
	"brightness": Vector3(0.75, 1.30, 0.001), "sensitivity": Vector3(0.03, 0.5, 0.001),
	"fov": Vector3(65, 100, 0.1), "camera_bob": Vector3(0, 1, 0.001),
}
const KEYBOARD_STEPS := {"sensitivity": 0.01, "fov": 1.0, "camera_bob": 0.05}
const SAVE_DEBOUNCE_SECONDS := 0.3
const AUDIO_BUSES := {"master": "Master", "music": "Music", "effects": "SFX", "ambience": "Ambience", "interface": "UI"}
const SECTIONS := {
	"audio": ["master", "music", "effects", "ambience", "interface"],
	"display": ["window_mode", "resolution", "vsync", "fps_limit", "brightness"],
	"camera": ["sensitivity", "invert_y", "fov", "camera_bob"],
}
const WINDOW_MODES := ["Ventana", "Pantalla completa", "Ventana sin bordes"]
const FPS_LIMITS := [30, 60, 120, 0]
const RESOLUTIONS := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const DISPLAY_CONFIRM_SECONDS := 15.0
