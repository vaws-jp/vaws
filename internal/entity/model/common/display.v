module common

pub struct Display {
pub mut:
	z_index int
	visible bool = true
	locked  bool
	opacity f64 = 1.0
}
