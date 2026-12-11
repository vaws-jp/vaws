module controller

import strings

fn frame_output_path(output_path string, frame_id string, index int) string {
	stem := if output_path.ends_with('.svg') {
		output_path[..output_path.len - 4]
	} else {
		output_path
	}
	suffix := frame_id.to_lower_ascii()
	mut safe_suffix := strings.new_builder(suffix.len)
	mut last_was_dash := false
	for byte in suffix.bytes() {
		if (byte >= 97 && byte <= 122) || (byte >= 48 && byte <= 57) {
			safe_suffix.write_u8(byte)
			last_was_dash = false
		} else if !last_was_dash {
			safe_suffix.write_u8(`-`)
			last_was_dash = true
		}
	}
	mut safe := safe_suffix.str()
	if safe.ends_with('-') {
		safe = safe[..safe.len - 1]
	}
	if safe == '' {
		safe = '${index + 1}'
	}
	return '${stem}-${safe}.svg'
}
