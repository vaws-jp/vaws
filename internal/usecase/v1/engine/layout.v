module engine

import internal.config
import internal.global
import math
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn (rcvr V1_ENGINE) build_plans_from_config(input request.RenderInput) ![]common.Plan {
	cfg := rcvr.config
	settings := cfg.settings()
	logger := cfg.logger()
	if input.theme !in ['light', 'dark'] {
		logger.warn('IUVELBPFC0001', input.theme)
		return error('theme must be light or dark')
	}
	mut normalized := input.document
	if input.base_dir != '' {
		logger.debug('IUVELBPFC0002', 'base directory=${input.base_dir}')
		resolve_table_imports(mut normalized.syntax, input.base_dir)!
		normalized.semantic = analyze_document(normalized.syntax, settings)!
	}
	mut frames := []ast.Node{}
	collect_frames(normalized.syntax, mut frames)
	if frames.len == 0 {
		logger.warn('IUVELBPFC0003', 'document contains no frame')
		return error('document does not contain a <frame>')
	}
	overrides := {
		'debug':       if input.debug_override {
			if input.debug { 'true' } else { 'false' }
		} else {
			''
		}
		'paper-size':  input.paper_size
		'orientation': input.orientation
		'width':       input.width
		'height':      input.height
	}
	for index in 0 .. frames.len {
		mut frame := frames[index]
		mut attrs := frame.attrs.clone()
		for name, value in overrides {
			if value != '' {
				attrs[name] = value
			}
		}
		frame.attrs = attrs
		frames[index] = frame
	}
	logger.debug('IUVELBPFC0004', '${frames.len}')
	catalog := config.asset_catalog_with_config(cfg)
	root_item_size := dimension(normalized.syntax.attr('item-size'), settings.default_item_size,
		'item size', settings) or {
		logger.error('IUVELBPFC0005', err.msg())
		return err
	}
	mut plans := []common.Plan{}
	for frame in frames {
		plans << build_frame_plan(request.LayoutContext{
			node:      frame
			theme:     input.theme
			catalog:   catalog
			settings:  settings
			item_size: root_item_size
		}) or {
			logger.error('IUVELBPFC0006', 'frame=${frame.attr('id')}: ${err.msg()}')
			return err
		}
	}
	logger.debug('IUVELBPFC0007', '${plans.len} frame(s)')
	return plans
}

fn combine_plans_with_logger(plans []common.Plan, logger global.LoggerInterface,
	settings config.Settings) !common.Plan {
	if plans.len == 0 {
		logger.warn('IUVELCPWL0001', 'no plans to combine')
		return error('no frames to combine')
	}
	width, height := combined_plan_size(plans, settings)
	mut combined := common.Plan{
		theme:        plans[0].theme
		width:        width
		height:       height
		frame_width:  width
		frame_height: height
		background:   plans[0].background
	}
	mut offset_y := 0.0
	for index, plan in plans {
		append_shifted_plan_ops(plan, offset_y, index, mut combined)
		offset_y += plan.height + settings.default_frame_spacing
	}
	return combined
}

fn combined_plan_size(plans []common.Plan, settings config.Settings) (f64, f64) {
	mut width := 0.0
	mut height := settings.default_frame_spacing * f64(plans.len - 1)
	for plan in plans {
		width = math.max(width, plan.width)
		height += plan.height
	}
	return width, height
}

fn append_shifted_plan_ops(plan common.Plan, offset_y f64, frame_index int, mut combined common.Plan) {
	prefix := 'frame-${frame_index + 1}-${plan.id}'
	for layer in plan.layers {
		mut combined_layer := layer
		combined_layer.id = '${prefix}-${layer.id}'
		combined.layers << combined_layer
	}
	for op in plan.ops {
		mut shifted := shifted_draw_op(op, 0, offset_y)
		if op.layer_id != '' || op.kind != 'metadata_tag' {
			shifted.layer_id = '${prefix}-${if op.layer_id != '' { op.layer_id } else { 'default' }}'
		}
		combined.ops << shifted
	}
}

fn shifted_draw_op(op common.DrawOp, offset_x f64, offset_y f64) common.DrawOp {
	mut shifted := op
	shifted.x += offset_x
	shifted.y += offset_y
	if shifted.kind == 'line' {
		shifted.x2 += offset_x
		shifted.y2 += offset_y
	}
	mut points := []common.Point{cap: op.points.len}
	for point in op.points {
		points << common.Point{
			x: point.x + offset_x
			y: point.y + offset_y
		}
	}
	shifted.points = points
	return shifted
}

fn collect_frames(node ast.Node, mut frames []ast.Node) {
	if node.tag == 'frame' {
		frames << node
		return
	}
	for child in node.children {
		collect_frames(child, mut frames)
	}
}

fn build_frame_plan(input request.LayoutContext) !common.Plan {
	frame := input.node
	mut plan := init_frame_plan(frame, input.theme, input.settings)!
	padding := dimension(frame.attr('padding'), input.settings.default_frame_padding, 'frame padding',
		input.settings)!
	gap := dimension(frame.attr('gap'), input.settings.default_layout_gap, 'frame gap',
		input.settings)!
	item_size := dimension(frame.attr('item-size'), input.item_size, 'item size', input.settings)!
	content_top := frame_content_top(frame, padding, input.catalog, input.settings, mut plan)!
	body_center_shift := frame_body_center_shift(frame, padding, input.settings)
	base_context := request.LayoutContext{
		node:      frame
		bounds:    common.Bounds{
			x:      padding
			y:      content_top + body_center_shift
			width:  plan.width - padding * 2
			height: plan.height - padding - content_top
		}
		layout:    frame.attr('layout')
		gap:       gap
		theme:     input.theme
		catalog:   input.catalog
		settings:  input.settings
		item_size: item_size
	}
	for layer_node in normalized_frame_layers(frame) {
		display := analyze_display(layer_node)!
		layout := if layer_node.attr('layout') != '' {
			layer_node.attr('layout')
		} else {
			frame.attr('layout')
		}
		mut context := base_context
		context.node = layer_node
		context.layout = layout
		first_op := plan.ops.len
		layout_children(layer_node.children, context, mut plan)!
		for index in first_op .. plan.ops.len {
			plan.ops[index].layer_id = layer_node.attr('id')
		}
		plan.layers << common.DrawLayer{
			Identity: common.Identity{
				id:    layer_node.attr('id')
				title: layer_node.attr('title')
			}
			Display:  display
		}
	}
	layout_connections(frame, input.settings, mut plan)!
	place_frame_on_paper(frame, mut plan)!
	return plan
}

fn normalized_frame_layers(frame ast.Node) []ast.Node {
	mut explicit_layers := []ast.Node{}
	mut direct_children := []ast.Node{}
	for child in frame.children {
		if child.tag == 'layer' {
			explicit_layers << child
		} else if child.tag !in ['metadata', 'data'] {
			direct_children << child
		}
	}
	if explicit_layers.len == 0 {
		return [
			ast.Node{
				tag:      'layer'
				attrs:    {
					'id':     'default'
					'layout': frame.attr('layout')
				}
				children: frame.children
			},
		]
	}
	mut layers := []ast.Node{}
	if direct_children.len > 0 {
		layers << ast.Node{
			tag:      'layer'
			attrs:    {
				'id':     'default'
				'layout': frame.attr('layout')
			}
			children: direct_children
		}
	}
	layers << explicit_layers
	return layers
}

fn init_frame_plan(frame ast.Node, theme string, settings config.Settings) !common.Plan {
	width := dimension(frame.attr('width'), settings.default_frame_width, 'frame width', settings)!
	height := dimension(frame.attr('height'), settings.default_frame_height, 'frame height', settings)!
	if width <= 0 || height <= 0 {
		return error('frame width and height must be positive')
	}
	return common.Plan{
		id:         frame.attr('id')
		theme:      theme
		width:      width
		height:     height
		background: safe_color(frame.attr('background'), if theme == 'dark' {
			'#101828'
		} else {
			'#FFFFFF'
		})
	}
}

fn frame_content_top(
	frame ast.Node,
	padding f64,
	catalog common.AssetCatalog,
	settings config.Settings,
	mut plan common.Plan
) !f64 {
	has_metadata := frame.attr('title') != '' || frame.attr('version') != ''
	if !has_metadata {
		return padding
	}
	mut tag_x := settings.frame_metadata_tag_inset
	for value in [frame.attr('id'), frame.attr('title'), frame.attr('version')] {
		if value == '' {
			continue
		}
		tag_width := math.max(40.0, f64(value.len) * 7 + 16)
		plan.ops << common.DrawOp{
			kind:       'metadata_tag'
			label:      value
			x:          tag_x
			y:          settings.frame_metadata_tag_inset
			width:      tag_width
			height:     settings.frame_metadata_tag_height
			fill:       'none'
			stroke:     '#CBD5E1'
			text_color: '#64748B'
			font_size:  12
			radius:     0
		}
		tag_x += tag_width + 4
	}
	header_overhang := children_top_overhang(frame, catalog, settings)!
	return math.max(padding,
		settings.frame_metadata_tag_inset + settings.frame_metadata_tag_height +
			header_overhang + settings.frame_metadata_clearance)
}

fn frame_body_center_shift(frame ast.Node, padding f64, settings config.Settings) f64 {
	if frame.attr('title') == '' && frame.attr('version') == '' {
		return 0
	}
	// Center the body in the space below the metadata band without shrinking it.
	return math.min(settings.frame_metadata_tag_height / 2, padding)
}
