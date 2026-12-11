module internal_tests

import internal.entity
import internal.config
import internal.repository

fn test_svg_output_escapes_text() {
	plan := entity.Plan{
		width:      100
		height:     80
		background: '#FFFFFF'
		ops:        [
			entity.DrawOp{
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
	plan := entity.Plan{
		width:      80
		height:     80
		background: '#FFFFFF'
		ops:        [
			entity.DrawOp{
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
	plan := entity.Plan{
		width:  240
		height: 140
		ops:    [
			entity.DrawOp{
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
