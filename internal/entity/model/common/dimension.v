module common

pub enum DimensionUnit {
	auto
	px
	percent
}

pub struct Dimension {
pub mut:
	unit  DimensionUnit
	value f64
}
