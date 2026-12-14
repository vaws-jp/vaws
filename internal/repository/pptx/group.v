module pptx

import internal.config
import math
import internal.entity.model.common as diagram_model
import internal.entity.model.pptx as pptx_model

fn append_group_frames(mut shapes []pptx_model.Shape, op diagram_model.DrawOp, background string) {
	if op.stack_step > 0 {
		append_group_frame(mut shapes, op, op.x + op.stack_step * 2, op.y + op.stack_step * 2,
			'group-frame-back-2', background)
		append_group_frame(mut shapes, op, op.x + op.stack_step, op.y + op.stack_step,
			'group-frame-back-1', background)
	}
	append_group_frame(mut shapes, op, op.x, op.y, 'group-frame', background)
}

fn append_group_frame(mut shapes []pptx_model.Shape, op diagram_model.DrawOp, x f64, y f64,
	suffix string, background string) {
	mut fill := op.fill
	if op.stack_step > 0 && fill.to_lower_ascii() in ['', 'none', 'transparent'] {
		fill = background
	}
	shapes << pptx_model.Shape{
		name:         shape_name(op, suffix)
		kind:         if op.radius > 0 { 'round_rect' } else { 'rect' }
		x:            x
		y:            y
		width:        op.width
		height:       op.height
		fill:         fill
		stroke:       op.stroke
		stroke_width: 1
		dash:         if op.style == 'dashed' { 'dash' } else { '' }
		opacity:      op.opacity
		radius:       op.radius
	}
}

fn append_group_header(mut shapes []pptx_model.Shape, op diagram_model.DrawOp, settings config.Settings) {
	if op.label == '' {
		return
	}
	tag_height := settings.default_item_size
	icon_svg := svg_from_data_uri(op.icon_data)
	icon_space := if icon_svg != '' {
		settings.default_group_icon_label_space
	} else {
		settings.default_group_label_space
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
	label_font_size := if op.font_size > 0 { op.font_size } else { settings.default_svg_font_size }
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
