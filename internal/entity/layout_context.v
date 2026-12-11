module entity

pub struct LayoutContext {
pub mut:
	node          Node
	bounds        Bounds
	layout        string
	gap           f64
	padding       f64
	theme         string
	catalog       AssetCatalog
	item_size     f64
	depth         int
	single_column bool
}
