module svg

import encoding.xml
import strings
import internal.entity.model.common as diagram

fn write_metadata_tag(mut out strings.Builder, op diagram.DrawOp) {
	out.write_string('<rect x="${number(op.x)}" y="${number(op.y)}" width="${number(op.width)}" height="${number(op.height)}" rx="${number(op.radius)}" fill="${op.fill}" stroke="${op.stroke}"/>\n')
	out.write_string('<text x="${number(op.x + 8)}" y="${number(op.y + op.height / 2)}" dominant-baseline="middle" fill="${op.text_color}" font-family="Helvetica" font-size="${number(op.font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
}
