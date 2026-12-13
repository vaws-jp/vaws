module internal_tests

import internal.config
import internal.usecase.v1.engine
import internal.entity.model.ast

fn test_parse_vaws_xml_document() {
	doc := engine_for_tests().parse_document('<vaws version="1"><frames><frame id="overview" /></frames></vaws>') or {
		assert false, err.msg()
		return
	}
	assert doc.syntax.tag == 'vaws'
}

fn test_parse_v2_with_leading_comment() {
	doc := engine_for_tests().parse_document('<!-- V2 omits V1 bend hints such as <bend>. -->\n<vaws version="2"><frames><frame id="v2" /></frames></vaws>') or {
		assert false, err.msg()
		return
	}
	assert doc.syntax.tag == 'vaws'
	assert doc.syntax.attr('version') == '2'
}

fn test_reject_unsupported_version() {
	engine_for_tests().parse_document('<vaws version="9"><frames/></vaws>') or {
		assert err.msg().contains('supports XML language versions 1 and 2')
		return
	}
	assert false, 'expected unsupported version to fail'
}

fn test_reject_v2_on_frame_root() {
	engine_for_tests().parse_document('<frame version="2"><rectangle id="api"/></frame>') or {
		assert err.msg().contains('version 2 requires a <vaws> root')
		return
	}
	assert false, 'expected V2 to require a canonical root'
}

fn test_parser_builds_typed_frame_layer_and_element_ast() {
	doc := engine_for_tests().parse_document('<vaws version="2"><data/><frame id="f" width="320" height="180"><layer id="resources" z-index="20" opacity="0.8" layout="horizontal"><item id="api" catalog="lambda"/><rectangle id="box" title="Box"/></layer></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	assert doc.semantic.version == .v2
	assert doc.semantic.frames.len == 1
	assert doc.semantic.frames[0].layers.len == 1
	layer := doc.semantic.frames[0].layers[0]
	assert layer.id == 'resources'
	assert layer.z_index == 20
	assert layer.opacity == 0.8
	assert layer.children.len == 2
	element := layer.children[0]
	match element {
		ast.Item {
			assert element.catalog_id == 'lambda'
		}
		else {
			assert false, 'expected an Item AST node'
		}
	}
	element2 := layer.children[1]
	match element2 {
		ast.Shape {
			assert element2.kind == .rectangle
		}
		else {
			assert false, 'expected a Shape AST node'
		}
	}
}

fn test_legacy_frame_is_normalized_to_default_layer() {
	doc := engine_for_tests().parse_document('<frame id="f"><rectangle id="a"/></frame>') or {
		assert false, err.msg()
		return
	}
	assert doc.semantic.frames.len == 1
	assert doc.semantic.frames[0].layers.len == 1
	assert doc.semantic.frames[0].layers[0].id == 'default'
	assert doc.semantic.frames[0].layers[0].children.len == 1
}

fn test_stack_wrapper_normalizes_to_its_group_and_preserves_group_id() {
	doc := engine_for_tests().parse_document('<frame id="main"><stack><aws-cloud id="cloud" title="Cloud"><rectangle id="api"/></aws-cloud></stack><rectangle id="db"/><connection src="cloud" dst="db"/></frame>') or {
		assert false, err.msg()
		return
	}
	assert doc.syntax.children[0].tag == 'aws-cloud'
	assert doc.syntax.children[0].stacked
	assert doc.syntax.children[0].attr('id') == 'cloud'
	match doc.semantic.frames[0].layers[0].children[0] {
		ast.Container {
			assert doc.semantic.frames[0].layers[0].children[0].id == 'cloud'
			assert doc.semantic.frames[0].layers[0].children[0].stacked
		}
		else {
			assert false, 'expected the wrapped group to remain a Container'
		}
	}
}

fn test_stack_wrapper_requires_one_group_and_no_attributes() {
	engine_for_tests().parse_document('<frame><stack><rectangle id="box"/></stack></frame>') or {
		assert err.msg().contains('<stack> requires exactly one group')
		return
	}
	assert false, 'expected stack to reject a non-group child'

	engine_for_tests().parse_document('<frame><stack id="stack"><aws-cloud id="cloud"/></stack></frame>') or {
		assert err.msg().contains('set attributes on the group inside <stack>')
		return
	}
	assert false, 'expected stack wrapper attributes to be rejected'
}

fn test_connection_endpoint_children_keep_independent_anchors() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame id="main"><rectangle id="web"/><rectangle id="api"/><connection><src anchor="right-2">web</src><dst side="left" anchor="4" ref="api"/></connection></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	connection := doc.syntax.children[0].children[2]
	assert connection.attr('src') == 'web'
	assert connection.attr('dst') == 'api'
	assert connection.attr('src-anchor') == 'right-2'
	assert connection.attr('dst-side') == 'left'
	assert connection.attr('dst-anchor') == '4'

	typed_connection := doc.semantic.frames[0].layers[0].connections[0]
	assert typed_connection.source.element_id == 'web'
	assert typed_connection.source.anchor == .right
	assert typed_connection.source.anchor_ratio == 0.3
	assert typed_connection.target.element_id == 'api'
	assert typed_connection.target.anchor == .left
	assert typed_connection.target.anchor_ratio == 0.7
}

fn test_connection_endpoint_children_reject_ambiguous_values() {
	engine_for_tests().parse_document('<frame><connection src="web" dst="api"><src>other</src></connection></frame>') or {
		assert err.msg().contains('either the src attribute or <src> child')
		return
	}
	assert false, 'expected duplicate source syntax to fail'

	engine_for_tests().parse_document('<frame><connection><src id="web" ref="api"/><dst>db</dst></connection></frame>') or {
		assert err.msg().contains('only one of id, ref, name, or target')
		return
	}
	assert false, 'expected ambiguous endpoint references to fail'
}

fn test_parallel_connection_attribute_is_typed_and_validated() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame><rectangle id="source"/><rectangle id="target"/><connection src="source" dst="target" parallel="3"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	assert doc.semantic.frames[0].layers[0].connections[0].parallel == 3

	engine_for_tests().parse_document('<frame><connection src="source" dst="target" parallel="0"/></frame>') or {
		assert err.msg().contains('parallel must be a positive integer')
		return
	}
	assert false, 'expected non-positive parallel count to fail'

	engine_for_tests().parse_document('<frame><connection src="source" dst="target" parallel="sometimes"/></frame>') or {
		assert err.msg().contains('parallel must be an integer')
		return
	}
	assert false, 'expected invalid parallel value to fail'
}

fn test_anchor_object_is_typed_without_becoming_a_visual_element() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame id="main"><anchor id="hub" x="30" y="40" width="60" height="50" points-per-side="8"/><connection src="hub" dst="hub" kind="route"/></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	anchors := doc.semantic.frames[0].layers[0].anchors
	assert anchors.len == 1
	assert anchors[0].id == 'hub'
	assert anchors[0].bounds.x == 30
	assert anchors[0].bounds.y == 40
	assert anchors[0].bounds.width == 60
	assert anchors[0].bounds.height == 50
	assert anchors[0].points_per_side == 8
}

fn test_raw_node_segments_preserve_interleaved_text_and_cdata_order() {
	doc := engine_for_tests().parse_document('<frame><table>alpha<![CDATA[beta]]><row><cell>gamma</cell></row>delta</table></frame>') or {
		assert false, err.msg()
		return
	}
	table := doc.syntax.children[0]
	assert table.text == 'alphabetadelta'
	assert table.segments.len == 4
	assert table.segments[0].kind == .text
	assert table.segments[1].kind == .cdata
	assert table.segments[2].kind == .element
	assert table.segments[2].child_index == 0
	assert table.segments[3].kind == .text
}

fn test_duplicate_element_ids_across_layers_are_rejected() {
	engine_for_tests().parse_document('<vaws version="2"><frame><layer id="a"><rectangle id="shared"/></layer><layer id="b"><item id="shared" catalog="lambda"/></layer></frame></vaws>') or {
		assert err.msg().contains('duplicate element id `shared`')
		return
	}
	assert false, 'expected duplicate element IDs across layers to fail'
}

fn test_layer_opacity_is_validated_during_semantic_analysis() {
	engine_for_tests().parse_document('<vaws version="2"><frame><layer id="hidden" opacity="1.1"/></frame></vaws>') or {
		assert err.msg().contains('opacity must be between 0 and 1')
		return
	}
	assert false, 'expected invalid opacity to fail'
}

fn test_dimension_ast_distinguishes_zero_from_unspecified() {
	doc := engine_for_tests().parse_document('<frame><rectangle id="zero" x="0" y="0" width="0" height="0"/><rectangle id="auto"/></frame>') or {
		assert false, err.msg()
		return
	}
	zero := doc.semantic.frames[0].layers[0].children[0]
	auto := doc.semantic.frames[0].layers[0].children[1]
	match zero {
		ast.Shape {
			assert zero.position != none
			assert zero.size.width.unit == .px
			assert zero.size.width.value == 0
		}
		else {
			assert false, 'expected the zero-sized element to be a Shape'
		}
	}
	match auto {
		ast.Shape {
			assert auto.position == none
			assert auto.size.width.unit == .auto
		}
		else {
			assert false, 'expected the automatic-sized element to be a Shape'
		}
	}
}

fn test_shape_ports_are_typed_and_participate_in_frame_identity_validation() {
	doc := engine_for_tests().parse_document('<vaws version="2"><frame><layer id="a"><rectangle id="box"><port id="output" side="right"/></rectangle></layer><layer id="b"><rectangle id="other"><port id="input" side="left"/></rectangle></layer></frame></vaws>') or {
		assert false, err.msg()
		return
	}
	shape := doc.semantic.frames[0].layers[0].children[0]
	match shape {
		ast.Shape {
			assert shape.ports.len == 1
			assert shape.ports[0].id == 'output'
			assert shape.ports[0].anchor == .right
		}
		else {
			assert false, 'expected a Shape containing a typed Port'
		}
	}
	engine_for_tests().parse_document('<vaws version="2"><frame><layer id="a"><rectangle id="one"><port id="duplicate"/></rectangle></layer><layer id="b"><rectangle id="two"><port id="duplicate"/></rectangle></layer></frame></vaws>') or {
		assert err.msg().contains('duplicate element id `duplicate`')
		return
	}
	assert false, 'expected duplicate port IDs across layers to fail'
}

fn test_non_finite_layer_opacity_is_rejected() {
	engine_for_tests().parse_document('<vaws version="2"><frame><layer id="bad" opacity="nan"/></frame></vaws>') or {
		assert err.msg().contains('must be finite')
		return
	}
	assert false, 'expected NaN opacity to fail'
}

fn test_nested_layers_and_invalid_table_spans_are_rejected() {
	engine_for_tests().parse_document('<vaws version="2"><frame><layer id="outer"><container><layer id="inner"/></container></layer></frame></vaws>') or {
		assert err.msg().contains('nested <layer> elements are not supported')
		return
	}
	assert false, 'expected nested layers to fail'

	engine_for_tests().parse_document('<frame><table><header><cell rowspan="0">Name</cell></header></table></frame>') or {
		assert err.msg().contains('rowspan and colspan must be greater than zero')
		return
	}
	assert false, 'expected invalid table spans to fail'
}

fn engine_for_tests() engine.Engine {
	return engine.init_engine(config.load())
}
