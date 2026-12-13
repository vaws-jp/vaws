module internal_tests

import internal.config
import internal.repository
import internal.entity.model.common

fn test_svg_output_escapes_text() {
	plan := common.Plan{
		width:      100
		height:     80
		background: '#FFFFFF'
		ops:        [
			common.DrawOp{
				kind:       'rect'
				label:      '<API & worker>'
				x:          4
				y:          4
				width:      92
				height:     72
				fill:       '#FFFFFF'
				stroke:     '#475467'
				text_color: '#101828'
				font_size:  14
				radius:     6
			},
		]
	}
	output := repository.init_svg_renderer(config.load()).render_svg(plan) or {
		assert false, err.msg()
		return
	}
	assert output.contains('&lt;API &amp; worker&gt;')
	assert output.contains('<svg ')
}

fn test_svg_renders_embedded_service_icon() {
	plan := common.Plan{
		width:      80
		height:     80
		background: '#FFFFFF'
		ops:        [
			common.DrawOp{
				kind:       'item'
				label:      'Lambda'
				icon_data:  'data:image/svg+xml;base64,PHN2Zz4='
				width:      80
				height:     80
				text_color: '#101828'
			},
		]
	}
	output := repository.init_svg_renderer(config.load()).render_svg(plan) or {
		assert false, err.msg()
		return
	}
	assert output.contains('<image ')
	assert output.contains('data:image/svg+xml;base64,PHN2Zz4=')
	assert output.contains('Lambda')
}

fn test_group_tag_header_border_matches_icon_frame_size() {
	plan := common.Plan{
		width:  240
		height: 140
		ops:    [
			common.DrawOp{
				kind:      'group'
				label:     'Cloud'
				x:         10
				y:         20
				width:     200
				height:    100
				stroke:    '#475467'
				icon_data: 'data:image/svg+xml;base64,PHN2Zz4='
			},
		]
	}
	output := repository.init_svg_renderer(config.load()).render_svg(plan)!
	assert output.contains('d="M 8 4 H 97 L 111 20 L 97 36 H 8 Z"')
	assert output.contains('<image x="8" y="4" width="32" height="32"')
	assert output.contains('<text x="44" y="20" dominant-baseline="middle"')
}

fn test_stacked_group_fills_three_inset_frames_and_preserves_explicit_color() {
	plan := common.Plan{
		width:      100
		height:     80
		background: '#FFFFFF'
		ops:        [
			common.DrawOp{ kind: 'line', x: 5, y: 30, x2: 45, y2: 30, stroke: '#112233' },
			common.DrawOp{
				kind:       'group'
				x:          10
				y:          10
				width:      60
				height:     40
				stack_step: 5
				fill:       '#123456'
				stroke:     '#475467'
			},
		]
	}
	output := repository.init_svg_renderer(config.load()).render_svg(plan)!
	back_farthest := '<rect x="20" y="20" width="60" height="40" rx="0" fill="#123456" stroke="#475467"/>'
	back_nearest := '<rect x="15" y="15" width="60" height="40" rx="0" fill="#123456" stroke="#475467"/>'
	front := '<rect x="10" y="10" width="60" height="40" rx="0" fill="#123456" stroke="#475467"/>'
	back_farthest_index := output.index(back_farthest) or {
		assert false, 'expected the farthest backing frame'
		return
	}
	back_nearest_index := output.index(back_nearest) or {
		assert false, 'expected the nearest backing frame'
		return
	}
	front_index := output.index(front) or {
		assert false, 'expected the filled front frame'
		return
	}
	assert back_farthest_index < back_nearest_index
	assert back_nearest_index < front_index
	line_index := output.index('<line ') or { -1 }
	assert front_index < line_index
	assert 20 + 60 == 10 + 60 + 10
	assert 20 + 40 == 10 + 40 + 10
}

fn test_svg_renders_debug_anchor_bounds_and_point_tooltips() {
	plan := common.Plan{
		width:      120
		height:     80
		background: '#FFFFFF'
		ops:        [
			common.DrawOp{
				kind:         'anchor_debug_box'
				label:        'hub (4/side)'
				x:            10
				y:            10
				width:        40
				height:       30
				stroke:       '#7C3AED'
				stroke_width: 1.5
				font_size:    11
			},
			common.DrawOp{
				kind:         'anchor_debug_point'
				label:        'hub right-2 (used)'
				x:            50
				y:            20
				radius:       4
				fill:         '#F97316'
				stroke:       '#C2410C'
				stroke_width: 1
			},
		]
	}
	output := repository.init_svg_renderer(config.load()).render_svg(plan)!
	assert output.contains('<rect x="10" y="10" width="40" height="30" fill="none" stroke="#7C3AED"')
	assert output.contains('<circle cx="50" cy="20" r="4" fill="#F97316"')
	assert output.count('<g data-vaws-debug="anchor">') == 2
	assert output.contains('<title>hub right-2 (used)</title>')
}

fn test_svg_groups_layers_in_stable_z_order_and_applies_opacity() {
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
					opacity: 0.6
				}
			},
			common.DrawLayer{
				Identity: common.Identity{
					id: 'first'
				}
				Display:  common.Display{
					z_index: 10
				}
			},
			common.DrawLayer{
				Identity: common.Identity{
					id: 'second'
				}
				Display:  common.Display{
					z_index: 10
				}
			},
		]
		ops:    [
			common.DrawOp{
				kind:     'rect'
				layer_id: 'high'
				label:    'High'
				visible:  true
			},
			common.DrawOp{
				kind:     'rect'
				layer_id: 'first'
				label:    'First'
				visible:  true
			},
			common.DrawOp{
				kind:     'rect'
				layer_id: 'second'
				label:    'Second'
				visible:  true
			},
		]
	}
	output := repository.init_svg_renderer(config.load()).render_svg(plan)!
	assert output.contains('<g id="vaws-layer-2" data-layer-id="high" opacity="0.6">')
	assert output.index('First') or { -1 } < output.index('Second') or { -1 }
	assert output.index('Second') or { -1 } < output.index('High') or { -1 }
}

fn test_svg_hides_invisible_layers_and_elements() {
	plan := common.Plan{
		width:  100
		height: 80
		layers: [
			common.DrawLayer{
				Identity: common.Identity{
					id: 'visible'
				}
				Display:  common.Display{
					visible: true
				}
			},
			common.DrawLayer{
				Identity: common.Identity{
					id: 'hidden'
				}
				Display:  common.Display{
					visible: false
				}
			},
		]
		ops:    [
			common.DrawOp{
				kind:     'rect'
				layer_id: 'visible'
				label:    'Shown'
				visible:  false
			},
			common.DrawOp{
				kind:     'rect'
				layer_id: 'hidden'
				label:    'Hidden'
				visible:  true
			},
		]
	}
	output := repository.init_svg_renderer(config.load()).render_svg(plan)!
	assert output.contains('data-layer-id="visible"')
	assert !output.contains('data-layer-id="hidden"')
	assert !output.contains('Shown')
	assert !output.contains('Hidden')
}
