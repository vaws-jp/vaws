module internal_tests

import internal.usecase
import internal.config
import internal.repository.pptx as pptx_repository
import internal.repository.svg as svg_repository
import internal.usecase.v1.engine
import internal.entity.request

fn test_markdown_fenced_xml_renders_to_sidecar() {
	source := '# diagram\n\n```xml\n<frame width="200" height="120"><rectangle id="api" title="API"/></frame>\n```\n'
	cfg := config.load()
	renderer := usecase.init_render_usecase(cfg, engine.init_engine(cfg),
		svg_repository.init_svg_renderer(cfg), pptx_repository.init_pptx_renderer(cfg))
	markdown := usecase.init_markdown_usecase(cfg, renderer)
	result := markdown.render_markdown_from(request.MarkdownInput{
		source: source
		prefix: 'guide'
		theme:  'light'
	}) or {
		assert false, err.msg()
		return
	}
	assert result.names == ['guide-diagram-1.svg']
	assert result.svgs[0].contains('<svg ')
	assert result.content.contains('![vaws diagram](guide-diagram-1.svg)')
}
