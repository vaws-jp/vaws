module engine

import math
import strconv
import internal.config
import internal.entity.model.ast
import internal.entity.model.common

fn analyze_document(root ast.Node, settings config.Settings) !ast.Document {
	version := if root.attr('version') in ['2', '2.0'] {
		ast.Version.v2
	} else {
		ast.Version.v1
	}
	theme := match root.attr('theme') {
		'dark' { ast.Theme.dark }
		'' { ast.Theme.light }
		else { return error('theme must be light or dark') }
	}
	mut document := ast.Document{
		version: version
		theme:   theme
		data:    analyze_data(root)
	}
	mut raw_frames := []ast.Node{}
	collect_typed_frame_nodes(root, mut raw_frames)
	for raw_frame in raw_frames {
		frame := analyze_frame(raw_frame, settings)!
		validate_typed_frame(frame)!
		document.frames << frame
	}
	return document
}

fn analyze_data(root ast.Node) ast.Data {
	mut data := ast.Data{
		values: map[string]string{}
	}
	for node in root.children {
		if node.tag != 'data' {
			continue
		}
		for entry in node.children {
			key := if entry.attr('key') != '' { entry.attr('key') } else { entry.attr('id') }
			if key != '' {
				data.values[key] = if entry.attr('value') != '' {
					entry.attr('value')
				} else {
					entry.text
				}
			}
		}
	}
	return data
}

fn collect_typed_frame_nodes(node ast.Node, mut frames []ast.Node) {
	if node.tag == 'frame' {
		frames << node
		return
	}
	for child in node.children {
		collect_typed_frame_nodes(child, mut frames)
	}
}

fn analyze_frame(node ast.Node, settings config.Settings) !ast.Frame {
	mut frame := ast.Frame{
		ElementBase: analyze_element_base(node)!
		Layout:      analyze_layout(node)!
	}
	mut explicit_layers := []ast.Node{}
	mut direct_children := []ast.Node{}
	for child in node.children {
		if child.tag == 'layer' {
			explicit_layers << child
		} else if child.tag !in ['metadata', 'data'] {
			direct_children << child
		}
	}
	if explicit_layers.len == 0 {
		frame.layers << analyze_layer(ast.Node{
			tag:      'layer'
			attrs:    {
				'id': 'default'
			}
			children: direct_children
		}, node, true, settings)!
		return frame
	}
	if direct_children.len > 0 {
		frame.layers << analyze_layer(ast.Node{
			tag:      'layer'
			attrs:    {
				'id': 'default'
			}
			children: direct_children
		}, node, true, settings)!
	}
	for raw_layer in explicit_layers {
		frame.layers << analyze_layer(raw_layer, node, false, settings)!
	}
	return frame
}

fn analyze_layer(node ast.Node, frame_node ast.Node, is_default bool,
	settings config.Settings) !ast.Layer {
	id := if is_default { 'default' } else { node.attr('id') }
	if id == '' {
		return error('explicit <layer> requires a non-empty id')
	}
	layer_layout := if node.attr('layout') == '' {
		analyze_layout_value(node, frame_node.attr('layout'))!
	} else {
		analyze_layout(node)!
	}
	mut layer := ast.Layer{
		Identity: common.Identity{
			id:    id
			title: node.attr('title')
		}
		Display:  analyze_display(node)!
		Layout:   layer_layout
	}
	for child in node.children {
		collect_typed_anchor_objects(child, mut layer.anchors, settings)!
	}
	for child in node.children {
		if child.tag !in ['data', 'metadata'] {
			collect_typed_connections(child, mut layer.connections, settings)!
		}
		if child.tag in ['connection', 'connections', 'line'] {
			continue
		}
		if child.tag in ['data', 'metadata'] {
			continue
		}
		if child.tag == 'layer' {
			return error('nested <layer> elements are not supported')
		}
		if is_nonvisual_typed_node(child) {
			continue
		}
		layer.children << analyze_element(child)!
	}
	return layer
}

fn analyze_element(node ast.Node) !ast.Element {
	if node.tag == 'layer' {
		return error('nested <layer> elements are not supported')
	}
	base := analyze_element_base(node)!
	match node.tag {
		'item' {
			return ast.Element(ast.Item{
				ElementBase: base
				catalog_id:  if node.attr('catalog') != '' {
					node.attr('catalog')
				} else {
					node.attr('name')
				}
			})
		}
		'text' {
			return ast.Element(ast.Text{
				ElementBase: base
				content:     if node.text != '' { node.text } else { node.attr('label') }
			})
		}
		'image' {
			return ast.Element(ast.Image{
				ElementBase: base
				source:      if node.attr('src') != '' {
					node.attr('src')
				} else {
					node.attr('source')
				}
				fit:         analyze_image_fit(node.attr('fit'))!
			})
		}
		'table' {
			return ast.Element(analyze_table(node, base)!)
		}
		'port' {
			return ast.Element(analyze_port(node, base)!)
		}
		'rectangle', 'ellipse', 'circle', 'database' {
			mut shape := ast.Shape{
				ElementBase: base
				kind:        if node.tag in ['ellipse', 'circle'] {
					ast.ShapeKind.ellipse
				} else {
					ast.ShapeKind.rectangle
				}
			}
			for child in node.children {
				if child.tag == 'port' {
					shape.ports << analyze_port(child, analyze_element_base(child)!)!
				}
			}
			return ast.Element(shape)
		}
		else {
			if node.stacked || node.children.len > 0 || node.tag in ['container', 'row', 'col',
				'group', 'generic-group'] {
				return ast.Element(analyze_container(node, base)!)
			}
			return ast.Element(ast.Shape{
				ElementBase: base
				kind:        ast.ShapeKind.rectangle
			})
		}
	}
}

fn analyze_port(node ast.Node, base ast.ElementBase) !ast.Port {
	return ast.Port{
		ElementBase: base
		anchor:      analyze_anchor(node.attr('side'))!
	}
}

fn analyze_container(node ast.Node, base ast.ElementBase) !ast.Container {
	layout_value := match node.tag {
		'row' { 'horizontal' }
		'col' { 'vertical' }
		else { node.attr('layout') }
	}
	mut container := ast.Container{
		stacked:     node.stacked
		ElementBase: base
		Layout:      analyze_layout_value(node, layout_value)!
	}
	container.kind = if node.tag in ['container', 'row', 'col', 'group', 'generic-group'] {
		ast.ContainerKind.generic
	} else {
		ast.ContainerKind.aws_group
	}
	if container.kind == .aws_group {
		container.catalog_id = node.tag
	}
	for child in node.children {
		if is_nonvisual_typed_node(child) || child.tag == 'port' {
			continue
		}
		container.children << analyze_element(child)!
	}
	return container
}

fn analyze_table(node ast.Node, base ast.ElementBase) !ast.Table {
	mut table := if node.text.contains('|') {
		parse_markdown_table(node.text)!
	} else {
		ast.Table{}
	}
	table.ElementBase = base
	for raw_row in node.children {
		if raw_row.tag !in ['row', 'header', 'footer'] {
			continue
		}
		mut row := ast.Row{
			kind:   match raw_row.tag {
				'header' { ast.RowKind.header }
				'footer' { ast.RowKind.footer }
				else {
					if table.rows.len == 0 { ast.RowKind.header } else { ast.RowKind.body }
				}
			}
			height: analyze_dimension(raw_row.attr('height'))!
		}
		for raw_cell in raw_row.children {
			if raw_cell.tag != 'cell' {
				continue
			}
			cell_text := if raw_cell.text != '' { raw_cell.text } else { raw_cell.attr('value') }
			rowspan := dimension_int(raw_cell.attr('rowspan'), 1, 'rowspan')!
			colspan := dimension_int(raw_cell.attr('colspan'), 1, 'colspan')!
			if rowspan < 1 || colspan < 1 {
				return error('rowspan and colspan must be greater than zero')
			}
			mut cell := ast.Cell{
				Identity: common.Identity{
					id:    raw_cell.attr('id')
					title: raw_cell.attr('title')
				}
				Style:    analyze_element_base(raw_cell)!.Style
				Layout:   analyze_layout(raw_cell)!
				rowspan:  rowspan
				colspan:  colspan
			}
			append_typed_cell_content(raw_cell, cell_text, mut cell)!
			row.cells << cell
		}
		table.rows << row
	}
	if table.rows.len > 0 {
		expected_columns := table.rows[0].cells.len
		for row in table.rows {
			if row.cells.len == 0 || row.cells.len != expected_columns {
				return error('table rows must have a consistent non-zero number of cells')
			}
		}
		if table.rows.filter(it.kind == .header).len > 1 {
			return error('table may contain only one header row')
		}
	}
	if table.columns.len == 0 {
		mut column_count := 0
		for row in table.rows {
			if row.cells.len > column_count {
				column_count = row.cells.len
			}
		}
		header_cells := if table.rows.len > 0 { table.rows[0].cells } else { []ast.Cell{} }
		for column in 0 .. column_count {
			table.columns << ast.Column{
				width: common.Dimension{
					unit: common.DimensionUnit.auto
				}
				align: if column < header_cells.len {
					header_cells[column].align
				} else {
					common.Alignment.start
				}
			}
		}
	}
	return table
}

fn append_typed_cell_content(raw_cell ast.Node, fallback_text string, mut cell ast.Cell) ! {
	if raw_cell.segments.len == 0 {
		if fallback_text != '' {
			cell.children << ast.Element(ast.Text{
				ElementBase: cell_text_base(raw_cell)!
				content:     fallback_text
			})
		}
		return
	}
	for segment in raw_cell.segments {
		match segment.kind {
			.text, .cdata {
				content := segment.content.trim_space()
				if content != '' {
					cell.children << ast.Element(ast.Text{
						ElementBase: cell_text_base(raw_cell)!
						content:     content
					})
				}
			}
			.element {
				child := raw_cell.children[segment.child_index]
				if is_nonvisual_typed_node(child) {
					continue
				}
				cell.children << analyze_element(child)!
			}
		}
	}
}

fn cell_text_base(node ast.Node) !ast.ElementBase {
	mut base := analyze_element_base(node)!
	base.id = ''
	base.title = ''
	return base
}

fn collect_typed_anchor_objects(node ast.Node, mut anchors []ast.AnchorObject,
	settings config.Settings) ! {
	if node.tag == 'anchor' {
		anchors << analyze_anchor_object(node, settings)!
		return
	}
	for child in node.children {
		collect_typed_anchor_objects(child, mut anchors, settings)!
	}
}

fn analyze_anchor_object(node ast.Node, settings config.Settings) !ast.AnchorObject {
	if node.attr('id') == '' {
		return error('<anchor> requires a non-empty id')
	}
	if node.children.len > 0 {
		return error('<anchor> cannot contain child elements')
	}
	if node.attr('x') == '' || node.attr('y') == '' {
		return error('<anchor> requires x and y coordinates')
	}
	x := signed_dimension(node.attr('x'), 'anchor x', settings)!
	y := signed_dimension(node.attr('y'), 'anchor y', settings)!
	width := dimension(node.attr('width'), 0, 'anchor width', settings)!
	height := dimension(node.attr('height'), 0, 'anchor height', settings)!
	if width <= 0 || height <= 0 {
		return error('<anchor> width and height must be greater than zero')
	}
	points_per_side := dimension_int(node.attr('points-per-side'), 5,
		'anchor points-per-side')!
	if points_per_side <= 0 {
		return error('<anchor> points-per-side must be a positive integer')
	}
	return ast.AnchorObject{
		Identity:        common.Identity{
			id: node.attr('id')
		}
		bounds:          common.Bounds{
			x:      x
			y:      y
			width:  width
			height: height
		}
		points_per_side: points_per_side
	}
}

fn is_nonvisual_typed_node(node ast.Node) bool {
	return node.tag in ['data', 'metadata', 'connections', 'connection', 'line', 'anchor', 'spacer',
		'blank']
}

fn collect_typed_connections(node ast.Node, mut connections []ast.Connection,
	settings config.Settings) ! {
	if node.tag in ['connection', 'line'] {
		src := if node.attr('src') != '' { node.attr('src') } else { '' }
		dst := if node.attr('dst') != '' { node.attr('dst') } else { '' }
		if node.tag == 'connection' && (src == '' || dst == '') {
			return error('<connection> requires src and dst attributes')
		}
		connections << ast.Connection{
			Identity: common.Identity{
				id:    node.attr('id')
				title: node.attr('label')
			}
			Display:  analyze_display(node)!
			source:   ast.Endpoint{
				element_id:   endpoint_id(src)
				anchor:       analyze_connection_anchor(node.attr('src-side'),
					node.attr('src-anchor'))!
				anchor_ratio: analyze_anchor_ratio(node.attr('src-anchor'),
					settings.default_connection_anchor_points_per_side)!
			}
			target:   ast.Endpoint{
				element_id:   endpoint_id(dst)
				anchor:       analyze_connection_anchor(node.attr('dst-side'),
					node.attr('dst-anchor'))!
				anchor_ratio: analyze_anchor_ratio(node.attr('dst-anchor'),
					settings.default_connection_anchor_points_per_side)!
			}
			parallel: if node.tag == 'connection' {
				analyze_parallel_count(node.attr('parallel'))!
			} else {
				1
			}
			style:    common.LineStyle{
				color:     optional_string(node.attr('color'))
				width:     dimension_value(node.attr('stroke-width'), 1.0, 'stroke width')!
				kind:      analyze_stroke_kind(node.attr('stroke-style'))!
				arrow_end: node.attr('kind') != 'route'
			}
			routing:  ast.Routing{
				kind: if node.attr('x1') != '' || node.attr('x') != '' {
					ast.RoutingKind.straight
				} else {
					ast.RoutingKind.orthogonal
				}
			}
		}
		return
	}
	for child in node.children {
		collect_typed_connections(child, mut connections, settings)!
	}
}

fn analyze_element_base(node ast.Node) !ast.ElementBase {
	x_text := if node.attr('x') != '' { node.attr('x') } else { node.attr('left') }
	y_text := if node.attr('y') != '' { node.attr('y') } else { node.attr('top') }
	mut position := ?common.Point(none)
	if x_text != '' || y_text != '' {
		position = ?common.Point(common.Point{
			x: dimension_value(x_text, 0, 'x coordinate')!
			y: dimension_value(y_text, 0, 'y coordinate')!
		})
	}
	return ast.ElementBase{
		Identity: common.Identity{
			id:    node.attr('id')
			title: if node.attr('title') != '' { node.attr('title') } else { node.attr('label') }
		}
		Geometry: common.Geometry{
			position: position
			offset:   common.Point{
				x: dimension_value(node.attr('dx'), 0, 'x offset')!
				y: dimension_value(node.attr('dy'), 0, 'y offset')!
			}
			size:     common.Size{
				width:  analyze_dimension(node.attr('width'))!
				height: analyze_dimension(node.attr('height'))!
			}
		}
		Style:    common.Style{
			paint:      common.Paint{
				fill: optional_string(node.attr('fill'))
			}
			border:     common.Border{
				color:  optional_string(node.attr('stroke'))
				width:  dimension_value(node.attr('stroke-width'), 1, 'stroke width')!
				radius: dimension_value(node.attr('radius'), 0, 'corner radius')!
				kind:   analyze_stroke_kind(node.attr('stroke-style'))!
			}
			typography: common.Typography{
				font_family: node.attr('font-family')
				font_size:   dimension_value(node.attr('font-size'), 14, 'font size')!
				color:       optional_string(node.attr('color'))
				weight:      if node.attr('font-weight') == 'bold' {
					common.FontWeight.bold
				} else {
					common.FontWeight.normal
				}
			}
		}
		Display:  analyze_display(node)!
	}
}

fn analyze_display(node ast.Node) !common.Display {
	visible := parse_bool(node.attr('visible'), true, 'visible')!
	locked := parse_bool(node.attr('locked'), false, 'locked')!
	opacity := dimension_value(node.attr('opacity'), 1, 'opacity')!
	if opacity < 0 || opacity > 1 {
		return error('opacity must be between 0 and 1')
	}
	z_index := dimension_int(node.attr('z-index'), 0, 'z-index')!
	return common.Display{
		z_index: z_index
		visible: visible
		locked:  locked
		opacity: opacity
	}
}

fn analyze_layout(node ast.Node) !ast.Layout {
	return analyze_layout_value(node, node.attr('layout'))
}

fn analyze_layout_value(node ast.Node, layout_value string) !ast.Layout {
	layout := match layout_value {
		'', 'vertical', 'col' { ast.LayoutKind.vertical }
		'horizontal', 'row' { ast.LayoutKind.horizontal }
		'grid' { ast.LayoutKind.grid }
		'absolute' { ast.LayoutKind.absolute }
		'staggered' { ast.LayoutKind.staggered }
		'item-grid' { ast.LayoutKind.item_grid }
		'item-grid-single' { ast.LayoutKind.item_grid_single }
		else { return error('unsupported layout `${layout_value}`') }
	}
	alignment := match node.attr('align') {
		'', 'start', 'left', 'top' { common.Alignment.start }
		'center', 'middle', 'middle-center' { common.Alignment.center }
		'end', 'right', 'bottom' { common.Alignment.end }
		'stretch' { common.Alignment.stretch }
		else { common.Alignment.start }
	}
	return ast.Layout{
		kind:    layout
		align:   alignment
		gap:     dimension_value(node.attr('gap'), 0, 'gap')!
		padding: common.Insets{
			top:    dimension_value(node.attr('padding-top'), dimension_value(node.attr('padding'),
				0, 'padding')!, 'top padding')!
			right:  dimension_value(node.attr('padding-right'), dimension_value(node.attr('padding'),
				0, 'padding')!, 'padding')!
			bottom: dimension_value(node.attr('padding-bottom'), dimension_value(node.attr('padding'),
				0, 'padding')!, 'padding')!
			left:   dimension_value(node.attr('padding-left'), dimension_value(node.attr('padding'),
				0, 'padding')!, 'padding')!
		}
		columns: dimension_int(node.attr('columns'), 0, 'columns')!
	}
}

fn analyze_dimension(value string) !common.Dimension {
	if value == '' || value == 'auto' {
		return common.Dimension{
			unit: common.DimensionUnit.auto
		}
	}
	if value.ends_with('%') {
		number := dimension_value(value[..value.len - 1], 0, 'dimension')!
		if number < 0 {
			return error('dimension must not be negative')
		}
		return common.Dimension{
			unit:  common.DimensionUnit.percent
			value: number
		}
	}
	unit_value := if value.ends_with('px') { value[..value.len - 2] } else { value }
	number := dimension_value(unit_value, 0, 'dimension')!
	if number < 0 {
		return error('dimension must not be negative')
	}
	return common.Dimension{
		unit:  common.DimensionUnit.px
		value: number
	}
}

fn analyze_image_fit(value string) !ast.ImageFit {
	return match value {
		'', 'contain' { ast.ImageFit.contain }
		'cover' { ast.ImageFit.cover }
		'stretch' { ast.ImageFit.stretch }
		else { error('unsupported image fit `${value}`') }
	}
}

fn analyze_anchor(value string) !ast.Anchor {
	side := if value.contains('-') { value.all_before('-') } else { value }
	return match side {
		'', 'auto' { ast.Anchor.auto }
		'top' { ast.Anchor.top }
		'bottom' { ast.Anchor.bottom }
		'left' { ast.Anchor.left }
		'right' { ast.Anchor.right }
		'center' { ast.Anchor.center }
		else { error('unsupported anchor `${value}`') }
	}
}

fn analyze_connection_anchor(side string, anchor string) !ast.Anchor {
	if anchor.contains('-') {
		return analyze_anchor(anchor)
	}
	if side != '' {
		return analyze_anchor(side)
	}
	if anchor in ['top', 'right', 'bottom', 'left'] {
		return analyze_anchor(anchor)
	}
	return .auto
}

fn analyze_parallel_count(value string) !int {
	count := dimension_int(value, 1, 'parallel')!
	if count < 1 {
		return error('parallel must be a positive integer')
	}
	return count
}

fn analyze_anchor_ratio(value string, default_connection_anchor_points_per_side int) !f64 {
	if value == '' {
		return 0.5
	}
	mut position := value
	if value.contains('-') {
		parts := value.split('-')
		if parts.len != 2 || parts[0] !in ['left', 'right', 'top', 'bottom'] {
			return error('connection anchor must use side-position')
		}
		position = parts[1]
	}
	numeric_position := strconv.atof64(position, strconv.AtoF64Param{}) or { -1.0 }
	if numeric_position >= 1 && numeric_position == math.floor(numeric_position) {
		if numeric_position > f64(default_connection_anchor_points_per_side) {
			return 0.5
		}
		return anchor_position('${int(numeric_position)}',
			default_connection_anchor_points_per_side)
	}
	ratio := anchor_position(position, default_connection_anchor_points_per_side)!
	if ratio < 0 || ratio > 1 {
		return error('connection anchor must be between 0 and 1')
	}
	return ratio
}

fn analyze_stroke_kind(value string) !common.StrokeKind {
	return match value {
		'', 'solid' { common.StrokeKind.solid }
		'dashed' { common.StrokeKind.dashed }
		'dotted' { common.StrokeKind.dotted }
		'none' { common.StrokeKind.none }
		else { error('unsupported stroke style `${value}`') }
	}
}

fn optional_string(value string) ?string {
	return if value == '' { none } else { value }
}

fn parse_bool(value string, default_value bool, name string) !bool {
	if value == '' {
		return default_value
	}
	return match value {
		'true', '1' { true }
		'false', '0' { false }
		else { error('${name} must be true or false') }
	}
}

fn dimension_int(value string, default_value int, name string) !int {
	if value == '' {
		return default_value
	}
	return strconv.atoi(value) or { return error('${name} must be an integer') }
}

fn dimension_value(value string, default_value f64, name string) !f64 {
	if value == '' {
		return default_value
	}
	parsed := strconv.atof64(value, strconv.AtoF64Param{}) or {
		return error('${name} must be numeric')
	}
	if !math.is_finite(parsed) {
		return error('${name} must be finite')
	}
	return parsed
}

fn validate_typed_frame(frame ast.Frame) ! {
	mut layer_ids := map[string]bool{}
	mut element_ids := map[string]string{}
	for layer in frame.layers {
		if layer.id in layer_ids {
			return error('duplicate layer id `${layer.id}` in frame `${frame.id}`')
		}
		layer_ids[layer.id] = true
		validate_element_ids(layer.children, layer.id, mut element_ids)!
		for anchor in layer.anchors {
			validate_typed_id(anchor.id, layer.id, mut element_ids)!
		}
	}
}

fn validate_element_ids(elements []ast.Element, layer_id string, mut ids map[string]string) ! {
	for element in elements {
		match element {
			ast.Container {
				validate_typed_id(element.id, layer_id, mut ids)!
				validate_element_ids(element.children, layer_id, mut ids)!
			}
			ast.Image { validate_typed_id(element.id, layer_id, mut ids)! }
			ast.Item { validate_typed_id(element.id, layer_id, mut ids)! }
			ast.Port { validate_typed_id(element.id, layer_id, mut ids)! }
			ast.Shape {
				validate_typed_id(element.id, layer_id, mut ids)!
				for port in element.ports {
					validate_typed_id(port.id, layer_id, mut ids)!
				}
			}
			ast.Table {
				validate_typed_id(element.id, layer_id, mut ids)!
				for row in element.rows {
					for cell in row.cells {
						validate_typed_id(cell.id, layer_id, mut ids)!
						validate_element_ids(cell.children, layer_id, mut ids)!
					}
				}
			}
			ast.Text { validate_typed_id(element.id, layer_id, mut ids)! }
		}
	}
}

fn validate_typed_id(id string, layer_id string, mut ids map[string]string) ! {
	if id == '' {
		return
	}
	if id in ids {
		return error('duplicate element id `${id}` in frame (layers `${ids[id]}` and `${layer_id}`)')
	}
	ids[id] = layer_id
}
