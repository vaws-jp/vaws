module ast

pub struct Document {
pub mut:
	version Version
	theme   Theme
	data    Data
	frames  []Frame
}
