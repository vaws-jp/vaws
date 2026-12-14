module engine

import internal.config
import internal.entity.model.ast

const millimeters_per_inch = 25.4
const svg_pixels_per_inch = 96.0

fn frame_canvas_defaults(frame ast.Node, settings config.Settings) !(f64, f64) {
	paper_size := frame.attr('paper-size').trim_space()
	orientation := frame.attr('orientation').trim_space().to_lower()
	if paper_size == '' && orientation == '' {
		return settings.default_frame_width, settings.default_frame_height
	}

	resolved_paper_size := if paper_size == '' { 'a4' } else { paper_size.to_lower() }
	dimensions_mm := match resolved_paper_size {
		'a0' { [841.0, 1189.0] }
		'a1' { [594.0, 841.0] }
		'a2' { [420.0, 594.0] }
		'a3' { [297.0, 420.0] }
		'a4' { [210.0, 297.0] }
		'a5' { [148.0, 210.0] }
		'a6' { [105.0, 148.0] }
		'letter' { [215.9, 279.4] }
		'legal' { [215.9, 355.6] }
		'tabloid' { [279.4, 431.8] }
		'executive' { [184.15, 266.7] }
		'widescreen' { [254.0, 142.875] }
		else {
			return error('paper-size must be one of A0, A1, A2, A3, A4, A5, A6, Letter, Legal, Tabloid, Executive, Widescreen')
		}
	}
	resolved_orientation := if orientation == '' { 'landscape' } else { orientation }
	if resolved_orientation !in ['portrait', 'landscape'] {
		return error('orientation must be portrait or landscape')
	}
	mut width_mm := dimensions_mm[0]
	mut height_mm := dimensions_mm[1]
	if (resolved_orientation == 'landscape' && width_mm < height_mm)
		|| (resolved_orientation == 'portrait' && width_mm > height_mm) {
		width_mm, height_mm = height_mm, width_mm
	}
	pixels_per_mm := svg_pixels_per_inch / millimeters_per_inch
	return width_mm * pixels_per_mm, height_mm * pixels_per_mm
}
