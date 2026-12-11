module internal_tests

import internal.config

fn test_default_config_points_to_vaws_assets() {
	cfg := config.load()
	assert cfg.assets_directory() == 'etc/vaws'
	assert cfg.theme_name() == 'light'
	cfg.logger().debug('CMM0001', 'logger is initialized with config')
}
