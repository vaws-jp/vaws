module engine

import internal.config
import internal.entity

pub interface Engine {
	parse_document(source string) !entity.Document
	build_plans(document entity.Document, theme string) ![]entity.Plan
	build_plans_from(document entity.Document, theme string, base_dir string) ![]entity.Plan
	combine_plans(plans []entity.Plan) !entity.Plan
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

pub fn (rcvr V1_ENGINE) parse_document(source string) !entity.Document {
	return parse_document_with_logger(source, rcvr.config.logger())
}

pub fn (rcvr V1_ENGINE) build_plans(document entity.Document, theme string) ![]entity.Plan {
	return build_plans_from_config(document, theme, '', rcvr.config)
}

pub fn (rcvr V1_ENGINE) build_plans_from(document entity.Document, theme string,
	base_dir string) ![]entity.Plan {
	return build_plans_from_config(document, theme, base_dir, rcvr.config)
}

pub fn (rcvr V1_ENGINE) combine_plans(plans []entity.Plan) !entity.Plan {
	return combine_plans_with_logger(plans, rcvr.config.logger())
}
