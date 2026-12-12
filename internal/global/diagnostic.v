module global

import internal.entity.response

pub fn error(message string) response.Diagnostic {
	return response.Diagnostic{
		code:     'VAWS-ERROR'
		severity: 'error'
		message:  message
	}
}
