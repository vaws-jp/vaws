module internal_tests

import internal.usecase

fn test_markdown_fenced_xml_renders_to_sidecar() {
	source := '# diagram\n\n```xml\n<frame width="200" height="120"><rectangle id="api" title="API"/></frame>\n```\n'
	result := usecase.render_markdown(source, 'guide', 'light') or {
		assert false, err.msg()
		return
	}
	assert result.names == ['guide-diagram-1.svg']
	assert result.svgs[0].contains('<svg ')
	assert result.content.contains('![vaws diagram](guide-diagram-1.svg)')
}
