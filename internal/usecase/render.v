module usecase

import internal.config
import internal.entity
import internal.repository
import internal.usecase.v1.engine

pub interface RenderUsecase {
	render_svgs_from(request entity.RenderRequest) ![]entity.RenderedSVG
	validate_from(source string, theme string, base_dir string) !
}

struct RENDER_USECASE {
	config config.Configuration
	engine engine.Engine
	svg    repository.SVGRenderer
}

pub fn init_render_usecase(cfg config.Configuration, diagram_engine engine.Engine,
	svg repository.SVGRenderer) RenderUsecase {
	return RENDER_USECASE{
		config: cfg
		engine: diagram_engine
		svg:    svg
	}
}

pub fn (rcvr RENDER_USECASE) render_svgs_from(request entity.RenderRequest) ![]entity.RenderedSVG {
	logger := rcvr.config.logger()
	logger.debug('IURRSF0001', 'theme=${request.theme} combined=${request.combine_frames}')
	document := rcvr.engine.parse_document(request.source)!
	plans := rcvr.engine.build_plans_from(entity.RenderRequest{
		document: document
		theme:    request.theme
		base_dir: request.base_dir
	})!
	if request.combine_frames {
		logger.debug('IURRSF0002', 'combining ${plans.len} frame(s)')
		combined := rcvr.engine.combine_plans(plans)!
		artifacts := [
			entity.RenderedSVG{
				content: rcvr.svg.render_svg(combined)!
			},
		]
		logger.debug('IURRSF0003', 'combined ${plans.len} frame(s)')
		return artifacts
	}
	mut artifacts := []entity.RenderedSVG{}
	for plan in plans {
		logger.debug('IURRSF0004', plan.id)
		artifacts << entity.RenderedSVG{
			frame_id: plan.id
			content:  rcvr.svg.render_svg(plan)!
		}
	}
	logger.debug('IURRSF0005', '${artifacts.len} frame(s)')
	return artifacts
}

pub fn (rcvr RENDER_USECASE) validate_from(source string, theme string, base_dir string) ! {
	logger := rcvr.config.logger()
	logger.debug('IURVF0001', 'theme=${theme}')
	document := rcvr.engine.parse_document(source)!
	rcvr.engine.build_plans_from(entity.RenderRequest{
		document: document
		theme:    theme
		base_dir: base_dir
	})!
	logger.debug('IURVF0002')
}
