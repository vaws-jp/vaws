module usecase

import internal.entity
import internal.repository
import internal.usecase.v1.engine

pub fn render_svgs(source string, combine_frames bool, theme string) ![]entity.RenderedSVG {
	return render_svgs_from(source, combine_frames, theme, '')
}

pub fn render_svgs_from(source string, combine_frames bool, theme string, base_dir string) ![]entity.RenderedSVG {
	document := engine.parse_document(source)!
	plans := engine.build_plans_from(document, theme, base_dir)!
	if combine_frames {
		combined := engine.combine_plans(plans)!
		return [
			entity.RenderedSVG{
				content: repository.render_svg(combined)!
			},
		]
	}
	mut artifacts := []entity.RenderedSVG{}
	for plan in plans {
		artifacts << entity.RenderedSVG{
			frame_id: plan.id
			content:  repository.render_svg(plan)!
		}
	}
	return artifacts
}

pub fn validate(source string, theme string) ! {
	validate_from(source, theme, '')!
}

pub fn validate_from(source string, theme string, base_dir string) ! {
	document := engine.parse_document(source)!
	engine.build_plans_from(document, theme, base_dir)!
}
