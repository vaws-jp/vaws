module request

import internal.entity.model.common

pub struct RouteContext {
pub:
	source       common.Point
	target       common.Point
	ops          []common.DrawOp
	source_id    string
	target_id    string
	frame_bounds common.Bounds
	grid         f64
pub mut:
	obstacles []common.Bounds
	columns   int
	rows      int
	start     int
	goal      int
	blocked   []bool
	previous  []int
	queue     []int
	cells     []int
}
