module internal_tests

import internal.usecase

fn test_diff_marks_removed_and_added_elements() {
	before := '<frame width="640" height="360"><rectangle id="old" title="Old"/></frame>'
	after := '<frame width="640" height="360"><rectangle id="new" title="New"/></frame>'
	result := usecase.diff_svg(before, after, 'light') or {
		assert false, err.msg()
		return
	}
	assert result.removed_svg.contains('#FEE4E2')
	assert result.removed_svg.contains('Old')
	assert result.added_svg.contains('#D1FADF')
	assert result.added_svg.contains('New')
}
