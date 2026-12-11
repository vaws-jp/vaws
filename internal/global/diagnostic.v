module global

import internal.entity

pub fn error(message string) entity.Diagnostic {
	return entity.Diagnostic{
		code:     'VAWS-ERROR'
		severity: 'error'
		message:  message
	}
}
