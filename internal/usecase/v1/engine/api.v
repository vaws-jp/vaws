module engine

import internal.config
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

pub interface Engine {
	parse_document(source string) !ast.ParsedDocument
	build_plans(document ast.ParsedDocument, theme string) ![]common.Plan
	build_plans_from(input request.RenderInput) ![]common.Plan
	combine_plans(plans []common.Plan) !common.Plan
}

struct V1_ENGINE {
pub:
	config config.Configuration
}

pub fn init_engine(cfg config.Configuration) Engine {
	return V1_ENGINE{
		config: cfg
	}
}

pub fn (rcvr V1_ENGINE) parse_document(source string) !ast.ParsedDocument {
	return parse_document_with_logger(source, rcvr.config.logger(), rcvr.config.settings())
}

pub fn (rcvr V1_ENGINE) build_plans(document ast.ParsedDocument, theme string) ![]common.Plan {
	return rcvr.build_plans_from_config(request.RenderInput{
		document: document
		theme:    theme
	})
}

pub fn (rcvr V1_ENGINE) build_plans_from(input request.RenderInput) ![]common.Plan {
	return rcvr.build_plans_from_config(input)
}

pub fn (rcvr V1_ENGINE) combine_plans(plans []common.Plan) !common.Plan {
	return combine_plans_with_logger(plans, rcvr.config.logger(), rcvr.config.settings())
}
