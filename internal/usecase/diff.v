module usecase

import internal.config
import internal.entity
import internal.repository
import internal.usecase.v1.engine

pub interface DiffUsecase {
	diff_svg_from(request entity.DiffRequest) !entity.DiffImages
}

struct DIFF_USECASE {
	config config.Configuration
	engine engine.Engine
	svg    repository.SVGRenderer
}

pub fn init_diff_usecase(cfg config.Configuration, diagram_engine engine.Engine,
	svg repository.SVGRenderer) DiffUsecase {
	return DIFF_USECASE{
		config: cfg
		engine: diagram_engine
		svg:    svg
	}
}

pub fn (rcvr DIFF_USECASE) diff_svg_from(request entity.DiffRequest) !entity.DiffImages {
	logger := rcvr.config.logger()
	logger.debug('IUDDSF0001', 'theme=${request.theme}')
	before_document := rcvr.engine.parse_document(request.before)!
	after_document := rcvr.engine.parse_document(request.after)!
	before_plans := rcvr.engine.build_plans_from(entity.RenderRequest{
		document: before_document
		theme:    request.theme
		base_dir: request.before_dir
	})!
	after_plans := rcvr.engine.build_plans_from(entity.RenderRequest{
		document: after_document
		theme:    request.theme
		base_dir: request.after_dir
	})!
	mut before_plan := rcvr.single_or_combined_plan(before_plans)!
	mut after_plan := rcvr.single_or_combined_plan(after_plans)!
	before_by_id := draw_ops_by_id(before_plan.ops)
	after_by_id := draw_ops_by_id(after_plan.ops)
	before_plan.ops = removed_or_changed_ops(before_plan.ops, after_by_id)
	after_plan.ops = added_or_changed_ops(after_plan.ops, before_by_id)
	logger.debug('IUDDSF0002', 'removed=${before_plan.ops.len} added=${after_plan.ops.len}')
	logger.debug('IUDDSF0003')
	return entity.DiffImages{
		removed_svg: rcvr.svg.render_svg(before_plan)!
		added_svg:   rcvr.svg.render_svg(after_plan)!
	}
}

fn (rcvr DIFF_USECASE) single_or_combined_plan(plans []entity.Plan) !entity.Plan {
	logger := rcvr.config.logger()
	if plans.len == 1 {
		logger.debug('IUDSOCP0001', 'using single-frame plan')
		return plans[0]
	}
	logger.debug('IUDSOCP0002', 'combining ${plans.len} frame(s)')
	return rcvr.engine.combine_plans(plans)
}

fn draw_ops_by_id(ops []entity.DrawOp) map[string]entity.DrawOp {
	mut by_id := map[string]entity.DrawOp{}
	for op in ops {
		if op.id != '' {
			by_id[op.id] = op
		}
	}
	return by_id
}

fn removed_or_changed_ops(before_ops []entity.DrawOp, after_by_id map[string]entity.DrawOp) []entity.DrawOp {
	mut result := []entity.DrawOp{}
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

fn added_or_changed_ops(after_ops []entity.DrawOp, before_by_id map[string]entity.DrawOp) []entity.DrawOp {
	mut result := []entity.DrawOp{}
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

fn same_draw_op(a entity.DrawOp, b entity.DrawOp) bool {
	return a.kind == b.kind && a.label == b.label && a.x == b.x && a.y == b.y && a.width == b.width
		&& a.height == b.height && a.fill == b.fill && a.stroke == b.stroke
}

fn highlight_diff_op(op entity.DrawOp, fill string, stroke string) entity.DrawOp {
	mut highlighted := op
	highlighted.fill = fill
	highlighted.stroke = stroke
	return highlighted
}
