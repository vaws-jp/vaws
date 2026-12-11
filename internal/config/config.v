module config

pub struct Config {
pub:
	assets_dir    string = default_assets_dir
	default_theme string = default_theme_name
}

pub fn load() Config {
	return Config{}
}
