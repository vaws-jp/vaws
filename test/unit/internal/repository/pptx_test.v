module internal_tests

import internal.config
import internal.repository
import internal.entity.model.pptx
import internal.entity.model.svg

fn test_pptx_output_is_an_opc_package_with_one_slide_per_frame() {
	renderer := repository.init_pptx_renderer(config.load())
	presentation := pptx.Presentation{
		slides: [
			pptx.Slide{
				image: pptx.Image{
					frame_id: 'overview'
					document: svg.Document{
						xml: '<svg xmlns="http://www.w3.org/2000/svg" width="960" height="540"/>'
					}
					width:    960
					height:   540
				}
			},
			pptx.Slide{
				image: pptx.Image{
					frame_id: 'detail'
					document: svg.Document{
						xml: '<svg xmlns="http://www.w3.org/2000/svg" width="640" height="480"/>'
					}
					width:    640
					height:   480
				}
			},
		]
	}
	content := renderer.render_pptx(presentation) or {
		assert false, err.msg()
		return
	}
	assert content.len > 0
	assert content[0] == 0x50
	assert content[1] == 0x4b
	archive_text := content.bytestr()
	assert archive_text.contains('[Content_Types].xml')
	assert archive_text.contains('ppt/presentation.xml')
	assert archive_text.contains('ppt/slides/slide2.xml')
	assert archive_text.contains('ppt/media/diagram1.svg')
	assert archive_text.contains('ppt/media/diagram2.svg')
	assert archive_text.contains('ppt/media/preview1.png')
	assert archive_text.contains('ppt/media/preview2.png')
	assert archive_text.contains('<p:sldId id="256" r:id="rId2"/>')
	assert archive_text.contains('<p:sldId id="257" r:id="rId3"/>')
	assert archive_text.contains('image/svg+xml')
	assert archive_text.contains('overview')
	assert archive_text.contains('detail')
}

fn test_pptx_renderer_rejects_empty_presentations() {
	renderer := repository.init_pptx_renderer(config.load())
	renderer.render_pptx(pptx.Presentation{}) or {
		assert err.msg() == 'PPTX presentation must contain at least one slide'
		return
	}
	assert false, 'expected an empty presentation to fail'
}
