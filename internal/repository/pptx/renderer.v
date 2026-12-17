module pptx

import internal.config
import encoding.base64
import encoding.xml
import math
import strings
import internal.entity.model.common as diagram_model
import internal.entity.model.pptx as pptx_model

const pptx_slide_width_emu = u32(12192000)
const pptx_slide_height_emu = u32(6858000)
const pptx_emu_per_svg_pixel = 9525.0
const pptx_fallback_png_base64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/WioAAAAASUVORK5CYII='

pub interface PPTXRenderer {
	render_pptx(plans []diagram_model.Plan) ![]u8
}

struct PPTX_RENDERER {
	config config.Configuration
}

pub fn init_pptx_renderer(cfg config.Configuration) PPTXRenderer {
	return PPTX_RENDERER{
		config: cfg
	}
}

pub fn (rcvr PPTX_RENDERER) render_pptx(plans []diagram_model.Plan) ![]u8 {
	logger := rcvr.config.logger()
	if plans.len == 0 {
		logger.error('IRPRRP0001', 'slide count is zero')
		return error('PPTX presentation must contain at least one slide')
	}
	settings := rcvr.config.settings()
	presentation := presentation_from_plans(plans, settings)!
	package := build_pptx_package(presentation, settings)!
	logger.debug('IRPRRP0002', 'slides=${plans.len} parts=${package.parts.len}')
	return zip_package(package)
}

fn build_pptx_package(presentation pptx_model.Presentation, settings config.Settings) !pptx_model.Package {
	mut package := pptx_model.Package{
		parts: []pptx_model.PackagePart{cap: 9 + presentation.slides.len * 4}
	}
	add_package_part(mut package, '[Content_Types].xml', content_types_xml(presentation.slides.len))
	add_package_part(mut package, '_rels/.rels', root_relationships_xml())
	add_package_part(mut package, 'ppt/presentation.xml', presentation_xml(presentation))
	add_package_part(mut package, 'ppt/_rels/presentation.xml.rels',
		presentation_relationships_xml(presentation.slides.len))
	add_package_part(mut package, 'ppt/slideMasters/slideMaster1.xml', slide_master_xml())
	add_package_part(mut package, 'ppt/slideMasters/_rels/slideMaster1.xml.rels',
		slide_master_relationships_xml())
	add_package_part(mut package, 'ppt/slideLayouts/slideLayout1.xml', slide_layout_xml())
	add_package_part(mut package, 'ppt/slideLayouts/_rels/slideLayout1.xml.rels',
		slide_layout_relationships_xml())
	add_package_part(mut package, 'ppt/theme/theme1.xml', theme_xml())
	fallback_png := base64.decode_strict(pptx_fallback_png_base64)!
	for index, slide in presentation.slides {
		slide_number := index + 1
		add_package_part(mut package, 'ppt/slides/slide${slide_number}.xml',
			slide_xml(slide, settings))
		add_package_part(mut package, 'ppt/slides/_rels/slide${slide_number}.xml.rels',
			slide_relationships_xml(slide, slide_number))
		mut picture_index := 0
		for shape in slide.shapes {
			if shape.image_svg == '' {
				continue
			}
			picture_index++
			add_package_binary_part(mut package,
				'ppt/media/preview${slide_number}_${picture_index}.png', fallback_png)
			add_package_part(mut package,
				'ppt/media/icon${slide_number}_${picture_index}.svg', shape.image_svg)
		}
	}
	return package
}

fn add_package_part(mut package pptx_model.Package, path string, content string) {
	package.parts << pptx_model.PackagePart{
		path:    path
		content: content.bytes()
	}
}

fn add_package_binary_part(mut package pptx_model.Package, path string, content []u8) {
	package.parts << pptx_model.PackagePart{
		path:    path
		content: content
	}
}

fn content_types_xml(slide_count int) string {
	mut out := strings.new_builder(1024)
	out.write_string('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
	out.write_string('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">')
	out.write_string('<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>')
	out.write_string('<Default Extension="xml" ContentType="application/xml"/>')
	out.write_string('<Default Extension="png" ContentType="image/png"/>')
	out.write_string('<Default Extension="svg" ContentType="image/svg+xml"/>')
	out.write_string('<Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>')
	out.write_string('<Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>')
	out.write_string('<Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>')
	out.write_string('<Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>')
	for index in 1 .. slide_count + 1 {
		out.write_string('<Override PartName="/ppt/slides/slide${index}.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>')
	}
	out.write_string('</Types>')
	return out.str()
}

fn root_relationships_xml() string {
	return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/></Relationships>'
}

fn presentation_xml(presentation pptx_model.Presentation) string {
	mut out := strings.new_builder(1024)
	out.write_string('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
	out.write_string('<p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">')
	out.write_string('<p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst>')
	out.write_string('<p:sldIdLst>')
	for index in 0 .. presentation.slides.len {
		out.write_string('<p:sldId id="${256 + index}" r:id="rId${index + 2}"/>')
	}
	out.write_string('</p:sldIdLst>')
	size_type := if presentation.fixed_paper_size { 'custom' } else { 'screen16x9' }
	out.write_string('<p:sldSz cx="${presentation.slide_width_emu}" cy="${presentation.slide_height_emu}" type="${size_type}"/>')
	out.write_string('<p:notesSz cx="6858000" cy="9144000"/>')
	out.write_string('</p:presentation>')
	return out.str()
}

fn presentation_relationships_xml(slide_count int) string {
	mut out := strings.new_builder(512)
	out.write_string('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
	out.write_string('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">')
	out.write_string('<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>')
	for index in 0 .. slide_count {
		out.write_string('<Relationship Id="rId${index + 2}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide${index + 1}.xml"/>')
	}
	out.write_string('</Relationships>')
	return out.str()
}

fn slide_master_xml() string {
	return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><p:sldMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld name="vaws Master"><p:spTree>${empty_shape_tree()}</p:spTree></p:cSld><p:clrMap accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" bg1="lt1" bg2="lt2" folHlink="hlink" hlink="hlink" tx1="dk1" tx2="dk2"/><p:sldLayoutIdLst><p:sldLayoutId id="2147483649" r:id="rId1"/></p:sldLayoutIdLst><p:txStyles><p:titleStyle><a:lvl1pPr algn="ctr"><a:defRPr sz="4400"/></a:lvl1pPr></p:titleStyle><p:bodyStyle><a:lvl1pPr><a:defRPr sz="1800"/></a:lvl1pPr></p:bodyStyle><p:otherStyle><a:defRPr sz="1800"/></p:otherStyle></p:txStyles></p:sldMaster>'
}

fn slide_master_relationships_xml() string {
	return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/></Relationships>'
}

fn slide_layout_xml() string {
	return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" type="blank" preserve="1"><p:cSld name="Blank"><p:spTree>${empty_shape_tree()}</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>'
}

fn slide_layout_relationships_xml() string {
	return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/></Relationships>'
}

fn empty_shape_tree() string {
	return '<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>'
}

fn slide_xml(slide pptx_model.Slide, settings config.Settings) string {
	mut out := strings.new_builder(4096)
	out.write_string('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
	out.write_string('<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld>')
	out.write_string('<p:bg><p:bgPr>${drawingml_fill_xml(slide.background, 1)}<a:effectLst/></p:bgPr></p:bg>')
	out.write_string('<p:spTree>')
	out.write_string(empty_shape_tree())
	mut picture_index := 0
	for index, shape in slide.shapes {
		if shape.image_svg != '' {
			picture_index++
			out.write_string(picture_xml(shape, slide, index + 2, picture_index))
		} else {
			out.write_string(shape_xml(shape, slide, index + 2, settings))
		}
	}
	out.write_string('</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>')
	return out.str()
}

fn shape_xml(shape pptx_model.Shape, slide pptx_model.Slide, shape_id int, settings config.Settings) string {
	mut out := strings.new_builder(512)
	name := if shape.name != '' { shape.name } else { 'Shape ${shape_id}' }
	escaped_name := xml.escape_text(name, xml.EscapeConfig{})
	escaped_alt := xml.escape_text(shape.alt_text, xml.EscapeConfig{})
	description := if shape.alt_text != '' { ' descr="${escaped_alt}"' } else { '' }
	flip_attributes := if shape.kind == 'line' {
		' flipH="${shape.flip_h}" flipV="${shape.flip_v}"'
	} else {
		''
	}
	out.write_string('<p:sp><p:nvSpPr><p:cNvPr id="${shape_id}" name="${escaped_name}"${description}/><p:cNvSpPr/><p:nvPr/></p:nvSpPr>')
	out.write_string('<p:spPr><a:xfrm${flip_attributes}><a:off x="${slide_x_emu(shape.x, slide)}" y="${slide_y_emu(shape.y, slide)}"/><a:ext cx="${shape_extent_emu(shape.width, slide)}" cy="${shape_extent_emu(shape.height, slide)}"/></a:xfrm>')
	out.write_string(shape_geometry_xml(shape))
	out.write_string(drawingml_fill_xml(shape.fill, shape.opacity))
	out.write_string(drawingml_line_xml(shape, slide, settings))
	out.write_string('</p:spPr>')
	if shape.text.len > 0 {
		out.write_string(text_body_xml(shape, slide))
	}
	out.write_string('</p:sp>')
	return out.str()
}

fn picture_xml(shape pptx_model.Shape, slide pptx_model.Slide, shape_id int, picture_index int) string {
	id := picture_index * 2
	name := if shape.name != '' { shape.name } else { 'Diagram Icon ${picture_index}' }
	escaped_name := xml.escape_text(name, xml.EscapeConfig{})
	escaped_alt := xml.escape_text(shape.alt_text, xml.EscapeConfig{})
	mut out := strings.new_builder(768)
	out.write_string('<p:pic><p:nvPicPr><p:cNvPr id="${shape_id}" name="${escaped_name}" descr="${escaped_alt}"/><p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr><p:nvPr/></p:nvPicPr>')
	out.write_string('<p:blipFill><a:blip r:embed="rId${id}"><a:extLst><a:ext uri="{96DAC541-7B7A-43D3-8B79-37D633B846F1}"><asvg:svgBlip xmlns:asvg="http://schemas.microsoft.com/office/drawing/2016/SVG/main" r:embed="rId${id + 1}"/></a:ext></a:extLst></a:blip><a:stretch><a:fillRect/></a:stretch></p:blipFill>')
	out.write_string('<p:spPr><a:xfrm><a:off x="${slide_x_emu(shape.x, slide)}" y="${slide_y_emu(shape.y, slide)}"/><a:ext cx="${shape_extent_emu(shape.width, slide)}" cy="${shape_extent_emu(shape.height, slide)}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr></p:pic>')
	return out.str()
}

fn slide_relationships_xml(slide pptx_model.Slide, slide_number int) string {
	mut out := strings.new_builder(512)
	out.write_string('<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">')
	out.write_string('<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>')
	mut picture_index := 0
	for shape in slide.shapes {
		if shape.image_svg == '' {
			continue
		}
		picture_index++
		image_id := picture_index * 2
		out.write_string('<Relationship Id="rId${image_id}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/preview${slide_number}_${picture_index}.png"/>')
		out.write_string('<Relationship Id="rId${image_id + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/icon${slide_number}_${picture_index}.svg"/>')
	}
	out.write_string('</Relationships>')
	return out.str()
}

fn slide_scale(slide pptx_model.Slide) f64 {
	if slide.width <= 0 || slide.height <= 0 {
		return 1
	}
	width_scale := f64(slide_canvas_width_emu(slide)) / slide.width
	height_scale := f64(slide_canvas_height_emu(slide)) / slide.height
	return math.min(width_scale, height_scale)
}

fn slide_offset_x(slide pptx_model.Slide) f64 {
	return (f64(slide_canvas_width_emu(slide)) - slide.width * slide_scale(slide)) / 2
}

fn slide_offset_y(slide pptx_model.Slide) f64 {
	return (f64(slide_canvas_height_emu(slide)) - slide.height * slide_scale(slide)) / 2
}

fn slide_canvas_width_emu(slide pptx_model.Slide) u32 {
	return if slide.canvas_width_emu > 0 { slide.canvas_width_emu } else { pptx_slide_width_emu }
}

fn slide_canvas_height_emu(slide pptx_model.Slide) u32 {
	return if slide.canvas_height_emu > 0 { slide.canvas_height_emu } else { pptx_slide_height_emu }
}

fn slide_x_emu(x f64, slide pptx_model.Slide) string {
	return int(math.round(slide_offset_x(slide) + x * slide_scale(slide))).str()
}

fn slide_y_emu(y f64, slide pptx_model.Slide) string {
	return int(math.round(slide_offset_y(slide) + y * slide_scale(slide))).str()
}

fn shape_extent_emu(extent f64, slide pptx_model.Slide) string {
	return int(math.max(1.0, math.round(extent * slide_scale(slide)))).str()
}

fn shape_geometry_xml(shape pptx_model.Shape) string {
	if shape.kind != 'path' {
		geometry := match shape.kind {
			'ellipse' { 'ellipse' }
			'round_rect' { 'roundRect' }
			'line' { 'line' }
			else { 'rect' }
		}
		return '<a:prstGeom prst="${geometry}"><a:avLst/></a:prstGeom>'
	}
	mut out := strings.new_builder(512)
	out.write_string('<a:custGeom><a:avLst/><a:gdLst/><a:ahLst/><a:cxnLst/><a:rect l="0" t="0" r="100000" b="100000"/><a:pathLst><a:path w="100000" h="100000" fill="${if shape.closed {
		'norm'
	} else {
		'none'
	}}">')
	if shape.points.len > 0 {
		min_x, max_x, min_y, max_y := points_bounds(shape.points)
		width := math.max(0.001, max_x - min_x)
		height := math.max(0.001, max_y - min_y)
		for index, point in shape.points {
			local_x := int(math.round((point.x - min_x) / width * 100000))
			local_y := int(math.round((point.y - min_y) / height * 100000))
			if index == 0 {
				out.write_string('<a:moveTo><a:pt x="${local_x}" y="${local_y}"/></a:moveTo>')
			} else {
				out.write_string('<a:lnTo><a:pt x="${local_x}" y="${local_y}"/></a:lnTo>')
			}
		}
		if shape.closed {
			out.write_string('<a:close/>')
		}
	}
	out.write_string('</a:path></a:pathLst></a:custGeom>')
	return out.str()
}

fn drawingml_fill_xml(color string, opacity f64) string {
	if color == '' || color.to_lower_ascii() in ['none', 'transparent'] {
		return '<a:noFill/>'
	}
	alpha := int(math.round(math.max(0.0, math.min(1.0, opacity)) * 100000))
	return '<a:solidFill><a:srgbClr val="${color_value(color)}"><a:alpha val="${alpha}"/></a:srgbClr></a:solidFill>'
}

fn drawingml_line_xml(shape pptx_model.Shape, slide pptx_model.Slide, settings config.Settings) string {
	if shape.stroke == '' || shape.stroke.to_lower_ascii() in ['none', 'transparent'] {
		return '<a:ln><a:noFill/></a:ln>'
	}
	stroke_width := if shape.stroke_width > 0 { shape.stroke_width } else { 1.0 }
	width_emu := int(math.max(1.0, math.round(stroke_width * slide_scale(slide))))
	mut out := strings.new_builder(256)
	out.write_string('<a:ln w="${width_emu}">${drawingml_fill_xml(shape.stroke, shape.opacity)}')
	if shape.dash != '' {
		out.write_string('<a:prstDash val="${shape.dash}"/>')
	}
	if shape.arrowhead {
		size := match settings.default_arrowhead_size {
			'm' { 'med' }
			'l' { 'lg' }
			else { 'sm' }
		}
		out.write_string('<a:tailEnd type="triangle" w="${size}" len="${size}"/>')
	}
	out.write_string('</a:ln>')
	return out.str()
}

fn text_body_xml(shape pptx_model.Shape, slide pptx_model.Slide) string {
	mut out := strings.new_builder(512)
	inset_left := int(math.round(shape.inset_left * slide_scale(slide)))
	inset_right := int(math.round(shape.inset_right * slide_scale(slide)))
	anchor := if shape.text_top { 't' } else { 'ctr' }
	font_size := int(math.max(1.0, math.round(shape.text_size * slide_scale(slide) / 127)))
	align := match shape.text_align {
		'center' { 'ctr' }
		'end', 'right' { 'r' }
		else { 'l' }
	}
	text_color := if shape.text_color == '' { '#101828' } else { shape.text_color }
	out.write_string('<p:txBody><a:bodyPr wrap="square" lIns="${inset_left}" rIns="${inset_right}" tIns="0" bIns="0" anchor="${anchor}"/><a:lstStyle/>')
	for line in shape.text {
		out.write_string('<a:p><a:pPr algn="${align}"><a:buNone/></a:pPr><a:r><a:rPr lang="en-US" sz="${font_size}">${drawingml_fill_xml(text_color, shape.opacity)}<a:latin typeface="Arial"/></a:rPr><a:t xml:space="preserve">${xml.escape_text(line, xml.EscapeConfig{})}</a:t></a:r><a:endParaRPr lang="en-US" sz="${font_size}"/></a:p>')
	}
	out.write_string('</p:txBody>')
	return out.str()
}

fn color_value(color string) string {
	mut value := color.trim_space()
	if value.starts_with('#') {
		value = value[1..]
	}
	if value.len == 8 {
		value = value[..6]
	}
	if value.len != 6 {
		return '000000'
	}
	return value.to_upper_ascii()
}

fn theme_xml() string {
	return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="vaws"><a:themeElements><a:clrScheme name="vaws"><a:dk1><a:sysClr val="windowText" lastClr="000000"/></a:dk1><a:lt1><a:sysClr val="window" lastClr="FFFFFF"/></a:lt1><a:dk2><a:srgbClr val="1F2937"/></a:dk2><a:lt2><a:srgbClr val="F3F4F6"/></a:lt2><a:accent1><a:srgbClr val="4472C4"/></a:accent1><a:accent2><a:srgbClr val="ED7D31"/></a:accent2><a:accent3><a:srgbClr val="A5A5A5"/></a:accent3><a:accent4><a:srgbClr val="FFC000"/></a:accent4><a:accent5><a:srgbClr val="5B9BD5"/></a:accent5><a:accent6><a:srgbClr val="70AD47"/></a:accent6><a:hlink><a:srgbClr val="0563C1"/></a:hlink><a:folHlink><a:srgbClr val="954F72"/></a:folHlink></a:clrScheme><a:fontScheme name="vaws"><a:majorFont><a:latin typeface="Arial"/><a:ea typeface=""/><a:cs typeface=""/></a:majorFont><a:minorFont><a:latin typeface="Arial"/><a:ea typeface=""/><a:cs typeface=""/></a:minorFont></a:fontScheme><a:fmtScheme name="vaws"><a:fillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:solidFill><a:schemeClr val="phClr"><a:shade val="95000"/></a:schemeClr></a:solidFill><a:solidFill><a:schemeClr val="phClr"><a:shade val="90000"/></a:schemeClr></a:solidFill></a:fillStyleLst><a:lnStyleLst><a:ln w="6350"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln><a:ln w="12700"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln><a:ln w="19050"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln></a:lnStyleLst><a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle><a:effectStyle><a:effectLst/></a:effectStyle><a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst><a:bgFillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:solidFill><a:schemeClr val="phClr"><a:tint val="95000"/></a:schemeClr></a:solidFill><a:solidFill><a:schemeClr val="phClr"><a:tint val="90000"/></a:schemeClr></a:solidFill></a:bgFillStyleLst></a:fmtScheme></a:themeElements><a:objectDefaults/><a:extraClrSchemeLst/></a:theme>'
}

fn zip_package(package pptx_model.Package) []u8 {
	mut out := []u8{}
	mut local_offsets := []u32{cap: package.parts.len}
	mut checksums := []u32{cap: package.parts.len}
	for part in package.parts {
		local_offsets << u32(out.len)
		checksum := crc32(part.content)
		checksums << checksum
		append_u32(mut out, 0x04034b50)
		append_u16(mut out, 20)
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u32(mut out, checksum)
		append_u32(mut out, u32(part.content.len))
		append_u32(mut out, u32(part.content.len))
		append_u16(mut out, u16(part.path.len))
		append_u16(mut out, 0)
		out << part.path.bytes()
		out << part.content
	}
	central_offset := u32(out.len)
	for index, part in package.parts {
		append_u32(mut out, 0x02014b50)
		append_u16(mut out, 20)
		append_u16(mut out, 20)
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u32(mut out, checksums[index])
		append_u32(mut out, u32(part.content.len))
		append_u32(mut out, u32(part.content.len))
		append_u16(mut out, u16(part.path.len))
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u16(mut out, 0)
		append_u32(mut out, 0)
		append_u32(mut out, local_offsets[index])
		out << part.path.bytes()
	}
	central_size := u32(out.len) - central_offset
	append_u32(mut out, 0x06054b50)
	append_u16(mut out, 0)
	append_u16(mut out, 0)
	append_u16(mut out, u16(package.parts.len))
	append_u16(mut out, u16(package.parts.len))
	append_u32(mut out, central_size)
	append_u32(mut out, central_offset)
	append_u16(mut out, 0)
	return out
}

fn append_u16(mut out []u8, value u16) {
	out << u8(value & u16(0xff))
	out << u8((value >> 8) & u16(0xff))
}

fn append_u32(mut out []u8, value u32) {
	out << u8(value & u32(0xff))
	out << u8((value >> 8) & u32(0xff))
	out << u8((value >> 16) & u32(0xff))
	out << u8((value >> 24) & u32(0xff))
}

fn crc32(data []u8) u32 {
	mut crc := u32(0xffffffff)
	for byte in data {
		crc ^= u32(byte)
		for _ in 0 .. 8 {
			if (crc & 1) != 0 {
				crc = (crc >> 1) ^ u32(0xedb88320)
			} else {
				crc >>= 1
			}
		}
	}
	return crc ^ u32(0xffffffff)
}
