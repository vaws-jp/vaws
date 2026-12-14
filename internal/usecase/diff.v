module usecase

import internal.config
import internal.repository.svg as svg_repository
import internal.usecase.v1.engine
import internal.entity.request
import internal.entity.response
import internal.entity.model.common

pub interface DiffUsecase {
	diff_svg_from(input request.DiffInput) !response.DiffImages
}

struct DIFF_USECASE {
	config config.Configuration
	engine engine.Engine
	svg    svg_repository.SVGRenderer
}

pub fn init_diff_usecase(cfg config.Configuration, diagram_engine engine.Engine,
	svg svg_repository.SVGRenderer) DiffUsecase {
	return DIFF_USECASE{
		config: cfg
		engine: diagram_engine
		svg:    svg
	}
}

pub fn (rcvr DIFF_USECASE) diff_svg_from(input request.DiffInput) !response.DiffImages {
	logger := rcvr.config.logger()
	logger.debug('IUDDSF0001', 'theme=${input.theme}')
	before_document := rcvr.engine.parse_document(input.before)!
	after_document := rcvr.engine.parse_document(input.after)!
	before_plans := rcvr.engine.build_plans_from(request.RenderInput{
		document: before_document
		theme:    input.theme
		base_dir: input.before_dir
	})!
	after_plans := rcvr.engine.build_plans_from(request.RenderInput{
		document: after_document
		theme:    input.theme
		base_dir: input.after_dir
	})!
	mut before_plan := rcvr.single_or_combined_plan(before_plans)!
	mut after_plan := rcvr.single_or_combined_plan(after_plans)!
	before_by_id := draw_ops_by_id(before_plan.ops)
	after_by_id := draw_ops_by_id(after_plan.ops)
	before_plan.ops = removed_or_changed_ops(before_plan.ops, after_by_id)
	after_plan.ops = added_or_changed_ops(after_plan.ops, before_by_id)
	logger.debug('IUDDSF0002', 'removed=${before_plan.ops.len} added=${after_plan.ops.len}')
	logger.debug('IUDDSF0003')
	return response.DiffImages{
		removed_svg: rcvr.svg.render_svg(before_plan)!.xml
		added_svg:   rcvr.svg.render_svg(after_plan)!.xml
	}
}

fn (rcvr DIFF_USECASE) single_or_combined_plan(plans []common.Plan) !common.Plan {
	logger := rcvr.config.logger()
	if plans.len == 1 {
		logger.debug('IUDSOCP0001', 'using single-frame plan')
		return plans[0]
	}
	logger.debug('IUDSOCP0002', 'combining ${plans.len} frame(s)')
	return rcvr.engine.combine_plans(plans)
}

fn draw_ops_by_id(ops []common.DrawOp) map[string]common.DrawOp {
	mut by_id := map[string]common.DrawOp{}
	for op in ops {
		if op.id != '' {
			by_id[op.id] = op
		}
	}
	return by_id
}

fn removed_or_changed_ops(before_ops []common.DrawOp, after_by_id map[string]common.DrawOp) []common.DrawOp {
	mut result := []common.DrawOp{}
	for op in before_ops {
		if op.id == '' || op.kind == 'line' {
			continue
		}
		if next := after_by_id[op.id] {
			if !same_draw_op(op, next) {
				result << highlight_diff_op(op, '#FEE4E2', '#D92D20')
			}
		} else {
			result << highlight_diff_op(op, '#FEE4E2', '#D92D20')
		}
	}
	return result
}

fn added_or_changed_ops(after_ops []common.DrawOp, before_by_id map[string]common.DrawOp) []common.DrawOp {
	mut result := []common.DrawOp{}
	for op in after_ops {
		if op.id == '' || op.kind == 'line' {
			continue
		}
		if previous := before_by_id[op.id] {
			if !same_draw_op(previous, op) {
				result << highlight_diff_op(op, '#D1FADF', '#039855')
			}
		} else {
			result << highlight_diff_op(op, '#D1FADF', '#039855')
		}
	}
	return result
}

fn same_draw_op(a common.DrawOp, b common.DrawOp) bool {
	return a.kind == b.kind && a.label == b.label && a.x == b.x && a.y == b.y && a.width == b.width
		&& a.height == b.height && a.fill == b.fill && a.stroke == b.stroke
}

fn highlight_diff_op(op common.DrawOp, fill string, stroke string) common.DrawOp {
	mut highlighted := op
	highlighted.fill = fill
	highlighted.stroke = stroke
	return highlighted
}
