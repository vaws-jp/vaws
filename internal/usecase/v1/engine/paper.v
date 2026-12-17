module engine

import internal.entity.model.ast
import internal.entity.model.common

const millimeters_per_inch = 25.4
const svg_pixels_per_inch = 96.0

fn place_frame_on_paper(frame ast.Node, mut plan common.Plan) ! {
	paper_size := frame.attr('paper-size').trim_space()
	orientation := frame.attr('orientation').trim_space().to_lower()
	horizontal_align := frame.attr('horizontal-align').trim_space().to_lower()
	vertical_align := frame.attr('vertical-align').trim_space().to_lower()
	plan.frame_width = plan.width
	plan.frame_height = plan.height
	if paper_size == '' && orientation == '' && horizontal_align == '' && vertical_align == '' {
		return
	}

	resolved_paper_size := if paper_size == '' { 'a4' } else { paper_size.to_lower() }
	paper_width_mm, paper_height_mm := paper_dimensions_mm(resolved_paper_size)!
	resolved_orientation := if orientation == '' { 'landscape' } else { orientation }
	if resolved_orientation !in ['portrait', 'landscape'] {
		return error('orientation must be portrait or landscape')
	}
	mut paper_width := paper_width_mm * svg_pixels_per_inch / millimeters_per_inch
	mut paper_height := paper_height_mm * svg_pixels_per_inch / millimeters_per_inch
	if (resolved_orientation == 'landscape' && paper_width < paper_height)
		|| (resolved_orientation == 'portrait' && paper_width > paper_height) {
		paper_width, paper_height = paper_height, paper_width
	}
	if plan.width > paper_width || plan.height > paper_height {
		return error('frame dimensions ${plan.width} x ${plan.height} do not fit ${resolved_paper_size} ${resolved_orientation} paper dimensions ${paper_width} x ${paper_height}')
	}

	plan.frame_x = aligned_frame_offset(paper_width - plan.width, horizontal_align, 'center',
		'horizontal-align', ['left', 'center', 'right'])!
	plan.frame_y = aligned_frame_offset(paper_height - plan.height, vertical_align, 'middle',
		'vertical-align', ['top', 'middle', 'bottom'])!
	for index, op in plan.ops {
		plan.ops[index] = shifted_draw_op(op, plan.frame_x, plan.frame_y)
	}
	plan.width = paper_width
	plan.height = paper_height
	plan.paper_size = resolved_paper_size
	plan.orientation = resolved_orientation
}

fn paper_dimensions_mm(paper_size string) !(f64, f64) {
	return match paper_size {
		'a0' { 841.0, 1189.0 }
		'a1' { 594.0, 841.0 }
		'a2' { 420.0, 594.0 }
		'a3' { 297.0, 420.0 }
		'a4' { 210.0, 297.0 }
		'a5' { 148.0, 210.0 }
		'a6' { 105.0, 148.0 }
		'letter' { 215.9, 279.4 }
		'legal' { 215.9, 355.6 }
		'tabloid' { 279.4, 431.8 }
		'executive' { 184.15, 266.7 }
		'widescreen' { 254.0, 142.875 }
		else {
			return error('paper-size must be one of A0, A1, A2, A3, A4, A5, A6, Letter, Legal, Tabloid, Executive, Widescreen')
		}
	}
}

fn aligned_frame_offset(available f64, requested string, default_align string, attribute string, allowed []string) !f64 {
	alignment := if requested == '' { default_align } else { requested }
	if alignment !in allowed {
		return error('${attribute} must be ${allowed.join(', ')}')
	}
	return match alignment {
		'right', 'bottom' { available }
		'center', 'middle' { available / 2 }
		else { 0.0 }
	}
}
