module request

pub struct DiffInput {
pub:
	before_path   string
	after_path    string
	before        string
	after         string
	before_dir    string
	after_dir     string
	output_prefix string
	theme         string
}
