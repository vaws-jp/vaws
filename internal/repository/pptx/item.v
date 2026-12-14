module pptx

import internal.config
import math
import internal.entity.model.common as diagram_model
import internal.entity.model.pptx as pptx_model
import internal.repository.common as shared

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

fn append_item(mut shapes []pptx_model.Shape, op diagram_model.DrawOp, settings config.Settings) {
	requested_icon_size := if op.icon_size > 0 {
		op.icon_size
	} else {
		settings.default_icon_render_size
	}
	icon_size := math.min(requested_icon_size, math.min(op.width, op.height * 0.6))
	icon_x := op.x + (op.width - icon_size) / 2 + op.offset_x
	label_font_size := if op.font_size > 0 { op.font_size } else { settings.default_svg_font_size }
	max_chars := int(math.max(1.0, math.floor(settings.default_item_label_width /
		(label_font_size * settings.default_item_label_char_width))))
	label_lines := shared.wrap_item_label(op.label, max_chars)
	line_height := label_font_size * settings.default_item_label_line_height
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
