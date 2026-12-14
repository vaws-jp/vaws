module pptx

import internal.entity.model.common as diagram_model
import internal.entity.model.pptx as pptx_model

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
