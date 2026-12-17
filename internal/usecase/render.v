module usecase

import internal.config
import internal.repository.pptx as pptx_repository
import internal.repository.svg as svg_repository
import internal.usecase.v1.engine
import internal.entity.request
import internal.entity.response

pub interface RenderUsecase {
	render_svgs_from(input request.RenderInput) ![]response.RenderedSVG
	render_pptx_from(input request.RenderInput) !response.RenderedPPTX
	validate_from(source string, theme string, base_dir string) !
}

struct RENDER_USECASE {
	config config.Configuration
	engine engine.Engine
	svg    svg_repository.SVGRenderer
	pptx   pptx_repository.PPTXRenderer
}

pub fn init_render_usecase(cfg config.Configuration, diagram_engine engine.Engine,
	svg svg_repository.SVGRenderer, pptx_renderer pptx_repository.PPTXRenderer) RenderUsecase {
	return RENDER_USECASE{
		config: cfg
		engine: diagram_engine
		svg:    svg
		pptx:   pptx_renderer
	}
}

pub fn (rcvr RENDER_USECASE) render_svgs_from(input request.RenderInput) ![]response.RenderedSVG {
	logger := rcvr.config.logger()
	logger.debug('IURRSF0001', 'theme=${input.theme} combined=${input.combine_frames}')
	document := rcvr.engine.parse_document(input.source)!
	plans := rcvr.engine.build_plans_from(request.RenderInput{
		document:       document
		theme:          input.theme
		base_dir:       input.base_dir
		debug:          input.debug
		debug_override: input.debug_override
		paper_size:     input.paper_size
		orientation:    input.orientation
		width:          input.width
		height:         input.height
	})!
	if input.combine_frames {
		logger.debug('IURRSF0002', 'combining ${plans.len} frame(s)')
		combined := rcvr.engine.combine_plans(plans)!
		artifacts := [
			response.RenderedSVG{
				content: rcvr.svg.render_svg(combined)!.xml
			},
		]
		logger.debug('IURRSF0003', 'combined ${plans.len} frame(s)')
		return artifacts
	}
	mut artifacts := []response.RenderedSVG{}
	for plan in plans {
		logger.debug('IURRSF0004', plan.id)
		artifacts << response.RenderedSVG{
			frame_id: plan.id
			content:  rcvr.svg.render_svg(plan)!.xml
		}
	}
	logger.debug('IURRSF0005', '${artifacts.len} frame(s)')
	return artifacts
}

pub fn (rcvr RENDER_USECASE) render_pptx_from(input request.RenderInput) !response.RenderedPPTX {
	logger := rcvr.config.logger()
	logger.debug('IURPF0001', 'theme=${input.theme}')
	if input.combine_frames {
		return error('--combine-frames is only supported with --format svg')
	}
	document := rcvr.engine.parse_document(input.source)!
	plans := rcvr.engine.build_plans_from(request.RenderInput{
		document:       document
		theme:          input.theme
		base_dir:       input.base_dir
		debug:          input.debug
		debug_override: input.debug_override
		paper_size:     input.paper_size
		orientation:    input.orientation
		width:          input.width
		height:         input.height
	})!
	logger.debug('IURPF0002', 'slides=${plans.len}')
	return response.RenderedPPTX{
		content: rcvr.pptx.render_pptx(plans)!
	}
}

pub fn (rcvr RENDER_USECASE) validate_from(source string, theme string, base_dir string) ! {
	logger := rcvr.config.logger()
	logger.debug('IURVF0001', 'theme=${theme}')
	document := rcvr.engine.parse_document(source)!
	rcvr.engine.build_plans_from(request.RenderInput{
		document: document
		theme:    theme
		base_dir: base_dir
	})!
	logger.debug('IURVF0002')
}
