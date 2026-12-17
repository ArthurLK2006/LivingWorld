class_name Inventory2Glyphs
extends RefCounted
## Os desenhos vetoriais da interface: ícones da barra de cima, das abas, dos lugares do boneco, dos atributos e das figuras de enfeite. São SVG escrito em código (obra própria, sem arquivo e sem licença de terceiros) que o Godot rasteriza na hora, em tamanho de sobra, e guarda. A Arte pode trocar qualquer um por uma imagem de `assets/ui/itens/<id>.png`: `Inventory2Icon` olha a imagem antes do desenho.

## O lado, em unidades do desenho, da caixa de quase todos (alguns têm a própria, em `SIZES`).
const BOX: float = 64.0
## O desenho é rasterizado nesta vez o tamanho pedido: de sobra para a tela ampliada e, com os mipmaps, sem serrilhado ao reduzir.
const RASTER_SCALE: float = 3.0
const MIN_RASTER_PX: int = 16
## O arredondamento do tamanho, para poucos tamanhos diferentes em cache.
const RASTER_STEP_PX: int = 8
## As marcas que `put_icon` deixa no botão.
const META_GLYPH: StringName = &"glyph"
const META_GLYPH_PX: StringName = &"glyph_px"

## Os degradês de todos: claro em cima e escuro embaixo.
const DEFS: String = "<defs>" \
	+ "<linearGradient id='gold' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#ffe9a6'/><stop offset='1' stop-color='#f0b24a'/></linearGradient>" \
	+ "<linearGradient id='amber' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#f8d268'/><stop offset='1' stop-color='#d98e22'/></linearGradient>" \
	+ "<linearGradient id='brown' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#cf8a52'/><stop offset='1' stop-color='#8f5429'/></linearGradient>" \
	+ "<linearGradient id='dbrown' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#8f6038'/><stop offset='1' stop-color='#5a3519'/></linearGradient>" \
	+ "<linearGradient id='wood' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#e2b277'/><stop offset='1' stop-color='#a96f3f'/></linearGradient>" \
	+ "<linearGradient id='steel' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#f1f5f8'/><stop offset='1' stop-color='#9db0bd'/></linearGradient>" \
	+ "<linearGradient id='green' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#9bd870'/><stop offset='1' stop-color='#3f8f2f'/></linearGradient>" \
	+ "<linearGradient id='teal' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#4cb0a3'/><stop offset='1' stop-color='#1f6f68'/></linearGradient>" \
	+ "<linearGradient id='blue' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#9fd0ee'/><stop offset='1' stop-color='#3f86b8'/></linearGradient>" \
	+ "<linearGradient id='cream' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#fffbf2'/><stop offset='1' stop-color='#eadfc4'/></linearGradient>" \
	+ "<linearGradient id='leaf' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#b4cf55'/><stop offset='1' stop-color='#6c8b22'/></linearGradient>" \
	+ "<radialGradient id='red' cx='.4' cy='.35' r='.75'><stop offset='0' stop-color='#ff9384'/><stop offset='1' stop-color='#b3261e'/></radialGradient>" \
	+ "<linearGradient id='copper' x1='0' y1='0' x2='1' y2='1'><stop offset='0' stop-color='#f0b878'/><stop offset='1' stop-color='#a45a26'/></linearGradient>" \
	+ "<linearGradient id='plank' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#8c4d27'/><stop offset='1' stop-color='#42190b'/></linearGradient>" \
	+ "<linearGradient id='bannerg' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#2c7f78'/><stop offset='1' stop-color='#0f4649'/></linearGradient>" \
	+ "<linearGradient id='stone' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#d6cfbf'/><stop offset='1' stop-color='#8f8878'/></linearGradient>" \
	+ "</defs>"

## Desenhos que não cabem na caixa quadrada: (largura, altura) em unidades do desenho.
const SIZES: Dictionary[String, Vector2] = {
	"brand": Vector2(64.0, 26.0),
	"corner": Vector2(40.0, 40.0),
	"pedestal": Vector2(200.0, 84.0),
	"hexmark": Vector2(100.0, 100.0),
}
## A margem, em px, que o desenho dos cantos de cobre ganha além da página (o cobre passa um pouco da beirada).
const BRACKET_PAD_PX: float = 8.0
## Quanto a caixa do glifo `corner` passa da quina da página, em px (o cobre ultrapassa a beirada).
const BRACKET_OUT_PX: float = 5.0
## Quantas imagens, no máximo, ficam guardadas; passando disso, a guarda é esvaziada e as imagens voltam a ser feitas quando pedidas.
const MAX_CACHED: int = 160

## O corpo de cada desenho na caixa de 64 x 64. A cor das silhuetas dos lugares do boneco é bege, para aparecer discreta sobre a casa clara.
const BODIES: Dictionary[String, String] = {
	"backpack": "<path d='M26 13 Q26 6 32 6 Q38 6 38 13' fill='none' stroke='#5a3519' stroke-width='3.5' stroke-linecap='round'/>"
		+ "<path d='M17 24 Q17 12 32 12 Q47 12 47 24 L49 50 Q49 57 42 57 L22 57 Q15 57 15 50 Z' fill='url(#brown)' stroke='#4a2c12' stroke-width='2' stroke-linejoin='round'/>"
		+ "<path d='M16.5 29 Q32 38 47.5 29 L48.3 37 Q32 46 15.7 37 Z' fill='url(#dbrown)' stroke='#4a2c12' stroke-width='1.6' stroke-linejoin='round'/>"
		+ "<rect x='22' y='43' width='20' height='11' rx='3' fill='url(#wood)' stroke='#4a2c12' stroke-width='1.6'/>"
		+ "<rect x='28.5' y='33' width='7' height='7' rx='1.5' fill='url(#gold)' stroke='#8a5a12' stroke-width='1.2'/>",
	"star": "<path d='M32 4 L39.8 23.6 L60.5 25 L44.6 38.4 L49.8 58.5 L32 47.4 L14.2 58.5 L19.4 38.4 L3.5 25 L24.2 23.6 Z' fill='url(#amber)' stroke='#9a5d12' stroke-width='2.4' stroke-linejoin='round'/>"
		+ "<path d='M32 12 L36 24 L32 28 Z' fill='#ffffff' fill-opacity='.45'/>",
	"scroll": "<rect x='15' y='10' width='34' height='44' rx='3' fill='url(#cream)' stroke='#6b4a22' stroke-width='2'/>"
		+ "<path d='M21 22 H43 M21 29 H43 M21 36 H36' stroke='#a68a5b' stroke-width='2.4' stroke-linecap='round'/>"
		+ "<rect x='11' y='6' width='42' height='9' rx='4.5' fill='url(#wood)' stroke='#4a2c12' stroke-width='1.8'/>"
		+ "<rect x='11' y='49' width='42' height='9' rx='4.5' fill='url(#wood)' stroke='#4a2c12' stroke-width='1.8'/>",
	"pin": "<path d='M32 5 C21.5 5 14 12.5 14 22.5 C14 36.5 32 59 32 59 C32 59 50 36.5 50 22.5 C50 12.5 42.5 5 32 5 Z' fill='url(#cream)' stroke='#6b4a22' stroke-width='2' stroke-linejoin='round'/>"
		+ "<circle cx='32' cy='22.5' r='8.5' fill='url(#teal)' stroke='#124847' stroke-width='1.6'/>",
	"book": "<path d='M5 14 Q18 9 32 16 Q46 9 59 14 V51 Q46 46 32 53 Q18 46 5 51 Z' fill='url(#cream)' stroke='#6b4a22' stroke-width='2' stroke-linejoin='round'/>"
		+ "<path d='M32 16 V53' stroke='#6b4a22' stroke-width='2'/>"
		+ "<path d='M11 22 Q18 20 26 24 M11 29 Q18 27 26 31 M11 36 Q18 34 26 38 M38 24 Q46 20 53 22 M38 31 Q46 27 53 29 M38 38 Q46 34 53 36' stroke='#b39a6b' stroke-width='1.8' fill='none' stroke-linecap='round'/>",
	"heart": "<path d='M32 57 C10 41 6 25 17 18 C24 14 30 18 32 24 C34 18 40 14 47 18 C58 25 54 41 32 57 Z' fill='url(#red)' stroke='#7a1812' stroke-width='2.4' stroke-linejoin='round'/>"
		+ "<ellipse cx='21' cy='25' rx='5' ry='3' transform='rotate(-35 21 25)' fill='#ffffff' fill-opacity='.45'/>",
	"shield": "<path d='M32 5 L53 12.5 V30 Q53 47 32 59 Q11 47 11 30 V12.5 Z' fill='url(#blue)' stroke='#2b4d6b' stroke-width='2.4' stroke-linejoin='round'/>"
		+ "<path d='M32 5 L53 12.5 V30 Q53 47 32 59 Z' fill='#2b4d6b' fill-opacity='.22'/>"
		+ "<path d='M32 11 V50' stroke='#ffffff' stroke-opacity='.55' stroke-width='2'/>"
		+ "<path d='M17 23 H47' stroke='#ffffff' stroke-opacity='.4' stroke-width='2'/>",
	"boot": "<path d='M20 6 H38 V30 Q38 36 46 39 Q58 43 58 51 V57 H10 V49 Q10 43 18 41 L20 40 Z' fill='url(#green)' stroke='#2a5a1f' stroke-width='2.2' stroke-linejoin='round'/>"
		+ "<rect x='10' y='51' width='48' height='6' rx='2' fill='#3b2a1a'/>"
		+ "<path d='M23 13 H35' stroke='#ffffff' stroke-opacity='.5' stroke-width='2.5' stroke-linecap='round'/>",
	"coin": "<circle cx='32' cy='32' r='27' fill='url(#amber)' stroke='#8a5a12' stroke-width='2.4'/>"
		+ "<circle cx='32' cy='32' r='20' fill='none' stroke='#b9791a' stroke-width='2.6'/>"
		+ "<path d='M23 26 Q32 17 41 26' stroke='#fff3c4' stroke-width='3' fill='none' stroke-linecap='round'/>"
		+ "<circle cx='32' cy='33' r='6' fill='#c98b2c' stroke='#8a5a12' stroke-width='1.4'/>",
	"bag": "<path d='M24 12 L40 12 L36.5 21 Q53 25 53 41 Q53 56 32 56 Q11 56 11 41 Q11 25 27.5 21 Z' fill='url(#brown)' stroke='#4a2c12' stroke-width='2.2' stroke-linejoin='round'/>"
		+ "<ellipse cx='32' cy='12.5' rx='8' ry='3' fill='url(#dbrown)' stroke='#4a2c12' stroke-width='1.6'/>"
		+ "<path d='M25 21 H39' stroke='#4a2c12' stroke-width='3' stroke-linecap='round'/>",
	"search": "<circle cx='26' cy='26' r='15' fill='#ffffff' fill-opacity='.35' stroke='#7a6a58' stroke-width='5'/>"
		+ "<path d='M37.5 37.5 L55 55' stroke='#7a6a58' stroke-width='7' stroke-linecap='round'/>",
	"chevron": "<path d='M14 23 L32 43 L50 23' fill='none' stroke='#4a3a2a' stroke-width='8' stroke-linecap='round' stroke-linejoin='round'/>",
	"grid": "<rect x='9' y='9' width='20' height='20' rx='4' fill='none' stroke='#3f4f55' stroke-width='5'/>"
		+ "<rect x='35' y='9' width='20' height='20' rx='4' fill='none' stroke='#3f4f55' stroke-width='5'/>"
		+ "<rect x='9' y='35' width='20' height='20' rx='4' fill='none' stroke='#3f4f55' stroke-width='5'/>"
		+ "<rect x='35' y='35' width='20' height='20' rx='4' fill='none' stroke='#3f4f55' stroke-width='5'/>",
	"potion": "<path d='M26 6 H38 V11 H36 V23 Q52 29 52 43 Q52 57 32 57 Q12 57 12 43 Q12 29 28 23 V11 H26 Z' fill='#ffffff' fill-opacity='.5' stroke='#3b4a55' stroke-width='3' stroke-linejoin='round'/>"
		+ "<path d='M15 40 Q32 34 49 40 Q51 56 32 54 Q13 56 15 40 Z' fill='url(#red)'/>"
		+ "<rect x='25' y='3' width='14' height='6' rx='2' fill='url(#wood)' stroke='#4a2c12' stroke-width='1.6'/>",
	"flag": "<path d='M15 6 V59' stroke='#3b2a1a' stroke-width='5' stroke-linecap='round'/>"
		+ "<path d='M19 8 H52 L43 20 L52 32 H19 Z' fill='#34444a' stroke='#1f2a2e' stroke-width='2' stroke-linejoin='round'/>",
	"slot_head": "<path d='M13 46 V29 Q13 9 32 7 Q51 9 51 29 V46 L45 52 H19 Z' fill='#cbb998'/>"
		+ "<path d='M18 29 H46 V35 H18 Z' fill='#b5a380'/>"
		+ "<path d='M32 7 V29' stroke='#b5a380' stroke-width='3'/>",
	"slot_shoulders": "<path d='M5 38 Q5 17 25 12 L29 29 Q19 29 14 46 Z' fill='#cbb998'/>"
		+ "<path d='M59 38 Q59 17 39 12 L35 29 Q45 29 50 46 Z' fill='#cbb998'/>"
		+ "<path d='M27 14 Q32 18 37 14 L36 26 Q32 29 28 26 Z' fill='#b5a380'/>"
		+ "<path d='M10 36 Q14 24 24 20 M54 36 Q50 24 40 20' stroke='#b5a380' stroke-width='3' fill='none' stroke-linecap='round'/>",
	"slot_cape": "<path d='M20 8 H44 L47 18 L58 56 Q32 49 6 56 L17 18 Z' fill='#cbb998'/>"
		+ "<path d='M24 8 Q32 16 40 8' stroke='#b5a380' stroke-width='3' fill='none'/>"
		+ "<circle cx='32' cy='14' r='4' fill='#b5a380'/>"
		+ "<path d='M32 22 V50 M22 24 L16 50 M42 24 L48 50' stroke='#b5a380' stroke-width='2.4' stroke-linecap='round'/>",
	"slot_hands": "<rect x='17' y='9' width='8' height='26' rx='4' fill='#cbb998'/><rect x='26' y='5' width='8' height='30' rx='4' fill='#cbb998'/>"
		+ "<rect x='35' y='7' width='8' height='28' rx='4' fill='#cbb998'/><rect x='44' y='13' width='8' height='24' rx='4' fill='#cbb998'/>"
		+ "<rect x='15' y='28' width='38' height='24' rx='9' fill='#cbb998'/>"
		+ "<path d='M16 36 Q6 36 6 28 Q6 22 11 24 L19 32 Z' fill='#cbb998'/>"
		+ "<rect x='17' y='50' width='34' height='9' rx='2.5' fill='#b5a380'/>",
	"slot_legs": "<path d='M18 6 H46 L50 58 H36 L32 28 L28 58 H14 Z' fill='#cbb998'/>"
		+ "<rect x='17' y='6' width='30' height='7' fill='#b5a380'/>",
	"slot_boots": "<path d='M20 6 H38 V32 Q38 38 46 40 Q58 44 58 52 V58 H10 V50 Q10 44 18 42 L20 41 Z' fill='#cbb998'/>"
		+ "<rect x='20' y='6' width='18' height='8' fill='#b5a380'/>"
		+ "<rect x='10' y='52' width='48' height='6' rx='2' fill='#b5a380'/>",
	"slot_weapon": "<g transform='rotate(45 32 32) scale(1.1) translate(-3 -3)'><path d='M29 9 L32 3 L35 9 V38 H29 Z' fill='#cbb998'/>"
		+ "<rect x='22' y='38' width='20' height='5' rx='2.2' fill='#b5a380'/><rect x='29.2' y='43' width='5.6' height='11' rx='2' fill='#b5a380'/>"
		+ "<circle cx='32' cy='56.5' r='3.4' fill='#b5a380'/></g>",
	"slot_armor": "<path d='M20 8 L27 5 Q32 10 37 5 L44 8 L58 18 L50 29 L46 25 V57 H18 V25 L14 29 L6 18 Z' fill='#cbb998'/>"
		+ "<path d='M27 5 Q32 14 37 5' fill='none' stroke='#b5a380' stroke-width='3'/><rect x='18' y='42' width='28' height='5' fill='#b5a380'/>",
	"equipped": "<circle cx='32' cy='32' r='29' fill='url(#amber)' stroke='#8a5a12' stroke-width='3'/>"
		+ "<path d='M18 33 L28 43 L47 21' fill='none' stroke='#ffffff' stroke-width='7' stroke-linecap='round' stroke-linejoin='round'/>",
	"gem": "<path d='M32 3 L61 32 L32 61 L3 32 Z' fill='#d8d8d8'/>"
		+ "<path d='M32 3 L3 32 L32 32 Z' fill='#f6f6f6'/><path d='M32 3 L61 32 L32 32 Z' fill='#ffffff'/>"
		+ "<path d='M3 32 L32 61 L32 32 Z' fill='#cfcfcf'/><path d='M61 32 L32 61 L32 32 Z' fill='#b4b4b4'/>"
		+ "<path d='M32 3 L61 32 L32 61 L3 32 Z' fill='none' stroke='#000000' stroke-opacity='.35' stroke-width='3' stroke-linejoin='round'/>",
	"close": "<path d='M18 18 L46 46 M46 18 L18 46' stroke='#5a2e12' stroke-width='13' stroke-linecap='round'/>"
		+ "<path d='M18 18 L46 46 M46 18 L18 46' stroke='#fff4dc' stroke-width='8' stroke-linecap='round'/>",
	"brand": "<path d='M1 25 L15 9 L22 16 L35 2 L50 18 L55 13 L63 25 Z' fill='#f3ead0' stroke='#173a3c' stroke-width='2' stroke-linejoin='round'/>"
		+ "<path d='M35 2 L40 8 L35 7 L31 9 Z M15 9 L19 13 L15 12 L11 13 Z' fill='#ffffff'/>",
	"corner": "<path d='M2 38 V10 Q2 2 10 2 H38 V10 H14 Q10 10 10 14 V38 Z' fill='url(#copper)' stroke='#4a2410' stroke-width='1.6' stroke-linejoin='round'/>"
		+ "<path d='M5 36 V11 Q5 5 11 5 H36' fill='none' stroke='#f8d9aa' stroke-opacity='.75' stroke-width='1.2' stroke-linecap='round'/>"
		+ "<circle cx='9' cy='9' r='2.4' fill='#f6d9a8' stroke='#4a2410' stroke-width='.9'/>",
	"pedestal": "<ellipse cx='100' cy='66' rx='94' ry='15' fill='#4d4a3f' fill-opacity='.45'/>"
		+ "<path d='M8 38 L12 58 Q100 86 188 58 L192 38 Z' fill='url(#stone)' stroke='#6f695c' stroke-width='1.6' stroke-linejoin='round'/>"
		+ "<ellipse cx='100' cy='36' rx='92' ry='22' fill='#dcd5c5' stroke='#8f8878' stroke-width='1.6'/>"
		+ "<ellipse cx='100' cy='35' rx='78' ry='17' fill='#c9c2b1' stroke='#a29b8a' stroke-width='1.2'/>"
		+ "<path d='M30 50 Q40 60 52 63 M150 63 Q162 60 172 50 M96 68 L98 77' stroke='#8f8878' stroke-width='1.3' fill='none' stroke-linecap='round'/>"
		+ "<path d='M14 42 L10 16 L22 32 L26 8 L34 34 L44 20 L42 42 Z' fill='#6b9a2f' stroke='#3f6a18' stroke-width='1.2' stroke-linejoin='round'/>"
		+ "<path d='M186 42 L190 18 L178 32 L174 10 L166 34 L156 22 L158 42 Z' fill='#6b9a2f' stroke='#3f6a18' stroke-width='1.2' stroke-linejoin='round'/>",
	"hexmark": "<path d='M50 4 L90 27 V73 L50 96 L10 73 V27 Z' fill='none' stroke='#cdbd9f' stroke-width='5' stroke-linejoin='round'/>"
		+ "<path d='M50 20 L76 35 V65 L50 80 L24 65 V35 Z' fill='none' stroke='#cdbd9f' stroke-width='3' stroke-linejoin='round'/>"
		+ "<path d='M50 34 L62 50 L50 66 L38 50 Z' fill='#cdbd9f'/>",
}

static var _bodies: Dictionary[String, String] = {}
static var _textures: Dictionary[String, Texture2D] = {}


## Os ids que existem.
static func ids() -> Array[String]:
	return _all().keys()


## Quantas imagens estão guardadas agora (para os testes conferirem que o tamanho da janela não enche a guarda).
static func cached_count() -> int:
	return _textures.size()


static func has(id: String) -> bool:
	return _all().has(id)


## A caixa do desenho, em unidades dele.
static func box_of(id: String) -> Vector2:
	return SIZES.get(id, Vector2(BOX, BOX))


## O SVG completo de um desenho, ou vazio se não existe. O tamanho do SVG é a caixa dele.
static func svg(id: String) -> String:
	var body: String = _all().get(id, "")
	if body.is_empty():
		return ""
	var box: Vector2 = box_of(id)
	return "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 %s %s' width='%s' height='%s'>%s%s</svg>" % [box.x, box.y, box.x, box.y, DEFS, body]


## A textura do desenho para o lado maior de `side` px, rasterizada com sobra e guardada; nula se o desenho não existe.
static func texture(id: String, side: float) -> Texture2D:
	var source: String = svg(id)
	if source.is_empty():
		return null
	var wanted: int = maxi(MIN_RASTER_PX, ceili(side * RASTER_SCALE / float(RASTER_STEP_PX)) * RASTER_STEP_PX)
	var key: String = "%s@%d" % [id, wanted]
	if _textures.has(key):
		return _textures[key]
	var box: Vector2 = box_of(id)
	var made: Texture2D = rasterize(source, float(wanted) / maxf(box.x, box.y))
	_store(key, made)
	return made


## O SVG em textura, com `scale` vezes o tamanho escrito nele (e os mipmaps, para reduzir sem serrilhado); nula se o texto não é um SVG válido. Serve também ao que se desenha em tamanho de tela (títulos, placas).
static func rasterize(source: String, scale: float) -> Texture2D:
	var image: Image = Image.new()
	if image.load_svg_from_string(source, scale) != OK or image.is_empty():
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Põe a figura `id` no botão, à esquerda do texto, com `side` px de lado; a marca no botão diz qual é (a prévia sem janela lê a marca para redesenhar).
static func put_icon(button: Button, id: String, side: float) -> void:
	button.icon = texture(id, side)
	button.expand_icon = false
	button.add_theme_constant_override(&"icon_max_width", roundi(side))
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.set_meta(META_GLYPH, id)
	button.set_meta(META_GLYPH_PX, side)


## A textura de um fundo de `size` px (ver `backdrop_svg`), rasterizada com sobra e guardada; nula se o tipo não existe.
static func backdrop_texture(kind: String, size: Vector2) -> Texture2D:
	var wide: int = maxi(1, roundi(size.x))
	var high: int = maxi(1, roundi(size.y))
	var key: String = "%s#%dx%d" % [kind, wide, high]
	if _textures.has(key):
		return _textures[key]
	var source: String = backdrop_svg(kind, Vector2(float(wide), float(high)))
	if source.is_empty():
		return null
	var made: Texture2D = rasterize(source, RASTER_SCALE)
	_store(key, made)
	return made


## O SVG de um fundo que se estica ao tamanho do painel, em px: a faixa-título ("banner"), a placa de madeira com as folhas ("plaque") e os cantos de cobre de uma página ("brackets": o desenho tem `BRACKET_PAD_PX` a mais em volta; é o desenho que a prévia sem janela lê, pois na tela os cantos são quatro vezes o glifo `corner`, ver `Inventory2Ornaments.brackets`). Vazio se o tipo não existe.
static func backdrop_svg(kind: String, size: Vector2) -> String:
	match kind:
		"banner":
			return _sized(size, _banner(size))
		"plaque":
			return _sized(size, _plaque(size))
		"brackets":
			return _sized(size + Vector2(BRACKET_PAD_PX, BRACKET_PAD_PX) * 2.0, _brackets(size))
	return ""


static func _store(key: String, made: Texture2D) -> void:
	if made == null:
		return
	if _textures.size() >= MAX_CACHED:
		_textures.clear()
	_textures[key] = made


static func _sized(size: Vector2, body: String) -> String:
	return "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 %s %s' width='%s' height='%s'>%s%s</svg>" % [size.x, size.y, size.x, size.y, DEFS, body]


## A faixa-título: verde-azulada, a ponta esquerda redonda com o disco do emblema e a direita puxada em bico para baixo.
static func _banner(size: Vector2) -> String:
	var w: float = size.x
	var h: float = size.y
	var r: float = h * 0.5
	var tail: float = minf(40.0, w * 0.2)
	var shape: String = "M %s 2 H %s C %s 2 %s %s %s %s H %s A %s %s 0 0 1 %s 2 Z" % [r, w - tail - 4.0, w - tail * 0.5, w - 6.0, h * 0.4, w - 2.0, h - 2.0, r, r - 2.0, r - 2.0, r]
	return "<path d='%s' fill='url(#bannerg)' stroke='#0a3335' stroke-width='2.5' stroke-linejoin='round'/>" % shape \
		+ "<path d='M %s 5.5 H %s' stroke='#7fd0c4' stroke-opacity='.4' stroke-width='2' stroke-linecap='round'/>" % [r + 4.0, w - tail - 8.0] \
		+ "<circle cx='%s' cy='%s' r='%s' fill='#093a3c' stroke='#3f9a8f' stroke-width='1.6'/>" % [r, r, r - 5.0]


## A placa de madeira com um ramo de oliveira de cada lado, saindo de trás dela.
static func _plaque(size: Vector2) -> String:
	var w: float = size.x
	var h: float = size.y
	var room: float = minf(54.0, w * 0.3)
	var left: float = room - 8.0
	var right: float = w - room + 8.0
	var sprig: String = _sprig()
	return "<g transform='translate(%s %s)'>%s</g>" % [left + 2.0, h * 0.5, sprig] \
		+ "<g transform='translate(%s %s) scale(-1 1)'>%s</g>" % [right - 2.0, h * 0.5, sprig] \
		+ "<rect x='%s' y='3' width='%s' height='%s' rx='10' fill='url(#plank)' stroke='#2a1006' stroke-width='2.5'/>" % [left, right - left, h - 6.0] \
		+ "<rect x='%s' y='6.5' width='%s' height='%s' rx='7' fill='none' stroke='#d19a5c' stroke-opacity='.45' stroke-width='1.2'/>" % [left + 3.0, right - left - 6.0, h - 13.0]


## Um ramo que sai da origem para a esquerda e para cima: o talo e as folhas.
static func _sprig() -> String:
	var stem: String = "<path d='M0 0 Q-20 3 -44 -12' fill='none' stroke='#566f17' stroke-width='2.6' stroke-linecap='round'/>"
	var leaves: String = ""
	for leaf: Vector3 in [Vector3(-9.0, -5.5, -35.0), Vector3(-10.0, 6.0, 30.0), Vector3(-21.0, -8.5, -42.0), Vector3(-21.0, 6.5, 22.0), Vector3(-32.0, -13.0, -55.0), Vector3(-32.0, 1.5, 8.0), Vector3(-42.0, -18.0, -75.0)]:
		leaves += "<ellipse cx='%s' cy='%s' rx='9' ry='3.8' transform='rotate(%s %s %s)' fill='url(#leaf)' stroke='#566f17' stroke-width='.8'/>" % [leaf.x, leaf.y, leaf.z, leaf.x, leaf.y]
	return stem + leaves


## Os quatro cantos de cobre de uma página de `size` px, no desenho com a margem em volta.
static func _brackets(size: Vector2) -> String:
	var pad: float = BRACKET_PAD_PX
	var corner: String = BODIES["corner"]
	var out: String = ""
	for flip: Vector2 in [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
		var x: float = pad - BRACKET_OUT_PX if flip.x > 0.0 else pad + size.x + BRACKET_OUT_PX
		var y: float = pad - BRACKET_OUT_PX if flip.y > 0.0 else pad + size.y + BRACKET_OUT_PX
		out += "<g transform='translate(%s %s) scale(%s %s)'>%s</g>" % [x, y, flip.x, flip.y, corner]
	return out


## Um cubo em perspectiva isométrica: o tampo, a face da esquerda e a da direita (os pontos de cima, do meio e de baixo vêm de `center`).
static func _cube(center: Vector2, top: String, left: String, right: String) -> String:
	var a: float = 11.0
	var b: float = 6.5
	var e: float = 13.0
	var x: float = center.x
	var y: float = center.y
	var edge: String = "stroke='#4a4438' stroke-width='1.3' stroke-linejoin='round'"
	return "<polygon points='%s,%s %s,%s %s,%s %s,%s' fill='%s' %s/>" % [x - a, y, x, y + b, x, y + b + e, x - a, y + e, left, edge] \
		+ "<polygon points='%s,%s %s,%s %s,%s %s,%s' fill='%s' %s/>" % [x, y + b, x + a, y, x + a, y + e, x, y + b + e, right, edge] \
		+ "<polygon points='%s,%s %s,%s %s,%s %s,%s' fill='%s' %s/>" % [x, y - b, x + a, y, x, y + b, x - a, y, top, edge]


## A lâmina em pé, com guarda, cabo e botão; `fill` e `edge` são o enchimento e o contorno da lâmina.
static func _blade(fill: String, edge: String) -> String:
	return "<path d='M29 9 L32 2.5 L35 9 V37 H29 Z' fill='%s' stroke='%s' stroke-width='1.4' stroke-linejoin='round'/>" % [fill, edge] \
		+ "<path d='M32 5 V36' stroke='#ffffff' stroke-opacity='.6' stroke-width='1'/>" \
		+ "<rect x='22' y='37' width='20' height='5' rx='2.2' fill='url(#amber)' stroke='#8a5a12' stroke-width='1.3'/>" \
		+ "<rect x='29.2' y='42' width='5.6' height='11' rx='2' fill='url(#dbrown)' stroke='#3a2210' stroke-width='1.2'/>" \
		+ "<circle cx='32' cy='56' r='3.6' fill='url(#amber)' stroke='#8a5a12' stroke-width='1.2'/>"


## A lâmina inclinada `degrees` graus em torno do centro da caixa.
static func _tilted(blade: String, degrees: float) -> String:
	return "<g transform='translate(32 32) rotate(%s) scale(1.08) translate(-32 -32)'>%s</g>" % [degrees, blade]


static func _all() -> Dictionary[String, String]:
	if _bodies.is_empty():
		_bodies.assign(BODIES)
		var steel: String = _blade("url(#steel)", "#4a5a66")
		_bodies["swords"] = _tilted(steel, -45.0) + _tilted(steel, 45.0)
		_bodies["sword"] = _tilted(_blade("url(#gold)", "#8a5a12"), 45.0)
		var light: String = "#f4eedc"
		_bodies["cubes"] = _cube(Vector2(19.0, 40.0), light, "#c9bfa6", "#a69b82") + _cube(Vector2(43.0, 40.0), light, "#c9bfa6", "#a69b82") + _cube(Vector2(31.0, 26.0), light, "#c9bfa6", "#a69b82")
	return _bodies
