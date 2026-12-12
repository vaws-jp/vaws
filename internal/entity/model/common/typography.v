module common

pub struct Typography {
pub mut:
	font_family string
	font_size   f64
	color       ?string
	weight      FontWeight
	align       Alignment
}
