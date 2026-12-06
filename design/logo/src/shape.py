import sys, uharfbuzz as hb
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
_cache={}
def load(path):
    if path not in _cache:
        tt=TTFont(path); data=open(path,'rb').read()
        # harfbuzz needs sfnt; decompress woff2 via fonttools
        import io; b=io.BytesIO(); tt.flavor=None; tt.save(b); data=b.getvalue()
        tt=TTFont(io.BytesIO(data))
        face=hb.Face(data); font=hb.Font(face)
        _cache[path]=(tt,font,face.upem)
    return _cache[path]
def text_path(path, text, size, x=0, y=0, anchor='middle', spacing=0):
    """returns (d, width). y=baseline. RTL shaping."""
    tt,font,upem=load(path)
    buf=hb.Buffer(); buf.add_str(text); buf.guess_segment_properties()
    hb.shape(font,buf,{"kern":True,"liga":True})
    gs=tt.getGlyphSet(); order=tt.getGlyphOrder(); s=size/upem
    total=sum(p.x_advance for p in buf.glyph_positions)*s + spacing*(len(buf.glyph_positions)-1)
    x0 = x-total/2 if anchor=='middle' else (x-total if anchor=='end' else x)
    pen=SVGPathPen(gs); cx=x0
    for info,pos in zip(buf.glyph_infos,buf.glyph_positions):
        tp=TransformPen(pen,(s,0,0,-s,cx+pos.x_offset*s,y-pos.y_offset*s))
        gs[order[info.codepoint]].draw(tp); cx+=pos.x_advance*s+spacing
    return pen.getCommands(), total
def metrics(path):
    tt,_,upem=load(path); os2=tt['OS/2']; return upem, os2.sTypoAscender, os2.sTypoDescender
