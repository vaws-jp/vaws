module internal_tests

import internal.config
import internal.usecase.v1.engine

fn test_parse_vaws_xml_document() {
	doc := engine_for_tests().parse_document('<vaws version="1"><frames><frame id="overview" /></frames></vaws>') or {
		assert false, err.msg()
		return
	}
	assert !doc.legacy_root
	assert doc.root.tag == 'vaws'
}

fn test_parse_v2_with_leading_comment() {
	doc := engine_for_tests().parse_document('<!-- V2 omits V1 bend hints such as <bend>. -->\n<xaligo version="2"><frames><frame id="v2" /></frames></xaligo>') or {
		assert false, err.msg()
		return
	}
	assert !doc.legacy_root
	assert doc.root.tag == 'xaligo'
	assert doc.root.attr('version') == '2'
}

fn test_reject_unsupported_version() {
	engine_for_tests().parse_document('<vaws version="9"><frames/></vaws>') or {
		assert err.msg().contains('supports XML language versions 1 and 2')
		return
	}
	assert false, 'expected unsupported version to fail'
}

fn test_reject_v2_on_legacy_root() {
	engine_for_tests().parse_document('<frame version="2"><rectangle id="api"/></frame>') or {
		assert err.msg().contains('version 2 requires a <vaws> or <xaligo> root')
		return
	}
	assert false, 'expected V2 to require a canonical root'
}

fn engine_for_tests() engine.Engine {
	return engine.init_engine(config.load())
}
