module internal_tests

import internal.config
import internal.repository.pptx as pptx_repository
import internal.entity.model.common

fn test_pptx_output_contains_native_shapes_and_one_slide_per_frame() {
	renderer := pptx_repository.init_pptx_renderer(config.load())
	plans := [
		common.Plan{
			id:         'overview'
			width:      960
			height:     540
			background: '#FFFFFF'
			ops:        [
				common.DrawOp{
					kind:       'rect'
					id:         'vpc'
					label:      'VPC & services'
					x:          20
					y:          30
					width:      200
					height:     100
					fill:       '#FFFFFF'
					stroke:     '#475467'
					text_color: '#101828'
					text_align: 'center'
					font_size:  14
				},
				common.DrawOp{
					kind:      'line'
					id:        'route'
					points:    [
						common.Point{ x: 220, y: 80 },
						common.Point{ x: 320, y: 80 },
						common.Point{ x: 320, y: 120 },
					]
					stroke:    '#344054'
					arrowhead: true
				},
				common.DrawOp{
					kind:      'item'
					id:        'lambda'
					label:     'Lambda'
					x:         360
					y:         40
					width:     80
					height:    100
					icon_size: 32
					icon_data: 'data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAxIDEiPjxjaXJjbGUgY3g9IjAuNSIgY3k9IjAuNSIgcj0iMC41Ii8+PC9zdmc+'
				},
				common.DrawOp{
					kind:       'group'
					id:         'availability-zone'
					label:      'AZ'
					x:          500
					y:          160
					width:      180
					height:     220
					fill:       'none'
					stroke:     '#98A2B3'
					stack_step: 4
				},
			]
		},
		common.Plan{
			id:         'detail'
			width:      640
			height:     480
			background: '#F9FAFB'
			ops:        [
				common.DrawOp{
					kind:       'ellipse'
					id:         'database'
					label:      'Database'
					x:          80
					y:          80
					width:      160
					height:     100
					fill:       '#EFF8FF'
					stroke:     '#1570EF'
					text_color: '#101828'
					text_align: 'center'
					font_size:  14
				},
			]
		},
	]
	content := renderer.render_pptx(plans) or {
		assert false, err.msg()
		return
	}
	assert content.len > 0
	assert content[0] == 0x50
	assert content[1] == 0x4b
	archive_text := content.bytestr()
	assert archive_text.contains('ppt/slides/slide2.xml')
	assert archive_text.contains('<p:sldId id="256" r:id="rId2"/>')
	assert archive_text.contains('<p:sldId id="257" r:id="rId3"/>')
	assert archive_text.contains('<p:sldLayoutId id="2147483649" r:id="rId1"/>')
	assert archive_text.contains('name="vpc-shape"')
	assert archive_text.contains('name="route-connection-1"')
	assert archive_text.contains('name="route-connection-2"')
	assert archive_text.count('<a:prstGeom prst="line">') == 2
	assert archive_text.count('<a:tailEnd type="triangle"') == 1
	assert archive_text.contains('<a:tailEnd type="triangle" w="sm" len="sm"/>')
	assert archive_text.contains('<a:custGeom>')
	assert archive_text.contains('availability-zone-group-frame-back-2')
	assert archive_text.contains('<a:solidFill><a:srgbClr val="FFFFFF"')
	assert archive_text.contains('<p:pic>')
	assert archive_text.contains('ppt/media/icon1_1.svg')
	assert archive_text.contains('ppt/media/preview1_1.png')
	assert archive_text.contains('VPC &amp; services')
	assert archive_text.contains('Database')
	assert !archive_text.contains('ppt/media/diagram1.svg')
	assert !archive_text.contains('name="availability-zone-shape"')
	group_back_index := archive_text.index('name="availability-zone-group-frame-back-2"') or { -1 }
	group_header_index := archive_text.index('name="availability-zone-group-label-tab"') or { -1 }
	first_line_index := archive_text.index('name="route-connection-1"') or { -1 }
	first_diagram_shape_index := archive_text.index('name="vpc-shape"') or { -1 }
	assert group_back_index >= 0
	assert group_header_index >= 0
	assert group_back_index < group_header_index
	assert first_line_index < first_diagram_shape_index
	assert first_diagram_shape_index < group_header_index
}

fn test_pptx_group_frames_are_behind_shapes_from_all_layers() {
	renderer := pptx_repository.init_pptx_renderer(config.load())
	plan := common.Plan{
		width:  100
		height: 80
		layers: [
			common.DrawLayer{
				Identity: common.Identity{
					id: 'high'
				}
				Display:  common.Display{
					z_index: 20
					visible: true
				}
			},
			common.DrawLayer{
				Identity: common.Identity{
					id: 'low'
				}
				Display:  common.Display{
					z_index: 10
					visible: true
				}
			},
		]
		ops:    [
			common.DrawOp{
				kind:     'group'
				id:       'high-group'
				layer_id: 'high'
				label:    'High Group'
				x:        10
				y:        10
				width:    80
				height:   60
				fill:     'none'
				stroke:   '#98A2B3'
				visible:  true
			},
			common.DrawOp{
				kind:     'rect'
				id:       'low-shape'
				layer_id: 'low'
				x:        20
				y:        20
				width:    20
				height:   20
				fill:     '#FFFFFF'
				stroke:   '#475467'
				visible:  true
			},
		]
	}
	content := renderer.render_pptx([plan]) or {
		assert false, err.msg()
		return
	}
	archive_text := content.bytestr()
	group_frame_index := archive_text.index('name="high-group-group-frame"') or { -1 }
	shape_index := archive_text.index('name="low-shape-shape"') or { -1 }
	group_tag_index := archive_text.index('name="high-group-group-label-tab"') or { -1 }
	assert group_frame_index >= 0
	assert shape_index >= 0
	assert group_tag_index >= 0
	assert group_frame_index < shape_index
	assert shape_index < group_tag_index
	group_tag_xml := archive_text[group_tag_index..]
	tag_fill_index := group_tag_xml.index('<a:solidFill><a:srgbClr val="FFFFFF"') or { -1 }
	tag_end_index := group_tag_xml.index('</p:sp>') or { -1 }
	assert tag_fill_index >= 0
	assert tag_end_index > tag_fill_index
}

fn test_pptx_uses_fixed_physical_paper_dimensions() {
	renderer := pptx_repository.init_pptx_renderer(config.load())
	plan := common.Plan{
		width:       210.0 * 96.0 / 25.4
		height:      297.0 * 96.0 / 25.4
		paper_size:  'a4'
		orientation: 'portrait'
		background:  '#FFFFFF'
	}
	content := renderer.render_pptx([plan]) or {
		assert false, err.msg()
		return
	}
	assert content.bytestr().contains('<p:sldSz cx="7560000" cy="10692000" type="custom"/>')
}

fn test_pptx_rejects_mixed_paper_dimensions() {
	renderer := pptx_repository.init_pptx_renderer(config.load())
	a4 := common.Plan{
		width:       210.0 * 96.0 / 25.4
		height:      297.0 * 96.0 / 25.4
		paper_size:  'a4'
		orientation: 'portrait'
	}
	a3 := common.Plan{
		width:       297.0 * 96.0 / 25.4
		height:      420.0 * 96.0 / 25.4
		paper_size:  'a3'
		orientation: 'portrait'
	}
	renderer.render_pptx([a4, a3]) or {
		assert err.msg().contains('same paper size and orientation')
		return
	}
	assert false, 'expected mixed paper dimensions to fail'
}

fn test_pptx_renderer_rejects_empty_presentations() {
	renderer := pptx_repository.init_pptx_renderer(config.load())
	renderer.render_pptx([]common.Plan{}) or {
		assert err.msg() == 'PPTX presentation must contain at least one slide'
		return
	}
	assert false, 'expected an empty presentation to fail'
}
