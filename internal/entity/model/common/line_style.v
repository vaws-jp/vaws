module common

pub struct LineStyle {
pub mut:
	color       ?string
	width       f64
	kind        StrokeKind
	arrow_start bool
	arrow_end   bool
}
