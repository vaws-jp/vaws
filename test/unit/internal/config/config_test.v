module internal_tests

import internal.config

fn test_default_config_points_to_vaws_assets() {
	cfg := config.load()
	assert cfg.assets_dir == 'etc/vaws'
	assert cfg.default_theme == 'light'
}
