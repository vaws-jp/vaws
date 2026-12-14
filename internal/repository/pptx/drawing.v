module pptx

import encoding.base64
import internal.config
import math
import internal.entity.model.common as diagram_model
import internal.entity.model.pptx as pptx_model
import internal.repository.common as shared

const pptx_svg_data_uri_prefix = 'data:image/svg+xml;base64,'

fn presentation_from_plans(plans []diagram_model.Plan) pptx_model.Presentation {
	mut slides := []pptx_model.Slide{cap: plans.len}
	for plan in plans {
		slides << slide_from_plan(plan)
	}
	return pptx_model.Presentation{
		slides: slides
	}
}

fn slide_from_plan(plan diagram_model.Plan) pptx_model.Slide {
	mut shapes := []pptx_model.Shape{}
	if plan.layers.len == 0 {
		ops := shared.ordered_draw_operations(plan.ops)
		append_visual_operations(mut shapes, ops, 1)
		append_connection_labels(mut shapes, ops, 1)
	} else {
		for layer in shared.ordered_draw_layers(plan.layers) {
			if !layer.visible {
				continue
			}
			ops := shared.ordered_draw_operations(plan.ops.filter(it.layer_id == layer.id))
			append_visual_operations(mut shapes, ops, layer.opacity)
			append_connection_labels(mut shapes, ops, layer.opacity)
		}
		unlayered := shared.ordered_draw_operations(plan.ops.filter(it.layer_id == ''))
		append_visual_operations(mut shapes, unlayered, 1)
		append_connection_labels(mut shapes, unlayered, 1)
	}
	return pptx_model.Slide{
		frame_id:   plan.id
		width:      plan.width
		height:     plan.height
		background: plan.background
		shapes:     shapes
	}
}

fn append_visual_operations(mut shapes []pptx_model.Shape, ops []diagram_model.DrawOp, layer_opacity f64) {
	for original in ops {
		if original.kind != 'group' {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		append_group_frames(mut shapes, op)
	}
	for original in ops {
		if original.kind != 'line' {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		append_connection_line(mut shapes, op)
	}
	for original in ops {
		if original.kind == 'line' || !original.visible {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		match op.kind {
			'metadata_tag' { append_metadata_tag(mut shapes, op) }
			'anchor_debug_box' { append_anchor_debug_box(mut shapes, op) }
			'anchor_debug_point' { append_anchor_debug_point(mut shapes, op) }
			'group' { append_group_header(mut shapes, op) }
			'port' { append_port(mut shapes, op) }
			'item' { append_item(mut shapes, op) }
			else { append_basic_shape(mut shapes, op) }
		}
	}
}

fn append_group_frames(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	if op.stack_step > 0 {
		append_group_frame(mut shapes, op, op.x + op.stack_step * 2, op.y + op.stack_step * 2,
			'group-frame-back-2')
		append_group_frame(mut shapes, op, op.x + op.stack_step, op.y + op.stack_step,
			'group-frame-back-1')
	}
	append_group_frame(mut shapes, op, op.x, op.y, 'group-frame')
}

fn append_group_frame(mut shapes []pptx_model.Shape, op diagram_model.DrawOp, x f64, y f64, suffix string) {
	shapes << pptx_model.Shape{
		name:         shape_name(op, suffix)
		kind:         if op.radius > 0 { 'round_rect' } else { 'rect' }
		x:            x
		y:            y
		width:        op.width
		height:       op.height
		fill:         op.fill
		stroke:       op.stroke
		stroke_width: 1
		dash:         if op.style == 'dashed' { 'dash' } else { '' }
		opacity:      op.opacity
		radius:       op.radius
	}
}

fn append_group_header(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	if op.label == '' {
		return
	}
	tag_height := config.default_item_size
	icon_svg := svg_from_data_uri(op.icon_data)
	icon_space := if icon_svg != '' {
		config.default_group_icon_label_space
	} else {
		config.default_group_label_space
	}
	tag_width := math.max(1.0, math.min(op.width - 16, math.max(80.0, f64(op.label.len) * 7 +
		icon_space + 12)))
	tag_tip := math.min(op.width - 2, tag_width + 14)
	tag_top := op.y - tag_height / 2
	tag_bottom := op.y + tag_height / 2
	shapes << pptx_model.Shape{
		name:         shape_name(op, 'group-label-tab')
		kind:         'path'
		x:            op.x - 2
		y:            tag_top
		width:        math.max(1.0, tag_tip + 2)
		height:       tag_height
		points:       [
			diagram_model.Point{ x: op.x - 2, y: tag_top },
			diagram_model.Point{ x: op.x + tag_width, y: tag_top },
			diagram_model.Point{ x: op.x + tag_tip, y: op.y },
			diagram_model.Point{ x: op.x + tag_width, y: tag_bottom },
			diagram_model.Point{ x: op.x - 2, y: tag_bottom },
		]
		closed:       true
		fill:         '#FFFFFF'
		stroke:       op.stroke
		stroke_width: 1
		dash:         if op.style == 'dashed' { 'dash' } else { '' }
		opacity:      op.opacity
	}
	if icon_svg != '' {
		shapes << pptx_model.Shape{
			name:      shape_name(op, 'group-icon')
			kind:      'picture'
			x:         op.x - 2
			y:         tag_top
			width:     tag_height
			height:    tag_height
			opacity:   op.opacity
			image_svg: icon_svg
			alt_text:  op.label
		}
	}
	label_x := if icon_svg != '' { op.x + 34 } else { op.x + 10 }
	label_font_size := if op.font_size > 0 { op.font_size } else { config.default_svg_font_size }
	shapes << pptx_model.Shape{
		name:        shape_name(op, 'group-label')
		kind:        'text'
		x:           label_x
		y:           tag_top
		width:       math.max(1.0, tag_width - (label_x - op.x))
		height:      tag_height
		opacity:     op.opacity
		text:        [op.label]
		text_color:  op.stroke
		text_align:  'start'
		text_size:   label_font_size
		inset_left:  0
		inset_right: 0
	}
}

fn append_metadata_tag(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	shapes << pptx_model.Shape{
		name:         shape_name(op, 'metadata')
		kind:         if op.radius > 0 { 'round_rect' } else { 'rect' }
		x:            op.x
		y:            op.y
		width:        op.width
		height:       op.height
		fill:         op.fill
		stroke:       op.stroke
		stroke_width: 1
		opacity:      op.opacity
		text:         if op.label != '' { [op.label] } else { []string{} }
		text_color:   op.text_color
		text_align:   'start'
		text_size:    op.font_size
		inset_left:   8
		inset_right:  8
		radius:       op.radius
	}
}

fn append_anchor_debug_box(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	shapes << pptx_model.Shape{
		name:         shape_name(op, 'anchor-debug-bounds')
		kind:         'rect'
		x:            op.x
		y:            op.y
		width:        op.width
		height:       op.height
		fill:         'none'
		stroke:       op.stroke
		stroke_width: if op.stroke_width > 0 { op.stroke_width } else { 1 }
		dash:         'dash'
		opacity:      op.opacity
	}
	if op.label != '' {
		shapes << pptx_model.Shape{
			name:        shape_name(op, 'anchor-debug-label')
			kind:        'text'
			x:           op.x + 4
			y:           op.y + 3
			width:       math.max(1.0, op.width - 8)
			height:      math.max(1.0, op.font_size * 1.5)
			opacity:     op.opacity
			text:        [op.label]
			text_color:  op.stroke
			text_size:   op.font_size
			text_top:    true
			inset_left:  0
			inset_right: 0
		}
	}
}

fn append_anchor_debug_point(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	shapes << pptx_model.Shape{
		name:         shape_name(op, 'anchor-debug-point')
		kind:         'ellipse'
		x:            op.x - op.radius
		y:            op.y - op.radius
		width:        op.radius * 2
		height:       op.radius * 2
		fill:         op.fill
		stroke:       op.stroke
		stroke_width: if op.stroke_width > 0 { op.stroke_width } else { 1 }
		opacity:      op.opacity
		alt_text:     op.label
	}
}

fn append_port(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	shapes << pptx_model.Shape{
		name:         shape_name(op, 'port')
		kind:         if op.radius > 0 { 'round_rect' } else { 'rect' }
		x:            op.x
		y:            op.y
		width:        op.width
		height:       op.height
		fill:         op.fill
		stroke:       op.stroke
		stroke_width: 1
		opacity:      op.opacity
		text:         if op.label != '' { [op.label] } else { []string{} }
		text_color:   op.text_color
		text_align:   'center'
		text_size:    op.font_size
		radius:       op.radius
	}
}

fn append_item(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	requested_icon_size := if op.icon_size > 0 {
		op.icon_size
	} else {
		config.default_icon_render_size
	}
	icon_size := math.min(requested_icon_size, math.min(op.width, op.height * 0.6))
	icon_x := op.x + (op.width - icon_size) / 2 + op.offset_x
	label_font_size := if op.font_size > 0 { op.font_size } else { config.default_svg_font_size }
	max_chars := int(math.max(1.0, math.floor(config.default_item_label_width /
		(label_font_size * config.default_item_label_char_width))))
	label_lines := shared.wrap_item_label(op.label, max_chars)
	line_height := label_font_size * config.default_item_label_line_height
	label_height := f64(label_lines.len) * line_height
	icon_y := op.y + math.max(0.0, (op.height - icon_size - label_height) / 2) + op.offset_y
	icon_svg := svg_from_data_uri(op.icon_data)
	if icon_svg != '' {
		shapes << pptx_model.Shape{
			name:      shape_name(op, 'service-icon')
			kind:      'picture'
			x:         icon_x
			y:         icon_y
			width:     icon_size
			height:    icon_size
			opacity:   op.opacity
			image_svg: icon_svg
			alt_text:  op.label
		}
	} else {
		shapes << pptx_model.Shape{
			name:         shape_name(op, 'service-icon-placeholder')
			kind:         'ellipse'
			x:            icon_x
			y:            icon_y
			width:        icon_size
			height:       icon_size
			fill:         '#E0E7FF'
			stroke:       '#6366F1'
			stroke_width: 1
			opacity:      op.opacity
		}
	}
	if label_lines.len == 0 {
		return
	}
	shapes << pptx_model.Shape{
		name:        shape_name(op, 'service-label')
		kind:        'text'
		x:           op.x
		y:           icon_y + icon_size
		width:       op.width
		height:      math.max(label_height, label_font_size)
		opacity:     op.opacity
		text:        label_lines
		text_color:  op.text_color
		text_align:  'center'
		text_size:   label_font_size
		text_top:    true
		inset_left:  0
		inset_right: 0
	}
}

fn append_basic_shape(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	shape_kind := if op.kind == 'ellipse' {
		'ellipse'
	} else if op.radius > 0 {
		'round_rect'
	} else {
		'rect'
	}
	shapes << pptx_model.Shape{
		name:         shape_name(op, 'shape')
		kind:         shape_kind
		x:            op.x
		y:            op.y
		width:        op.width
		height:       op.height
		fill:         op.fill
		stroke:       op.stroke
		stroke_width: 1
		opacity:      op.opacity
		text:         if op.label != '' { [op.label] } else { []string{} }
		text_color:   op.text_color
		text_align:   op.text_align
		text_size:    op.font_size
		inset_left:   if op.text_align in ['center'] { 0 } else { 12 }
		inset_right:  if op.text_align in ['center'] { 0 } else { 12 }
		radius:       op.radius
	}
}

fn append_connection_line(mut shapes []pptx_model.Shape, op diagram_model.DrawOp) {
	points := if op.points.len > 0 {
		op.points
	} else {
		[
			diagram_model.Point{ x: op.x, y: op.y },
			diagram_model.Point{ x: op.x2, y: op.y2 },
		]
	}
	if points.len < 2 {
		return
	}
	min_x, max_x, min_y, max_y := points_bounds(points)
	shapes << pptx_model.Shape{
		name:         shape_name(op, 'connection')
		kind:         'path'
		x:            min_x
		y:            min_y
		width:        math.max(0.001, max_x - min_x)
		height:       math.max(0.001, max_y - min_y)
		points:       points
		fill:         'none'
		stroke:       op.stroke
		stroke_width: if op.stroke_width > 0 {
			op.stroke_width
		} else {
			config.default_line_stroke_width
		}
		dash:         match op.style {
			'dashed' { 'dash' }
			'dotted' { 'dot' }
			else { '' }
		}
		arrowhead:    op.arrowhead
		opacity:      op.opacity
	}
}

fn append_connection_labels(mut shapes []pptx_model.Shape, ops []diagram_model.DrawOp, layer_opacity f64) {
	for original in ops {
		if original.kind != 'line' || original.label == '' || !original.visible {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		label_point := if op.points.len > 0 {
			op.points[op.points.len / 2]
		} else {
			diagram_model.Point{
				x: (op.x + op.x2) / 2
				y: (op.y + op.y2) / 2
			}
		}
		font_size := config.default_connection_label_font_size
		shapes << pptx_model.Shape{
			name:        shape_name(op, 'connection-label')
			kind:        'text'
			x:           label_point.x + 4
			y:           label_point.y - font_size - 4
			width:       math.max(48.0, f64(op.label.len) * font_size * 0.7)
			height:      font_size + 4
			opacity:     op.opacity
			text:        [op.label]
			text_color:  op.stroke
			text_align:  'start'
			text_size:   font_size
			text_top:    true
			inset_left:  0
			inset_right: 0
		}
	}
}

fn with_layer_opacity(op diagram_model.DrawOp, layer_opacity f64) diagram_model.DrawOp {
	mut result := op
	result.opacity *= layer_opacity
	return result
}

fn shape_name(op diagram_model.DrawOp, suffix string) string {
	prefix := if op.id != '' { op.id } else { op.kind }
	return '${prefix}-${suffix}'
}

fn svg_from_data_uri(data_uri string) string {
	if !data_uri.starts_with(pptx_svg_data_uri_prefix) {
		return ''
	}
	decoded := base64.decode_strict(data_uri[pptx_svg_data_uri_prefix.len..]) or {
		return ''
	}
	return decoded.bytestr()
}

fn points_bounds(points []diagram_model.Point) (f64, f64, f64, f64) {
	if points.len == 0 {
		return 0, 1, 0, 1
	}
	mut min_x := points[0].x
	mut max_x := points[0].x
	mut min_y := points[0].y
	mut max_y := points[0].y
	for point in points {
		min_x = math.min(min_x, point.x)
		max_x = math.max(max_x, point.x)
		min_y = math.min(min_y, point.y)
		max_y = math.max(max_y, point.y)
	}
	return min_x, max_x, min_y, max_y
}
