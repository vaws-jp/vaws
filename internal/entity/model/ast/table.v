module ast

pub struct Table {
	ElementBase
pub mut:
	table_style TableStyle
	columns     []Column
	rows        []Row
}
