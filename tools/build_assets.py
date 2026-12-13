"""Stage the checked-in title's VIC-IV palette, screen map and character tiles."""
from pathlib import Path
import shutil

root=Path(__file__).resolve().parents[1]
a=root/'src/assets/title'
g=root/'src/gen/title'
g.mkdir(parents=True,exist_ok=True)
for fn in ('palette.bin','screen.bin','tiles.bin'):
    data=(a/fn).read_bytes()
    if fn=='palette.bin':
        assert len(data)==768
    elif fn=='screen.bin':
        assert len(data)==2000
    else:
        assert len(data)>0 and len(data)%64==0
    shutil.copyfile(a/fn,g/fn)

# Give each title-border bulb a palette slot ordered clockwise around the frame.
# Rebuild the FCM atlas so border pixels don't share palette indices with text.
import struct
title_map=list(struct.unpack('<1000H',(g/'screen.bin').read_bytes()))
title_tiles=(g/'tiles.bin').read_bytes()
title_pixels=bytearray(320*200)
for y in range(200):
    for x in range(320):
        title_pixels[y*320+x]=title_tiles[(title_map[(y//8)*40+x//8]-0x1000)*64+(y%8)*8+x%8]
bulbs=([(x,33) for x in range(22,295,16)]+
       [(294,y) for y in (49,65,81)]+
       [(x,81) for x in range(278,21,-16)]+
       [(22,y) for y in (65,49)])
assert len(bulbs)==40 and max(title_pixels)<16
for i,(x,y) in enumerate(bulbs):
    for dy in range(4):
        for dx in range(4):
            assert title_pixels[(y+dy)*320+x+dx]!=0
            title_pixels[(y+dy)*320+x+dx]=16+i%8
unique=[bytes(64)]
tile_ids={unique[0]:0}
for cell in range(1000):
    x,y=(cell%40)*8,(cell//40)*8
    tile=b''.join(title_pixels[(y+dy)*320+x:(y+dy)*320+x+8] for dy in range(8))
    if tile not in tile_ids:
        tile_ids[tile]=len(unique)
        unique.append(tile)
    title_map[cell]=0x1000+tile_ids[tile]
assert len(unique)<=192, 'Title atlas overlaps the menu digit tiles'
(g/'tiles.bin').write_bytes(b''.join(unique))
(g/'screen.bin').write_bytes(struct.pack('<1000H',*title_map))
marquee_rgb=(0xff4040,0xffa020,0xffff40,0x40ff70,0x40ffff,0x4080ff,0xa060ff,0xff60c0)
marquee_pal=bytearray((g/'palette.bin').read_bytes())
for i,rgb in enumerate(marquee_rgb,16):
    for channel,shift in enumerate((16,8,0)):
        value=(rgb>>shift)&255
        marquee_pal[channel*256+i]=(value>>4)|((value&15)<<4)
(g/'palette.bin').write_bytes(marquee_pal)

# Native FCM tiles. Keep walls' shared palette slots separate from sprite colours.
import json
import struct

a=root/'src/assets/game'
g=root/'src/gen/game'
g.mkdir(parents=True,exist_ok=True)
import hashlib
(g/'ghost-random.bin').write_bytes(hashlib.shake_256(b'Ms Pac-Man MEGA65 frightened direction lookup').digest(2048))
music=json.loads((a/'start-music.json').read_text())
tracks=[]
for track in music['tracks']:
    frames=[]
    for code in bytes.fromhex(track['notes']):
        duration=1<<(code>>5)
        pitch=music['frequency_base'][code&15]<<(track['frequency_shift']+bool(code&16))
        # WSG clock 96 kHz, 20-bit phase; SID uses a 24-bit phase near 1 MHz.
        sid_frequency=round(pitch*96000*16/1000000)
        assert 0<=sid_frequency<=65535
        control=track['control'] if pitch else track['control']&~1
        frames.extend([(sid_frequency&255,sid_frequency>>8,control)]*duration)
    tracks.append(frames)
assert len(tracks)==2 and len(tracks[0])==len(tracks[1])==252
(g/'start-music.bin').write_bytes(bytes(value for pair in zip(*tracks) for frame in pair for value in frame))
mazes=json.loads((a.parent/'mazes.json').read_text())
atlas=(b''.join(bytes((0,16,17,0)[(row>>shift)&3] for shift in (6,4,2,0) for _ in range(2))
                 for row in (a/'walls.2bpp').read_bytes()))
assert len(atlas)==32*64 and atlas[:64]==bytes(64)
# The imported wall glyphs sit four pixels left of the logical route cells.
# Re-tile complete wall rows so pixels crossing a character boundary are kept.
# The separately drawn pen, pellets and actor coordinates already share an origin.
wall_source=atlas
wall_tiles=[bytes(64)]
wall_ids={wall_tiles[0]:0}
wall_maps={}
for board in mazes['mazes']:
    mapped=[]
    for row in board['walls']:
        for x,tile in enumerate(row):
            previous=row[x-1] if x else 0
            shifted=b''.join(
                wall_source[previous*64+y*8+4:previous*64+y*8+8]+
                wall_source[tile*64+y*8:tile*64+y*8+4]
                for y in range(8))
            if shifted not in wall_ids:
                wall_ids[shifted]=len(wall_tiles)
                wall_tiles.append(shifted)
            mapped.append(wall_ids[shifted])
    wall_maps[board['index']]=bytes(mapped)+bytes(64)
assert len(wall_tiles)<=32, 'Wall atlas overlaps the fixed gameplay glyphs'
atlas=b''.join(wall_tiles)+bytes((32-len(wall_tiles))*64)
def pixels(shape):
    return bytes(1 if (x,y) in shape else 0 for y in range(8) for x in range(8))
atlas+=pixels({(3,4),(4,4),(3,5),(4,5)}) # tile 32: dot
atlas+=bytes(18 if (x-3.5)**2+(y-3.5)**2<=11 else 0
             for y in range(8) for x in range(8)) # tile 33: blinking energizer
atlas+=bytes(1 if row&(128>>x) else 0
             for row in (a/'digits.1bpp').read_bytes() for x in range(8)) # tiles 34..43
atlas+=bytes(1 if row&(128>>x) else 0
             for row in (a/'pen.1bpp').read_bytes() for x in range(8)) # tiles 44..54
atlas+=bytes(1 if row&(128>>x) else 0
             for row in (a/'letters.1bpp').read_bytes() for x in range(8)) # tiles 55..66
# Compact full-colour icons for the top-row reserve/level HUD, tiles 67..74.
hud_actors=(a/'actors.bin').read_bytes()
hud_fruit=(a/'fruit-actors.bin').read_bytes()
hud_meta=(a/'fruit-meta.bin').read_bytes()
def sprite_pixel(data,frame,x,y):
    return bool(data[frame*64+y*3+x//8]&(128>>(x%8)))
for kind in range(8):
    icon=bytearray()
    for y in range(8):
        sy=min(11,y*12//8)
        for x in range(8):
            sx=min(13,x*14//8)
            if kind==0:
                color=2 if sprite_pixel(hud_actors,0,sx,sy) else 7 if sprite_pixel(hud_actors,2,sx,sy) else 0
            else:
                frame=(kind-1)*2
                color=next((hud_meta[frame+layer] for layer in (0,1)
                            if sprite_pixel(hud_fruit,frame+layer,sx,sy)),0)
            icon.append(color)
    atlas+=icon
# LV labels, tiles 75 and 76.
for glyph in (('10000','10000','10000','10000','11111'),
              ('10001','10001','10001','01010','00100')):
    atlas+=bytes(1 if 1<=y<6 and 1<=x<6 and glyph[y-1][x-1]=='1' else 0
                 for y in range(8) for x in range(8))
# Centre the 56-pixel pen on the 256-pixel maze: its old origin was
# four pixels left. Re-tile all three rows, including the partial last cell.
pen_rows=((44,45,46,47,48,45,49),(50,0,0,0,0,0,51),(52,53,53,53,53,53,54))
pen_maps=[]
for row in pen_rows:
    image=[bytes(4)+b''.join(atlas[t*64+y*8:t*64+y*8+8] for t in row)+bytes(4) for y in range(8)]
    # Centre the striped doorway itself around the pen midpoint (27.5).
    if row==pen_rows[0]:
        for y in (2,3):
            line=bytearray(image[y])
            line[24:40]=bytes(1 if min(x,15-x)%2 else 0 for x in range(16))
            image[y]=bytes(line)
    mapped=[]
    for col in range(8):
        mapped.append(len(atlas)//64)
        atlas+=b''.join(line[col*8:col*8+8] for line in image)
    pen_maps.append(mapped)
(g/'pen-map.asm').write_text('\n'.join('pen_'+name+': .byte '+','.join(map(str,row)) for name,row in zip(('top','middle','bottom'),pen_maps))+'\n')
(g/'tiles.bin').write_bytes(atlas)
# Reuse the title's exact white pixel index for the menu overlays.
title_pal=(root/'src/assets/title/palette.bin').read_bytes()
white=next(i for i in range(1,256) if [title_pal[i+256*a] for a in range(3)]==[255,255,255])
(g/'title-digits.bin').write_bytes(bytes(white if b else 0 for b in atlas[34*64:44*64]))
actors=bytearray((a/'actors.bin').read_bytes())
# White frightened frames use sprite colour for the body. Move their face
# pixels from shared MC2 (white eyes) to MC1 (blue), keeping the face visible.
for frame in (26,27):
    for offset in range(frame*64,frame*64+63):
        value=actors[offset]
        actors[offset]=sum((1 if (value>>s)&3==2 else (value>>s)&3)<<s
                           for s in (6,4,2,0))
# Compact single-colour score sprites replace unused eye frames 28..31.
# Intermissions use their own sprite bank. These remain inside the existing
# actor allocation, and the renderer reuses the eaten ghost's hardware sprite.
score_digits={
    '0':('111','101','101','101','111'),
    '1':('010','110','010','010','111'),
    '2':('111','001','111','100','111'),
    '4':('101','101','111','001','001'),
    '6':('100','100','111','101','111'),
    '8':('111','101','111','101','111'),
}
for frame,text in enumerate(('200','400','800','1600'),28):
    sprite=bytearray(64)
    left=(14-(len(text)*4-1))//2
    # 1600 occupies 15 pixels, centered on the 14-pixel ghost body.
    left=max(0,left)
    for digit,char in enumerate(text):
        for y,row in enumerate(score_digits[char],3):
            for x,pixel in enumerate(row,left+digit*4):
                if pixel=='1':
                    sprite[y*3+x//8]|=128>>(x%8)
    actors[frame*64:(frame+1)*64]=sprite
(g/'actors.bin').write_bytes(actors)
# Extra gameplay sprites occupy the free area after the two-layer fruit art.
score_digits.update({
    '5':('111','100','111','001','111'),
    '7':('111','001','010','010','010'),
})
extra=bytearray()
for text in ('100','200','500','700','1000','2000','5000'):
    sprite=bytearray(64)
    left=max(0,(14-(len(text)*4-1))//2)
    for digit,char in enumerate(text):
        for y,row in enumerate(score_digits[char],3):
            for x,pixel in enumerate(row,left+digit*4):
                if pixel=='1': sprite[y*3+x//8]|=128>>(x%8)
    extra.extend(sprite)
# Multicolour eyes: white sclera (3), blue pupils (1), transparent background.
for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
    sprite=bytearray(64)
    for eye in (0,4):
        for y in range(5):
            for x in range(2):
                pixel=1 if x==(1 if dx>0 else 0) and y in (2+dy,3+dy) else 3
                sprite[(y+2)*3+(eye+x)//4]|=pixel<<(6-2*((eye+x)%4))
    extra.extend(sprite)
assert len(extra)==11*64
(g/'extras.bin').write_bytes(extra)
(g/'colours.bin').write_bytes((a/'colours.bin').read_bytes())
(g/'stages.bin').write_bytes(bytes(mazes['level_layouts']))
# Pepto C64 palette (RGB); VIC-IV writes nibble-swapped components.
rgb=[0x000000,0xffffff,0x67372b,0x70a3b1,0x6f3d86,0x588c42,0x342879,0xb7c66e,
     0x6f4e25,0x423800,0x996659,0x434343,0x6b6b6b,0x9ad183,0x6b5eb5,0x959595]
nibble=lambda v: (v>>4)|((v&15)<<4)
(g/'palette.bin').write_bytes(bytes(nibble((c>>s)&255) for s in (16,8,0) for c in rgb))
for board in mazes['mazes']:
    i=board['index']
    grid=board['grid']
    nodes={(x,y):b for x,y,b in board['nodes']}
    dirs=[(1,1,0),(2,-1,0),(4,0,1),(8,0,-1)]
    edges={xy:0 for xy in nodes}
    for (x,y),b in nodes.items():
        for dir,dx,dy in dirs:
            if not b&dir:
                continue
            px,py=x,y
            for _ in range(32):
                nx,ny=(px+dx)%32,py+dy
                if not 0<=ny<24 or grid[ny][nx]=='#':
                    break
                edges[px,py]=edges.get((px,py),0)|dir
                px,py=nx,ny
                if (px,py) in nodes:
                    break
    # Directed edges in the pen are intentional. Draw dots from a separate bit field.
    route=bytes(edges.get((x,y),0)|{'.':16,'o':32}.get(v,0) for y,row in enumerate(grid)
                for x,v in enumerate(row))
    assert sum(bool(v&16) for v in route)==board['pellets']
    assert sum(bool(v&32) for v in route)==4
    walls=wall_maps[i]
    (g/f'route{i}.bin').write_bytes(route)
    (g/f'walls{i}.bin').write_bytes(walls)


# Two native hardware-sprite layers preserve each original bonus graphic.
for fn in ('fruit-actors.bin','fruit-meta.bin','sid-ramps.bin'):
    shutil.copyfile(a/fn,g/fn)
fruit=json.loads((a.parent/'fruit.json').read_text())
paths=fruit['routes']
assert fruit['spawn_remaining']==[150,60] and len(paths)==4
data=[]
for m in paths:
    assert len(m)==4
    for path in m:
        assert all(0<=x<32 and 0<=y<24 for x,y in path)
        assert all((x==xx)!=(y==yy) for (x,y),(xx,yy) in zip(path,path[1:]))
        data.append(bytes(v for x,y in path for v in (x*8,y*8))+b'\xff')
lengths=[sum(map(len,data[:i])) for i in range(16)]
(g/'fruit-offsets.bin').write_bytes(struct.pack('<16H',*lengths))
(g/'fruit-paths.bin').write_bytes(b''.join(data))

acts=root/'src/assets/acts'
meta=json.loads((acts/'acts-meta.json').read_text())
payload=(acts/'acts.bin').read_bytes()
assert 16<=len(payload)<0xf000 and payload[:4]==b'ACT1'
assert list(struct.unpack_from('<3H',b''.join(payload[s+2:s+4] for s in (4,8,12))))==meta['frames']
assert len(payload)==16+64*(meta['sprite_count']+meta['glyph_count'])+sum(meta['stream_bytes'])
# Read-only gameplay graphics share the already loaded bank-5 asset file.
data=bytearray(payload)
actor_asset_offset=len(data)
data.extend(actors)
title_asset_offset=len(data)
generated_title=(root/'src/gen/title/tiles.bin').read_bytes()
data.extend(generated_title)
game_tile_offset=len(data)
generated_game_tiles=(root/'src/gen/game/tiles.bin').read_bytes()
data.extend(generated_game_tiles)
# ASCII 32..95 for the score table and alphabet entry screen.
import re
font_source=(root/'src/lib/font8.asm').read_text()
font_rows=bytes(int(value,16) for line in font_source.splitlines() if '.byte' in line
                for value in re.findall(r'\$([0-9A-Fa-f]{2})',line.split(';')[0]))
score_font_offset=len(data)
score_font=bytes(1 if row&(128>>x) else 0 for row in font_rows[:64*8] for x in range(8))
assert len(score_font)==4096
data.extend(score_font)
assert len(data)<0xf000
(root/'target'/'assets').mkdir(parents=True,exist_ok=True)
(root/'target'/'assets'/'acts').write_bytes(b'\0\0'+data)
(root/'target'/'assets'/'files.txt').write_text('acts\n')
(g/'acts-meta.asm').write_text(
    f"ACT_ASSET_BYTES = {len(data)}\n"
    f"ACT_SPRITE_BYTES = {64*meta['sprite_count']}\n"
    f"ACT_TILE_BYTES = {64*meta['glyph_count']}\n"
    f"ACT_ACTOR_OFFSET = {actor_asset_offset}\n"
    f"ACT_ACTOR_BYTES = {len(actors)}\n"
    f"ACT_TITLE_OFFSET = {title_asset_offset}\n"
    f"ACT_TITLE_BYTES = {len(generated_title)}\n"
    f"ACT_GAME_TILE_OFFSET = {game_tile_offset}\n"
    f"ACT_GAME_TILE_BYTES = {len(generated_game_tiles)}\n"
    f"ACT_SCORE_FONT_OFFSET = {score_font_offset}\n"
    f"ACT_SCORE_FONT_BYTES = {len(score_font)}\n"
    "act_labels: .byte "+','.join(str(v) for row in meta['labels'] for v in row)+"\n")
