module internal_tests

import internal.config
import internal.entity
import internal.usecase.v1.engine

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

fn test_vertical_group_spacing_keeps_the_next_tag_outside_previous_group() {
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
	tag_height := config.default_item_size
	first_group_bottom := groups[0].y + groups[0].height
	second_tag_top := groups[1].y - tag_height / 2
	assert second_tag_top - first_group_bottom == 8
}

fn test_nested_group_padding_separates_header_tabs() {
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
	parent_header_bottom := groups[0].y + config.default_item_size / 2
	child_header_top := groups[1].y - config.default_item_size / 2
	assert child_header_top - parent_header_bottom == 6
}

fn test_vertical_layout_preserves_group_gap_through_row_and_col_wrappers() {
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
	next_tag_top := groups[1].y - config.default_item_size / 2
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
	plans := engine_for_tests().build_plans_from(entity.RenderRequest{
		document: doc
		theme:    'light'
		base_dir: 'docs/src/examples/samples'
	}) or {
		assert false, err.msg()
		return
	}
	assert plans[0].ops.len > 0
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

fn engine_for_tests() engine.Engine {
	return engine.init_engine(config.load())
}
