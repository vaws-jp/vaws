module engine

import internal.config
import internal.entity
import internal.global
import math

fn (rcvr V1_ENGINE) build_plans_from_config(request entity.RenderRequest) ![]entity.Plan {
	cfg := rcvr.config
	logger := cfg.logger()
	if request.theme !in ['light', 'dark'] {
		logger.warn('IUVELBPFC0001', request.theme)
		return error('theme must be light or dark')
	}
	mut normalized := request.document
	if request.base_dir != '' {
		logger.debug('IUVELBPFC0002', 'base directory=${request.base_dir}')
		resolve_table_imports(mut normalized.root, request.base_dir)!
	}
	mut frames := []entity.Node{}
	collect_frames(normalized.root, mut frames)
	if frames.len == 0 {
		logger.warn('IUVELBPFC0003', 'document contains no frame')
		return error('document does not contain a <frame>')
	}
	logger.debug('IUVELBPFC0004', '${frames.len}')
	catalog := config.asset_catalog_with_config(cfg)
	root_item_size := dimension(normalized.root.attr('item-size'), config.default_item_size,
		'item size') or {
		logger.error('IUVELBPFC0005', err.msg())
		return err
	}
	mut plans := []entity.Plan{}
	for frame in frames {
		plans << build_frame_plan(entity.LayoutContext{
			node:      frame
			theme:     request.theme
			catalog:   catalog
			item_size: root_item_size
		}) or {
			logger.error('IUVELBPFC0006', 'frame=${frame.attr('id')}: ${err.msg()}')
			return err
		}
	}
	logger.debug('IUVELBPFC0007', '${plans.len} frame(s)')
	return plans
}

fn combine_plans_with_logger(plans []entity.Plan, logger global.LoggerInterface) !entity.Plan {
	if plans.len == 0 {
		logger.warn('IUVELCPWL0001', 'no plans to combine')
		return error('no frames to combine')
	}
	width, height := combined_plan_size(plans)
	mut combined := entity.Plan{
		theme:      plans[0].theme
		width:      width
		height:     height
		background: plans[0].background
	}
	mut offset_y := 0.0
	for plan in plans {
		append_shifted_plan_ops(plan, offset_y, mut combined)
		offset_y += plan.height + config.default_frame_spacing
	}
	return combined
}

fn combined_plan_size(plans []entity.Plan) (f64, f64) {
	mut width := 0.0
	mut height := config.default_frame_spacing * f64(plans.len - 1)
	for plan in plans {
		width = math.max(width, plan.width)
		height += plan.height
	}
	return width, height
}

fn append_shifted_plan_ops(plan entity.Plan, offset_y f64, mut combined entity.Plan) {
	for op in plan.ops {
		mut shifted := op
		shifted.y += offset_y
		if shifted.kind == 'line' {
			shifted.y2 += offset_y
		}
		combined.ops << shifted
	}
}

fn collect_frames(node entity.Node, mut frames []entity.Node) {
	if node.tag == 'frame' {
		frames << node
		return
	}
	for child in node.children {
		collect_frames(child, mut frames)
	}
}

fn build_frame_plan(request entity.LayoutContext) !entity.Plan {
	frame := request.node
	mut plan := init_frame_plan(frame, request.theme)!
	padding := dimension(frame.attr('padding'), config.default_frame_padding, 'frame padding')!
	gap := dimension(frame.attr('gap'), config.default_layout_gap, 'frame gap')!
	item_size := dimension(frame.attr('item-size'), request.item_size, 'item size')!
	content_top := frame_content_top(frame, padding, mut plan)
	context := entity.LayoutContext{
		node:      frame
		bounds:    entity.Bounds{
			x:      padding
			y:      content_top
			width:  plan.width - padding * 2
			height: plan.height - padding - content_top
		}
		layout:    frame.attr('layout')
		gap:       gap
		theme:     request.theme
		catalog:   request.catalog
		item_size: item_size
	}
	layout_children(frame.children, context, mut plan)!
	layout_connections(frame, mut plan)!
	return plan
}

fn init_frame_plan(frame entity.Node, theme string) !entity.Plan {
	width := dimension(frame.attr('width'), config.default_frame_width, 'frame width')!
	height := dimension(frame.attr('height'), config.default_frame_height, 'frame height')!
	if width <= 0 || height <= 0 {
		return error('frame width and height must be positive')
	}
	return entity.Plan{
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

fn frame_content_top(frame entity.Node, padding f64, mut plan entity.Plan) f64 {
	has_metadata := frame.attr('title') != '' || frame.attr('version') != ''
	if !has_metadata {
		return padding
	}
	mut tag_x := 12.0
	for value in [frame.attr('id'), frame.attr('title'), frame.attr('version')] {
		if value == '' {
			continue
		}
		tag_width := math.max(40.0, f64(value.len) * 7 + 16)
		plan.ops << entity.DrawOp{
			kind:       'metadata_tag'
			label:      value
			x:          tag_x
			y:          12
			width:      tag_width
			height:     18
			fill:       '#FFFFFF'
			stroke:     '#CBD5E1'
			text_color: '#64748B'
			font_size:  12
			radius:     3
		}
		tag_x += tag_width + 4
	}
	return math.max(padding, 30)
}
