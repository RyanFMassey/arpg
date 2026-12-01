class_name CameraTuning
extends Resource
## Feel values for the fixed-angle follow camera. Edit data/tuning/camera_tuning.tres, not code.

## Downward tilt in degrees (0 = horizontal, 90 = straight down).
@export_range(10.0, 89.0, 0.5) var pitch_degrees: float = 50.0
## Rotation around the vertical axis in degrees. 45 gives the classic isometric diagonal.
@export_range(-180.0, 180.0, 0.5) var yaw_degrees: float = 45.0
## Distance from the focus point back along the view direction (m).
@export_range(1.0, 200.0, 0.5, "or_greater") var distance: float = 20.0
## Use an orthographic projection instead of perspective.
@export var use_orthographic: bool = false
## Vertical field of view in degrees (perspective only).
@export_range(5.0, 120.0, 0.5) var fov_degrees: float = 30.0
## Visible vertical size in metres (orthographic only).
@export_range(1.0, 200.0, 0.5, "or_greater") var orthographic_size: float = 16.0
## Follow smoothing as a time constant in seconds. 0 locks the camera to the player.
@export_range(0.0, 2.0, 0.005, "or_greater") var follow_smoothing: float = 0.0
