module integration_tests

import os
import internal.config
import internal.repository
import internal.usecase
import internal.usecase.v1.engine
import internal.entity.request

fn test_upstream_v2_fixture_renders_with_shared_engine() {
	fixture_path := 'test/integration/fixtures/complex-hybrid-architecture-v2.xml'
	source := os.read_file(fixture_path) or {
		assert false, err.msg()
		return
	}
	cfg := config.load()
	renderer := usecase.init_render_usecase(cfg, engine.init_engine(cfg), repository.init_svg_renderer(cfg))
	rendered := renderer.render_svgs_from(request.RenderInput{
		source:   source
		theme:    'light'
		base_dir: os.dir(fixture_path)
	}) or {
		assert false, err.msg()
		return
	}
	assert rendered.len == 1
	svg := rendered[0].content
	assert svg.contains('<svg ')
	assert svg.contains('<polyline ')
	assert svg.contains('stroke-dasharray="2 4"')
	assert svg.contains('marker-end="url(#vaws-arrow)"')
	assert svg.contains('network_u')
	assert svg.contains('L01')
	assert svg.contains('L36')
}
