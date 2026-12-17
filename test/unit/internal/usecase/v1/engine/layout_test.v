module internal_tests

import internal.config
import internal.usecase.v1.engine
import internal.entity.request
import internal.entity.model.ast

fn test_layout_rectangle_in_frame() {
	doc := engine_for_tests().parse_document('<frame width="640" height="360"><rectangle id="api" title="API"/></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].width == 640
	assert plans[0].height == 360
	assert plans[0].ops.len == 1
	assert plans[0].ops[0].label == 'API'
	assert plans[0].ops[0].width == 592
	assert plans[0].ops[0].height == 312
}

fn test_frame_metadata_band_and_group_header_have_clearance() {
	settings := config.load().settings()
	doc := engine_for_tests().parse_document('<frame id="main" title="Architecture" width="240" height="180" padding="40"><aws-cloud id="cloud" title="AWS Cloud"><rectangle id="api" title="API"/></aws-cloud></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	metadata_tags := plans[0].ops.filter(it.kind == 'metadata_tag')
	groups := plans[0].ops.filter(it.kind == 'group')
	assert metadata_tags.len == 2
	assert groups.len == 1
	metadata_bottom := metadata_tags[0].y + metadata_tags[0].height
	group_header_top := groups[0].y - settings.default_item_size / 2
	assert metadata_tags[0].x == 4
	assert metadata_tags[0].y == 4
	assert groups[0].y == 49
	assert group_header_top >= metadata_bottom + 2
	assert groups[0].y + groups[0].height <= plans[0].height
}

fn test_paper_size_keeps_frame_dimensions_and_centers_frame_by_default() {
	doc := engine_for_tests().parse_document('<frame paper-size="A4"/>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	paper_width := 297.0 * 96.0 / 25.4
	paper_height := 210.0 * 96.0 / 25.4
	assert plans[0].width == paper_width
	assert plans[0].height == paper_height
	assert plans[0].frame_width == 960
	assert plans[0].frame_height == 540
	assert plans[0].frame_x == (paper_width - 960) / 2
	assert plans[0].frame_y == (paper_height - 540) / 2
}

fn test_paper_size_orientation_selects_portrait_paper_without_changing_frame() {
	doc := engine_for_tests().parse_document('<frame paper-size="A4" orientation="portrait" width="640" height="360"/>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].width == 210.0 * 96.0 / 25.4
	assert plans[0].height == 297.0 * 96.0 / 25.4
	assert plans[0].frame_width == 640
	assert plans[0].frame_height == 360
}

fn test_orientation_without_paper_size_uses_a4() {
	doc := engine_for_tests().parse_document('<frame orientation="portrait" width="640" height="360"/>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].width == 210.0 * 96.0 / 25.4
	assert plans[0].height == 297.0 * 96.0 / 25.4
	assert plans[0].paper_size == 'a4'
}

fn test_paper_alignment_supports_left_top_center_middle_and_right_bottom() {
	cases := [
		['left', 'top', '0', '0'],
		['center', 'middle', '0.5', '0.5'],
		['right', 'bottom', '1', '1'],
	]
	for values in cases {
		doc := engine_for_tests().parse_document('<frame paper-size="A4" width="640" height="360" horizontal-align="${values[0]}" vertical-align="${values[1]}"><rectangle id="body"/></frame>') or {
			assert false, err.msg()
			return
		}
		plans := engine_for_tests().build_plans(doc, 'light') or {
			assert false, err.msg()
			return
		}
		plan := plans[0]
		expected_x := (297.0 * 96.0 / 25.4 - 640) * values[2].f64()
		expected_y := (210.0 * 96.0 / 25.4 - 360) * values[3].f64()
		assert plan.frame_x == expected_x
		assert plan.frame_y == expected_y
		assert plan.ops[0].x == expected_x + 24
		assert plan.ops[0].y == expected_y + 24
	}
}

fn test_paper_placement_shifts_connection_endpoints_and_route_points() {
	doc := engine_for_tests().parse_document('<frame paper-size="A4" width="640" height="360" horizontal-align="right" vertical-align="bottom"><rectangle id="source"/><rectangle id="target"/><connection src="source" dst="target"/></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	plan := plans[0]
	line := plan.ops.filter(it.kind == 'line')[0]
	assert line.x >= plan.frame_x
	assert line.y >= plan.frame_y
	assert line.x2 >= plan.frame_x
	assert line.y2 >= plan.frame_y
	assert line.points.len >= 2
	for point in line.points {
		assert point.x >= plan.frame_x
		assert point.y >= plan.frame_y
	}
}

fn test_render_options_override_xml_paper_orientation_and_frame_dimensions() {
	doc := engine_for_tests().parse_document('<frame paper-size="A5" orientation="portrait" width="100" height="200"/>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans_from(request.RenderInput{
		document:    doc
		theme:       'light'
		paper_size:  'A3'
		orientation: 'landscape'
		width:       '640'
		height:      '360'
	}) or {
		assert false, err.msg()
		return
	}
	assert plans[0].width == 420.0 * 96.0 / 25.4
	assert plans[0].height == 297.0 * 96.0 / 25.4
	assert plans[0].frame_width == 640
	assert plans[0].frame_height == 360
}

fn test_frame_exactly_matching_paper_is_valid() {
	doc := engine_for_tests().parse_document('<frame paper-size="Widescreen"/>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].width == 960
	assert plans[0].height == 540
	assert plans[0].frame_x == 0
	assert plans[0].frame_y == 0
}

fn test_reject_frame_that_does_not_fit_paper() {
	doc := engine_for_tests().parse_document('<frame paper-size="A4" orientation="portrait" width="960" height="540"/>') or {
		assert false, err.msg()
		return
	}
	engine_for_tests().build_plans(doc, 'light') or {
		assert err.msg().contains('do not fit')
		return
	}
	assert false, 'expected an oversized frame to fail'
}

fn test_reject_unknown_frame_paper_size() {
	doc := engine_for_tests().parse_document('<frame paper-size="A9"/>') or {
		assert false, err.msg()
		return
	}
	engine_for_tests().build_plans(doc, 'light') or {
		assert err.msg().contains('paper-size must be one of')
		return
	}
	assert false, 'expected unsupported paper size to fail'
}

fn test_reject_unknown_frame_orientation() {
	doc := engine_for_tests().parse_document('<frame paper-size="A4" orientation="diagonal"/>') or {
		assert false, err.msg()
		return
	}
	engine_for_tests().build_plans(doc, 'light') or {
		assert err.msg().contains('orientation must be portrait or landscape')
		return
	}
	assert false, 'expected unsupported orientation to fail'
}

fn test_reject_unknown_frame_paper_alignment() {
	for attribute in ['horizontal-align="justify"', 'vertical-align="center"'] {
		doc := engine_for_tests().parse_document('<frame paper-size="A4" width="640" height="360" ${attribute}/>') or {
			assert false, err.msg()
			return
		}
		engine_for_tests().build_plans(doc, 'light') or {
			assert err.msg().contains('align must be')
			continue
		}
		assert false, 'expected unsupported paper alignment to fail'
	}
}

fn test_stack_wrapper_insets_content_and_preserves_explicit_fill() {
	doc := engine_for_tests().parse_document('<frame width="200" height="160" padding="0"><stack><aws-cloud id="stacked" title="Stacked"><rectangle id="inside"/></aws-cloud></stack></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	group := plans[0].ops.filter(it.kind == 'group')[0]
	assert group.stack_step == 12
	assert group.width == 176
	assert group.height == 136
	assert group.fill == plans[0].background

	colored_doc := engine_for_tests().parse_document('<frame width="200" height="160" padding="0"><stack><aws-cloud id="stacked" title="Stacked" fill="#123456"><rectangle id="inside"/></aws-cloud></stack></frame>') or {
		assert false, err.msg()
		return
	}
	colored_plans := engine_for_tests().build_plans(colored_doc, 'light') or {
		assert false, err.msg()
		return
	}
	colored_group := colored_plans[0].ops.filter(it.kind == 'group')[0]
	assert colored_group.fill == '#123456'
}

fn test_unstacked_box_fills_default_to_transparent_and_explicit_fill_is_kept() {
	doc := engine_for_tests().parse_document('<frame width="240" height="180" padding="0"><rectangle id="transparent"/><rectangle id="colored" fill="#123456"/><aws-cloud id="cloud"><rectangle id="inside"/></aws-cloud></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	transparent := plans[0].ops.filter(it.id == 'transparent')[0]
	colored := plans[0].ops.filter(it.id == 'colored')[0]
	group := plans[0].ops.filter(it.kind == 'group')[0]
	assert transparent.fill == 'none'
	assert colored.fill == '#123456'
	assert group.fill == 'none'
}

fn test_vertical_group_spacing_keeps_the_next_tag_outside_previous_group() {
	settings := config.load().settings()
	doc := engine_for_tests().parse_document('<frame width="240" height="180" padding="0" layout="vertical" gap="8"><generic-group id="first" title="First" height="60"/><generic-group id="second" title="Second" height="60"/></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	groups := plans[0].ops.filter(it.kind == 'group')
	assert groups.len == 2
	tag_height := settings.default_item_size
	first_group_bottom := groups[0].y + groups[0].height
	second_tag_top := groups[1].y - tag_height / 2
	assert second_tag_top - first_group_bottom == 8
}

fn test_nested_group_padding_separates_header_tabs() {
	settings := config.load().settings()
	doc := engine_for_tests().parse_document('<frame width="240" height="240" padding="0"><aws-cloud id="parent" title="Parent" height="160"><ec2-instance-contents id="child" title="Child" height="80"><rectangle id="service" title="Service"/></ec2-instance-contents></aws-cloud></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	groups := plans[0].ops.filter(it.kind == 'group')
	assert groups.len == 2
	parent_header_bottom := groups[0].y + settings.default_item_size / 2
	child_header_top := groups[1].y - settings.default_item_size / 2
	assert child_header_top - parent_header_bottom == 6
}

fn test_vertical_layout_preserves_group_gap_through_row_and_col_wrappers() {
	settings := config.load().settings()
	doc := engine_for_tests().parse_document('<frame width="300" height="220" padding="0" layout="vertical" gap="16"><row height="80"><col><aws-cloud id="cloud" title="AWS Cloud"><rectangle id="aws-service" title="Service"/></aws-cloud></col></row><row height="80"><col><ec2-instance-contents id="ec2" title="EC2"><rectangle id="ec2-service" title="EC2 Service"/></ec2-instance-contents></col></row></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	groups := plans[0].ops.filter(it.kind == 'group')
	assert groups.len == 2
	first_group_bottom := groups[0].y + groups[0].height
	next_tag_top := groups[1].y - settings.default_item_size / 2
	assert next_tag_top - first_group_bottom == 16
}

fn test_connection_and_combined_pages() {
	doc := engine_for_tests().parse_document('<vaws version="1"><frames><frame id="one" width="100" height="80"><rectangle id="a"/><rectangle id="b"/><connections><connection src="a" dst="b" kind="traffic"/></connections></frame><frame id="two" width="120" height="90"/></frames></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'dark') or {
		assert false, err.msg()
		return
	}
	assert plans.len == 2
	assert plans[0].ops.filter(it.kind == 'line').len == 1
	assert plans[0].background == '#101828'
	line := plans[0].ops.filter(it.kind == 'line')[0]
	first_box := plans[0].ops.filter(it.id == 'a')[0]
	second_box := plans[0].ops.filter(it.id == 'b')[0]
	assert line.y == first_box.y + first_box.height
	assert line.y2 == second_box.y
	combined := engine_for_tests().combine_plans(plans) or {
		assert false, err.msg()
		return
	}
	assert combined.width == 120
	assert combined.height == 194
}

fn test_ports_are_connection_endpoints() {
	doc := engine_for_tests().parse_document('<frame width="640" height="360"><rectangle id="api" title="API"><port id="api-out" side="right"/></rectangle><rectangle id="db" title="DB"><port id="db-in" side="left"/></rectangle><connections><connection src="api-out" dst="db-in"/></connections></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].ops.any(it.kind == 'port' && it.id == 'api-out')
	assert plans[0].ops.any(it.kind == 'line')
}

fn test_unanchored_ports_spread_along_their_side() {
	doc := engine_for_tests().parse_document('<frame width="200" height="120" padding="0"><rectangle id="api" width="100" height="80"><port id="lan" side="left" title="LAN"/><port id="mgmt" side="left" title="MGT"/></rectangle></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	ports := plans[0].ops.filter(it.kind == 'port')
	assert ports.len == 2
	assert ports[0].y < ports[1].y
	assert ports[0].x == 0
	assert ports[1].x == 0
}

fn test_inline_pipe_table_creates_cells() {
	doc := engine_for_tests().parse_document('<frame width="640" height="360"><table id="services">\n| Service | Role |\n| --- | --- |\n| API | Backend |\n</table></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].ops.len == 4
	assert plans[0].ops[0].fill == '#2563EB'
	assert plans[0].ops[0].label == 'Service'
	assert plans[0].ops[3].label == 'Backend'
}

fn test_markdown_table_supports_cdata_indent_unicode_escaping_and_alignment() {
	doc := engine_for_tests().parse_document('<frame width="720" height="420"><table id="services" format="markdown"><![CDATA[\n      | Service | Description | Count |\n      |:--------|:-----------:|------:|\n      | EC2     | 日本語       | 2     |\n      | RDS     | A \\| B       |       |\n    ]]></table></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	cells := plans[0].ops.filter(it.kind == 'rect')
	assert cells.len == 9
	assert cells[0].label == 'Service'
	assert cells[1].label == 'Description'
	assert cells[2].label == 'Count'
	assert cells[3].label == 'EC2'
	assert cells[4].label == '日本語'
	assert cells[7].label == 'A | B'
	assert cells[8].label == ''
	assert cells[0].text_align == 'start'
	assert cells[1].text_align == 'center'
	assert cells[2].text_align == 'end'
}

fn test_markdown_table_normalizes_to_typed_table_columns_and_rows() {
	doc := engine_for_tests().parse_document('<frame><table id="catalog"><![CDATA[\n| 名前 | 件数 |\n|:-----|-----:|\n| 東京 | 3 |\n]]></table></frame>') or {
		assert false, err.msg()
		return
	}
	element := doc.semantic.frames[0].layers[0].children[0]
	match element {
		ast.Table {
			assert element.columns.len == 2
			assert element.columns[0].align == .start
			assert element.columns[1].align == .end
			assert element.rows.len == 2
			assert element.rows[0].kind == .header
			assert element.rows[1].cells[0].children.len == 1
			text := element.rows[1].cells[0].children[0]
			match text {
				ast.Text {
					assert text.content == '東京'
				}
				else {
					assert false, 'expected a typed Text cell child'
				}
			}
		}
		else {
			assert false, 'expected a typed Table'
		}
	}
}

fn test_aws_group_and_item_render_as_assets() {
	doc := engine_for_tests().parse_document('<vaws version="1"><frames><frame width="640" height="360"><aws-cloud title="Cloud"><rectangle id="lambda" title="Compute"><port id="lambda-out" side="right"/></rectangle><item id="13" name="lambda-service"/></aws-cloud></frame></frames></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].ops.any(it.kind == 'group' && it.icon_data != '')
	assert plans[0].ops.any(it.kind == 'item' && it.icon_data.contains('base64'))
	assert plans[0].ops.any(it.kind == 'port' && it.id == 'lambda-out')
}

fn test_csv_table_import_is_loaded_relative_to_input() {
	doc := engine_for_tests().parse_document('<vaws version="1"><frames><frame width="720" height="420"><table id="imported" src="table-imports.csv"/></frame></frames></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans_from(request.RenderInput{
		document: doc
		theme:    'light'
		base_dir: 'docs/src/examples/samples'
	}) or {
		assert false, err.msg()
		return
	}
	cells := plans[0].ops.filter(it.kind == 'rect')
	assert cells.len == 12
	assert cells[0].label == 'Service'
	assert cells[1].label == 'Role'
	assert cells[2].label == 'Port'
	assert cells[3].label == 'API'
	assert cells[4].label == 'Backend, API'
	assert cells[11].label == '5432'
}

fn test_tsv_table_import_renders_cells() {
	doc := engine_for_tests().parse_document('<vaws version="1"><frame width="720" height="420"><table id="imported" src="table-imports.tsv"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans_from(request.RenderInput{
		document: doc
		theme:    'light'
		base_dir: 'test/unit/internal/usecase/v1/engine/fixtures'
	}) or {
		assert false, err.msg()
		return
	}
	cells := plans[0].ops.filter(it.kind == 'rect')
	assert cells.len == 6
	assert cells[0].label == 'Service'
	assert cells[1].label == 'Count'
	assert cells[2].label == 'API'
	assert cells[5].label == '2'
}

fn test_reusable_table_data_import_can_be_rendered_in_a_table() {
	doc := engine_for_tests().parse_document('<vaws version="1"><data><table-data id="services" src="table-imports.csv"/></data><frame width="720" height="420"><table id="imported" data="services"/><table id="imported-copy" data="services"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans_from(request.RenderInput{
		document: doc
		theme:    'light'
		base_dir: 'docs/src/examples/samples'
	}) or {
		assert false, err.msg()
		return
	}
	cells := plans[0].ops.filter(it.kind == 'rect')
	assert cells.len == 24
	assert cells[0].label == 'Service'
	assert cells[3].label == 'API'
	assert cells[11].label == '5432'
	assert cells[12].label == 'Service'
	assert cells[23].label == '5432'
}

fn test_v2_uses_weighted_layout_anchors_styles_and_direct_lines() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame width="360" height="200" padding="0"><row gap="20"><col span="3"><rectangle id="left"/></col><col weight="9"><rectangle id="right"/></col></row><connections><connection src="left" dst="right" kind="traffic" stroke-style="dotted" src-anchor="right-3" dst-anchor="left-2"/></connections><line x1="10" y1="20" x2="30" y2="40" kind="route" stroke-style="dashed"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	rectangles := plans[0].ops.filter(it.kind == 'rect')
	assert rectangles.len == 2
	assert rectangles[0].width == 85
	assert rectangles[1].width == 255
	assert rectangles[1].x == 105
	traffic := plans[0].ops.filter(it.kind == 'line' && it.style == 'dotted')[0]
	assert traffic.arrowhead
	assert traffic.x == rectangles[0].x + rectangles[0].width
	assert traffic.x2 == rectangles[1].x
	assert traffic.points.len >= 2
	direct := plans[0].ops.filter(it.kind == 'line' && it.style == 'dashed')[0]
	assert !direct.arrowhead
	assert direct.x == 10
	assert direct.y == 20
	assert direct.x2 == 30
	assert direct.y2 == 40
}

fn test_connection_endpoint_children_render_at_independent_anchor_positions() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame width="360" height="240" padding="0"><rectangle id="source" width="100" height="80"/><rectangle id="target" width="100" height="80"/><connection><src anchor="right-2">source</src><dst anchor="left-4">target</dst></connection></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	rectangles := plans[0].ops.filter(it.kind == 'rect')
	connection := plans[0].ops.filter(it.kind == 'line')[0]
	assert connection.x == rectangles[0].x + rectangles[0].width
	assert connection.y == rectangles[0].y + rectangles[0].height * 0.3
	assert connection.x2 == rectangles[1].x
	assert connection.y2 == rectangles[1].y + rectangles[1].height * 0.7
}

fn test_parallel_connections_with_same_endpoints_are_spread_evenly() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame width="360" height="200" padding="0"><row gap="20"><col span="3"><rectangle id="source"/></col><col weight="9"><rectangle id="target"/></col></row><connection id="parallel" src="source" dst="target" kind="route" parallel="3"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	rectangles := plans[0].ops.filter(it.kind == 'rect')
	connections := plans[0].ops.filter(it.kind == 'line' && it.id.starts_with('parallel'))
	assert connections.len == 3
	for connection in connections {
		assert connection.points[0].x == rectangles[0].x + rectangles[0].width
		assert connection.points[connection.points.len - 1].x == rectangles[1].x
	}
	assert connections[0].points[0].y != connections[1].points[0].y
	assert connections[1].points[0].y != connections[2].points[0].y
	assert connections[0].points[connections[0].points.len - 1].y != connections[1].points[connections[1].points.len - 1].y
	assert connections[1].points[connections[1].points.len - 1].y != connections[2].points[connections[2].points.len - 1].y
	assert connections[0].points[1].y == connections[0].points[0].y - 4
	assert connections[1].points[1].y == connections[1].points[0].y
	assert connections[2].points[1].y == connections[2].points[0].y + 4
}

fn test_parallel_anchor_capacity_counts_previously_used_points() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame width="360" height="220" padding="0"><rectangle id="source"/><rectangle id="target"/><connection src="source" dst="target" src-side="right" parallel="3"/><connection src="source" dst="target" src-side="right" parallel="3"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	engine_for_tests().build_plans(doc, 'light') or {
		assert err.msg().contains('only 2 are available')
		return
	}
	assert false, 'expected reused anchor capacity to be rejected'

	too_many_doc := engine_for_tests().parse_document('<vaws version="2"><frame width="360" height="220" padding="0"><rectangle id="source"/><rectangle id="target"/><connection src="source" dst="target" parallel="21"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	engine_for_tests().build_plans(too_many_doc, 'light') or {
		assert err.msg().contains('only 20 are available')
		return
	}
	assert false, 'expected parallel count beyond all anchor points to fail'
}

fn test_explicit_anchor_points_cannot_be_reused() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame width="360" height="220" padding="0"><rectangle id="source"/><rectangle id="target"/><connection src="source" dst="target" src-anchor="right-3"/><connection src="source" dst="target" src-anchor="right-3"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	engine_for_tests().build_plans(doc, 'light') or {
		assert err.msg().contains('assigned to multiple connections')
		return
	}
	assert false, 'expected duplicate anchor point to fail'
}

fn test_anchor_objects_are_invisible_and_connect_to_each_other() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame width="320" height="180" padding="0"><anchor id="source" x="30" y="40" width="40" height="40" points-per-side="6"/><anchor id="target" x="220" y="40" width="40" height="40" points-per-side="6"/><connection src="source" dst="target" kind="route" src-anchor="right-6" dst-anchor="left-6"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].ops.len == 1
	connection := plans[0].ops[0]
	assert connection.kind == 'line'
	assert connection.x == 70
	assert connection.x2 == 220
	assert connection.y == 40 + 40 * 6.0 / 7.0
	assert connection.y2 == 40 + 40 * 6.0 / 7.0
}

fn test_anchor_object_parallel_capacity_uses_its_per_side_count() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame width="320" height="180" padding="0"><anchor id="hub" x="30" y="40" width="40" height="40" points-per-side="2"/><rectangle id="target"/><connection src="hub" dst="target" parallel="9"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	engine_for_tests().build_plans(doc, 'light') or {
		assert err.msg().contains('only 8 are available')
		return
	}
	assert false, 'expected anchor object capacity to be enforced'
}

fn test_frame_debug_mode_marks_used_and_available_anchor_points() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame width="320" height="180" padding="0" debug="true"><anchor id="hub" x="30" y="40" width="60" height="40" points-per-side="3"/><rectangle id="service"/><connection src="hub" dst="service" kind="route" src-anchor="right-3" dst-anchor="left-3"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	debug_boxes := plans[0].ops.filter(it.kind == 'anchor_debug_box')
	debug_points := plans[0].ops.filter(it.kind == 'anchor_debug_point')
	assert debug_boxes.len == 1
	assert debug_boxes[0].label == 'hub (3/side)'
	assert debug_points.len == 32
	assert debug_points.any(it.label == 'hub right-3' && it.style == 'used')
	assert debug_points.any(it.label == 'hub left-1' && it.style == 'free')
}

fn test_render_debug_override_can_force_debug_on_and_off() {
	on_doc := engine_for_tests().parse_document('<vaws version="2"><frame width="240" height="160" padding="0" debug="false"><anchor id="hub" x="30" y="40" width="60" height="40"/><rectangle id="target"/><connection src="hub" dst="target"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	on_plans := engine_for_tests().build_plans_from(request.RenderInput{
		document:       on_doc
		theme:          'light'
		debug:          true
		debug_override: true
	}) or {
		assert false, err.msg()
		return
	}
	assert on_plans[0].ops.any(it.kind == 'anchor_debug_box')

	off_doc := engine_for_tests().parse_document('<vaws version="2"><frame width="240" height="160" padding="0" debug="true"><anchor id="hub" x="30" y="40" width="60" height="40"/><rectangle id="target"/><connection src="hub" dst="target"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	off_plans := engine_for_tests().build_plans_from(request.RenderInput{
		document:       off_doc
		theme:          'light'
		debug_override: true
	}) or {
		assert false, err.msg()
		return
	}
	assert !off_plans[0].ops.any(it.kind == 'anchor_debug_box')
}

fn test_v2_inherits_root_item_size_and_frame_padding() {
	doc := engine_for_tests().parse_document('<vaws version="2" item-size="24"><frame width="200" height="100" class="pa-3"><item id="13" name="lambda" dx="-2" dy="3"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	item := plans[0].ops.filter(it.kind == 'item')[0]
	assert item.x == 24
	assert item.y == 24
	assert item.icon_size == 24
	assert item.offset_x == -2
	assert item.offset_y == 3
}

fn test_explicit_layers_keep_visibility_and_cross_layer_connections() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame id="f" width="360" height="200" padding="0"><layer id="network" z-index="10"><rectangle id="source" width="80" height="60"/></layer><layer id="resources" z-index="20" opacity="0.75"><rectangle id="target" width="80" height="60"/></layer><layer id="traffic" z-index="30" visible="false"><connections><connection id="route" src="source" dst="target"/></connections></layer></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	plan := plans[0]
	assert plan.layers.len == 3
	assert plan.layers[0].id == 'network'
	assert plan.layers[1].id == 'resources'
	assert plan.layers[2].id == 'traffic'
	assert plan.layers[1].opacity == 0.75
	assert !plan.layers[2].visible
	assert plan.ops.any(it.id == 'source' && it.layer_id == 'network')
	assert plan.ops.any(it.id == 'target' && it.layer_id == 'resources')
	assert plan.ops.any(it.kind == 'line' && it.layer_id == 'traffic')
	assert plan.ops.any(it.kind == 'line' && it.layer_id == 'traffic')
}

fn test_explicit_and_implicit_layers_are_normalized_without_changing_layout() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame id="f" width="320" height="180" padding="0"><rectangle id="legacy"/><layer id="named"><rectangle id="layered"/></layer></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	assert doc.semantic.frames[0].layers.len == 2
	assert doc.semantic.frames[0].layers[0].id == 'default'
	assert doc.semantic.frames[0].layers[1].id == 'named'
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	assert plans[0].layers[0].id == 'default'
	assert plans[0].layers[1].id == 'named'
	assert plans[0].ops.any(it.id == 'legacy' && it.layer_id == 'default')
	assert plans[0].ops.any(it.id == 'layered' && it.layer_id == 'named')
}

fn test_element_visibility_does_not_remove_its_layout_operation() {
	doc := engine_for_tests().parse_document('<frame width="200" height="100" padding="0"><rectangle id="hidden" visible="false" opacity="0.4"/><rectangle id="shown"/></frame>') or {
		assert false, err.msg()
		return
	}
	plans := engine_for_tests().build_plans(doc, 'light') or {
		assert false, err.msg()
		return
	}
	hidden := plans[0].ops.filter(it.id == 'hidden')[0]
	shown := plans[0].ops.filter(it.id == 'shown')[0]
	assert !hidden.visible
	assert hidden.opacity == 0.4
	assert hidden.y == 0
	assert shown.y > hidden.y
}

fn engine_for_tests() engine.Engine {
	return engine.init_engine(config.load())
}
