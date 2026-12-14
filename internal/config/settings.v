module config

import toml
import os

const settings_data = $embed_file('../../etc/vaws/vaws.toml')
const settings_path = 'etc/vaws/vaws.toml'

pub struct Settings {
pub:
	default_assets_dir                        string
	default_theme_name                        string
	default_init_directory                    string
	default_output_format                     string
	pptx_output_format                        string
	default_render_output_path                string
	default_render_pptx_output_path           string
	default_markdown_output_path              string
	default_markdown_output_suffix            string
	default_diff_output_prefix                string
	default_frame_width                       f64
	default_frame_height                      f64
	default_frame_padding                     f64
	default_frame_spacing                     f64
	default_layout_gap                        f64
	default_item_size                         f64
	default_child_weight                      f64
	default_container_padding                 f64
	default_group_padding                     f64
	default_table_row_height                  f64
	default_table_font_size                   f64
	default_table_header_font_size            f64
	default_shape_font_size                   f64
	default_shape_radius                      f64
	default_group_font_size                   f64
	default_item_font_size                    f64
	default_svg_font_size                     f64
	default_group_icon_label_space            f64
	default_group_label_space                 f64
	default_item_label_width                  f64
	default_item_label_char_width             f64
	default_item_label_line_height            f64
	default_route_label_height                f64
	frame_metadata_tag_inset                  f64
	frame_metadata_tag_height                 f64
	frame_metadata_clearance                  f64
	default_connection_grid                   f64
	default_arrowhead_size                    string
	default_connection_stroke_width           f64
	default_line_stroke_width                 f64
	default_connection_label_font_size        f64
	default_port_size                         f64
	default_labeled_port_width_horizontal     f64
	default_labeled_port_width_vertical       f64
	default_labeled_port_height               f64
	default_port_font_size                    f64
	default_port_anchor                       f64
	default_route_clearance                   f64
	default_parallel_connection_offset        f64
	default_connection_anchor_points_per_side int
	default_icon_render_size                  f64
	default_item_grid_minimum_cell_width      f64
	default_item_grid_minimum_cell_scale      f64
	default_item_grid_single_row_extra_height f64
	default_item_grid_minimum_row_height      f64
	default_item_grid_row_height_scale        f64
	max_route_grid_size                       int
	max_route_nodes                           int
	max_diagram_nesting_depth                 int
	max_dimension                             f64
}

fn load_settings() Settings {
	source := if os.is_file(settings_path) {
		os.read_file(settings_path) or { panic('unable to read ${settings_path}: ${err.msg()}') }
	} else {
		settings_data.to_string()
	}
	return toml.decode[Settings](source) or {
		panic('unable to load etc/vaws/vaws.toml: ${err.msg()}')
	}
}
