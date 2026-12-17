module pptx

import encoding.base64
import internal.config
import math
import internal.entity.model.common as diagram_model
import internal.entity.model.pptx as pptx_model
import internal.repository.common as shared

const pptx_svg_data_uri_prefix = 'data:image/svg+xml;base64,'

fn presentation_from_plans(plans []diagram_model.Plan, settings config.Settings) !pptx_model.Presentation {
	slide_width, slide_height, fixed_paper_size := presentation_slide_size(plans)!
	mut slides := []pptx_model.Slide{cap: plans.len}
	for plan in plans {
		slides << slide_from_plan(plan, settings, slide_width, slide_height)
	}
	return pptx_model.Presentation{
		slides:           slides
		slide_width_emu:  slide_width
		slide_height_emu: slide_height
		fixed_paper_size: fixed_paper_size
	}
}

fn presentation_slide_size(plans []diagram_model.Plan) !(u32, u32, bool) {
	paper_plans := plans.filter(it.paper_size != '')
	if paper_plans.len == 0 {
		return pptx_slide_width_emu, pptx_slide_height_emu, false
	}
	first := paper_plans[0]
	for plan in plans {
		if plan.paper_size == '' || plan.width != first.width || plan.height != first.height {
			return error('all frames must use the same paper size and orientation for PPTX output')
		}
	}
	return u32(math.round(first.width * pptx_emu_per_svg_pixel)), u32(math.round(first.height * pptx_emu_per_svg_pixel)), true
}

fn slide_from_plan(plan diagram_model.Plan, settings config.Settings, canvas_width_emu u32, canvas_height_emu u32) pptx_model.Slide {
	mut shapes := []pptx_model.Shape{}
	if plan.layers.len == 0 {
		ops := shared.ordered_draw_operations(plan.ops)
		append_group_frames_for_operations(mut shapes, ops, 1, plan.background)
		append_visual_operations(mut shapes, ops, 1, settings)
		append_connection_labels(mut shapes, ops, 1, settings)
		append_group_headers_for_operations(mut shapes, ops, 1, settings)
	} else {
		ordered_layers := shared.ordered_draw_layers(plan.layers)
		for layer in ordered_layers {
			if !layer.visible {
				continue
			}
			ops := shared.ordered_draw_operations(plan.ops.filter(it.layer_id == layer.id))
			append_group_frames_for_operations(mut shapes, ops, layer.opacity, plan.background)
		}
		unlayered := shared.ordered_draw_operations(plan.ops.filter(it.layer_id == ''))
		append_group_frames_for_operations(mut shapes, unlayered, 1, plan.background)
		for layer in ordered_layers {
			if !layer.visible {
				continue
			}
			ops := shared.ordered_draw_operations(plan.ops.filter(it.layer_id == layer.id))
			append_visual_operations(mut shapes, ops, layer.opacity, settings)
			append_connection_labels(mut shapes, ops, layer.opacity, settings)
		}
		append_visual_operations(mut shapes, unlayered, 1, settings)
		append_connection_labels(mut shapes, unlayered, 1, settings)
		for layer in ordered_layers {
			if !layer.visible {
				continue
			}
			ops := shared.ordered_draw_operations(plan.ops.filter(it.layer_id == layer.id))
			append_group_headers_for_operations(mut shapes, ops, layer.opacity, settings)
		}
		append_group_headers_for_operations(mut shapes, unlayered, 1, settings)
	}
	return pptx_model.Slide{
		frame_id:          plan.id
		width:             plan.width
		height:            plan.height
		canvas_width_emu:  canvas_width_emu
		canvas_height_emu: canvas_height_emu
		background:        plan.background
		shapes:            shapes
	}
}

fn append_visual_operations(mut shapes []pptx_model.Shape, ops []diagram_model.DrawOp, layer_opacity f64,
	settings config.Settings) {
	for original in ops {
		if original.kind != 'line' {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		append_connection_line(mut shapes, op, settings)
	}
	for original in ops {
		if original.kind in ['line', 'group'] || !original.visible {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		match op.kind {
			'metadata_tag' { append_metadata_tag(mut shapes, op) }
			'anchor_debug_box' { append_anchor_debug_box(mut shapes, op) }
			'anchor_debug_point' { append_anchor_debug_point(mut shapes, op) }
			'port' { append_port(mut shapes, op) }
			'item' { append_item(mut shapes, op, settings) }
			else { append_basic_shape(mut shapes, op) }
		}
	}
}

fn append_group_headers_for_operations(mut shapes []pptx_model.Shape, ops []diagram_model.DrawOp,
	layer_opacity f64, settings config.Settings) {
	for original in ops {
		if original.kind != 'group' {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		append_group_header(mut shapes, op, settings)
	}
}

fn append_group_frames_for_operations(mut shapes []pptx_model.Shape, ops []diagram_model.DrawOp,
	layer_opacity f64, background string) {
	for original in ops {
		if original.kind != 'group' {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		append_group_frames(mut shapes, op, background)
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
