extends RefCounted

# Local axes follow the existing street. +Z points towards the north bank
# of Nevsky and +X towards the west. This is not a geodetic bearing.
# 42.7 m is the reported wing length. Quarter-circle centre lines and
# the distance from the rails are provisional until a measured plan is available.
const WING_LENGTH: float = 42.7
const SWEEP: float = PI/2
const RADIUS: float = WING_LENGTH/SWEEP
const END_Z: float = -22.5
const HALF_PORTICO: float = 18.0
const PORTICO_Z: float = END_Z-RADIUS
const CENTRE_Z: float = PORTICO_Z-30.02
const BODY_LENGTH: float = 72.5
const BODY_WIDTH: float = 56.7
const HEIGHT: float = 71.5
