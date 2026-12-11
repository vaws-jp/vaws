module internal_tests

import internal.global

fn test_error_diagnostic_has_stable_code() {
	d := global.error('invalid input')
	assert d.code == 'VAWS-ERROR'
	assert d.severity == 'error'
	assert d.message == 'invalid input'
}
