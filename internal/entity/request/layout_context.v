module request

import internal.entity.model.ast
import internal.entity.model.common

pub struct LayoutContext {
pub mut:
	node          ast.Node
	bounds        common.Bounds
	layout        string
	gap           f64
	padding       f64
	theme         string
	catalog       common.AssetCatalog
	item_size     f64
	depth         int
	single_column bool
}
