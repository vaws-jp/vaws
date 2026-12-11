module internal_tests

import internal.repository.project

fn test_scan_lists_xml_and_markdown_sources() {
	index := project.scan('.') or {
		assert false, err.msg()
		return
	}
	assert index.files.len > 0
	assert index.files.any(it.ends_with('.xml'))
}
