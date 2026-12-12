module ast

pub struct Endpoint {
pub mut:
	element_id   string
	port_id      ?string
	anchor       Anchor
	anchor_ratio f64 = 0.5
}
