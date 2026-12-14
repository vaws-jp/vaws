module internal_tests

import internal.usecase
import internal.config
import internal.repository.svg as svg_repository
import internal.usecase.v1.engine
import internal.entity.request

fn test_diff_marks_removed_and_added_elements() {
	before := '<frame width="640" height="360"><rectangle id="old" title="Old"/></frame>'
	after := '<frame width="640" height="360"><rectangle id="new" title="New"/></frame>'
	cfg := config.load()
	diff := usecase.init_diff_usecase(cfg, engine.init_engine(cfg),
		svg_repository.init_svg_renderer(cfg))
	result := diff.diff_svg_from(request.DiffInput{
		before: before
		after:  after
		theme:  'light'
	}) or {
		assert false, err.msg()
		return
	}
	assert result.removed_svg.contains('#FEE4E2')
	assert result.removed_svg.contains('Old')
	assert result.added_svg.contains('#D1FADF')
	assert result.added_svg.contains('New')
}
