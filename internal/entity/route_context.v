module entity

pub struct RouteContext {
pub:
	source       Point
	target       Point
	ops          []DrawOp
	source_id    string
	target_id    string
	frame_bounds Bounds
	grid         f64
pub mut:
	obstacles []Bounds
	columns   int
	rows      int
	start     int
	goal      int
	blocked   []bool
	previous  []int
	queue     []int
	cells     []int
}
