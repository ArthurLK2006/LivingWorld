class_name CombatHudView
extends Control
## A TELA do combate do jogador (LW-151, tarefa C-5): só LÊ a ponte (`peek_combat_hud`, UMA vez por quadro) e desenha o que o `CombatHudModel` calcula. Embaixo no centro: a barra de ESTAMINA, o nome da arma ao lado e a barra de HABILIDADES (um espaço por habilidade regular, com a tecla, o nome, o custo e o estado: pronta, sem estamina ou em curso, com o progresso do golpe).
## Em cima no centro: o painel do ALVO (nome, vida, "caído, volta em N s" e o ataque automático) ou, sem alvo, a dica de selecionar. O controlador da C-4 pede o aviso curto de RECUSA com `show_refusal` (some em `REFUSAL_SECONDS`).
## NÃO trata entrada nem tem regra do combate (todo o controle é do controlador) e NUNCA pega o mouse: todo `Control` daqui ignora o mouse, senão os cliques não chegariam ao controlador. Some inteira quando a leitura não é ok (sem jogo ou sem combate) e enquanto a cena a bloqueia com um painel aberto (`set_blocked`: mercado, oficina ou mochila; os painéis ficam numa camada acima e a tela não deve aparecer ao redor deles). Nós criados em código, sem cena; textos só por chave (`UiText`). Nasce escondida; `setup` só uma vez, com a tela já na árvore.

## Valores [HIP]: quanto o aviso de recusa fica na tela (s), margens e tamanhos (px), o passo das barras e o desenho do texto.
const REFUSAL_SECONDS: float = 2.0
const MARGIN_PX: int = 12
const GAP_PX: int = 12
const BAR_STEP: float = 0.001
const BAR_HEIGHT_PX: float = 14.0
const STAMINA_BAR_WIDTH_PX: float = 200.0
const TARGET_BAR_WIDTH_PX: float = 260.0
const SLOT_WIDTH_PX: float = 150.0
const SLOT_BAR_HEIGHT_PX: float = 8.0
const FONT_SIZE: int = 16
const OUTLINE_PX: int = 4
const COLOR_OUTLINE: Color = Color(0.0, 0.0, 0.0)
## Só números e pontuação (as frases moram nas chaves): "72 / 100" e "[1] nome". Sem tecla na ação: `NO_KEY`.
const VALUE_FORMAT: String = "%d / %d"
const TITLE_FORMAT: String = "[%s] %s"
const SEPARATOR: String = " · "
const NO_KEY: String = "?"
## As ações das teclas dos espaços, na ordem (1 a 4): uma habilidade além do quarto espaço não é desenhada.
const SKILL_ACTIONS: Array[StringName] = [InputActions.COMBAT_SKILL_1, InputActions.COMBAT_SKILL_2, InputActions.COMBAT_SKILL_3, InputActions.COMBAT_SKILL_4]
## Chaves de texto usadas aqui (as frases moram em data/text/pt_br.json). A recusa é `KEY_REFUSAL_PREFIX` + o código em minúsculas, ou `KEY_REFUSAL_OTHER`.
const KEY_STAMINA: String = "ui.combat.stamina"
const KEY_AUTO_ON: String = "ui.combat.auto_on"
const KEY_AUTO_OFF: String = "ui.combat.auto_off"
const KEY_FALLEN: String = "ui.combat.target_fallen"
const KEY_HINT: String = "ui.combat.hint_select"
const KEY_COST: String = "ui.combat.skill_cost"
const KEY_READY: String = "ui.combat.skill_ready"
const KEY_NO_STAMINA: String = "ui.combat.skill_no_stamina"
const KEY_ACTIVE: String = "ui.combat.skill_active"
const KEY_REFUSAL_PREFIX: String = "ui.combat.refuse."
const KEY_REFUSAL_OTHER: String = "ui.combat.refuse.other"
## O texto e a cor de cada estado, na ordem de `CombatHudModel.SkillState` (pronta, sem estamina, em curso); tests/unit/test_combat_hud_view.gd confere que cada estado tem os dois.
const STATE_KEYS: Array[String] = [KEY_READY, KEY_NO_STAMINA, KEY_ACTIVE]
const STATE_COLORS: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.6, 0.6, 0.6), Color(1.0, 0.85, 0.4)]
## Nomes fixos dos nós (os testes os procuram por eles).
const TOP_NAME: String = "CombatTop"
const HINT_NAME: String = "SelectHint"
const TARGET_BOX_NAME: String = "TargetBox"
const TARGET_NAME: String = "TargetName"
const TARGET_BAR_NAME: String = "TargetBar"
const TARGET_VALUE_NAME: String = "TargetValue"
const FALLEN_NAME: String = "TargetFallen"
const AUTO_NAME: String = "TargetAuto"
const BOTTOM_NAME: String = "CombatBottom"
const REFUSAL_NAME: String = "Refusal"
const STATUS_NAME: String = "StatusRow"
const STAMINA_CAPTION_NAME: String = "StaminaCaption"
const STAMINA_BAR_NAME: String = "StaminaBar"
const STAMINA_VALUE_NAME: String = "StaminaValue"
const WEAPON_NAME: String = "WeaponName"
const SPECIAL_NAME: String = "SpecialActive"
const SKILLS_NAME: String = "SkillRow"
const SLOT_NAME: String = "Slot%d"
const SLOT_COLUMN_NAME: String = "SlotColumn"
const SLOT_TITLE_NAME: String = "SlotTitle"
const SLOT_DETAIL_NAME: String = "SlotDetail"
const SLOT_BAR_NAME: String = "SlotProgress"


## Os nós de um espaço da barra de habilidades.
class SlotNodes:
	extends RefCounted

	var box: PanelContainer
	var title: Label
	var detail: Label
	var bar: ProgressBar


var _bridge: SimBridge
var _texts: UiText
var _actor_id: int = IdGenerator.NO_ID
var _is_blocked: bool = false
var _refusal_left_s: float = 0.0
var _key_labels: Array[String] = []
var _slots: Array[SlotNodes] = []
var _stamina_bar: ProgressBar
var _stamina_value: Label
var _weapon_label: Label
var _special_label: Label
var _refusal_label: Label
var _hint_label: Label
var _target_box: VBoxContainer
var _target_name: Label
var _target_bar: ProgressBar
var _target_value: Label
var _fallen_label: Label
var _auto_label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_process(false)


## Liga a tela à ponte, aos textos e ao jogador (`actor_id`), cria os nós e lê a ponte já uma vez. Ponte ou textos nulos: push_error e falso.
func setup(bridge: SimBridge, texts: UiText, actor_id: int) -> bool:
	if bridge == null or texts == null:
		push_error("CombatHudView.setup: ponte ou textos nulos; esperado os dois.")
		return false
	_bridge = bridge
	_texts = texts
	_actor_id = actor_id
	_build()
	set_process(true)
	refresh()
	return true


## Lê a ponte UMA vez e reescreve a tela com o que o modelo calcula (leitura que não vale: a tela some). Bloqueada (`set_blocked`): some e NÃO lê a ponte.
func refresh() -> void:
	if _bridge == null:
		return
	if _is_blocked:
		visible = false
		return
	var model: CombatHudModel = CombatHudModel.build(_bridge.peek_combat_hud(_actor_id))
	visible = model.is_visible
	if not model.is_visible:
		return
	_apply_status(model)
	_apply_skills(model)
	_apply_target(model)


## Bloqueada pela cena (mercado, oficina ou mochila abertos): a tela some na hora e não lê a ponte enquanto durar; ao desbloquear lê uma vez e volta ao normal (aparece ou some pela leitura). Antes do `setup` só guarda o pedido.
func set_blocked(is_blocked: bool) -> void:
	_is_blocked = is_blocked
	refresh()


## O aviso curto da recusa de um comando do combate (`code` é o da recusa, ex.: COMBAT_NO_STAMINA): o texto de `KEY_REFUSAL_PREFIX` + o código em minúsculas; código sem texto, o genérico. Some em `REFUSAL_SECONDS`.
func show_refusal(code: String) -> void:
	if _texts == null:
		return
	var key: String = KEY_REFUSAL_PREFIX + code.to_lower()
	_refusal_label.text = _texts.get_text(key if _texts.has_key(key) else KEY_REFUSAL_OTHER)
	_refusal_label.visible = true
	_refusal_left_s = REFUSAL_SECONDS


func _process(delta: float) -> void:
	if _refusal_left_s > 0.0:
		_refusal_left_s -= delta
		_refusal_label.visible = _refusal_left_s > 0.0
	refresh()


func _apply_status(model: CombatHudModel) -> void:
	_stamina_bar.value = model.stamina_fraction
	_stamina_value.text = VALUE_FORMAT % [model.stamina, model.stamina_max]
	_weapon_label.text = _texts.get_text(model.weapon_name_key)
	_special_label.visible = model.special_active


func _apply_skills(model: CombatHudModel) -> void:
	for index: int in _slots.size():
		var is_used: bool = index < model.skills.size()
		_slots[index].box.visible = is_used
		if is_used:
			_apply_slot(_slots[index], model.skills[index])


func _apply_slot(nodes: SlotNodes, row: CombatHudModel.SkillRow) -> void:
	nodes.title.text = TITLE_FORMAT % [_key_labels[row.slot - 1], _texts.get_text(row.name_key)]
	var cost: String = _texts.get_text(KEY_COST, {"cost": row.stamina_cost})
	nodes.detail.text = cost + SEPARATOR + _texts.get_text(STATE_KEYS[row.state])
	nodes.bar.visible = row.has_progress
	nodes.bar.value = row.progress
	nodes.box.modulate = STATE_COLORS[row.state]


func _apply_target(model: CombatHudModel) -> void:
	_hint_label.visible = model.show_select_hint
	_target_box.visible = model.has_target
	if not model.has_target:
		return
	_target_name.text = _texts.get_text(model.target_name_key)
	_target_bar.value = model.target_hp_fraction
	_target_value.text = VALUE_FORMAT % [model.target_hp, model.target_hp_max]
	_fallen_label.visible = model.target_fallen
	if model.target_fallen:
		_fallen_label.text = _texts.get_text(KEY_FALLEN, {"seconds": model.target_respawn_seconds})
	_auto_label.text = _texts.get_text(KEY_AUTO_ON if model.auto_attack_on else KEY_AUTO_OFF)


## O que a tela cobre: o painel do alvo (em cima no centro) e o da estamina e das habilidades (embaixo no centro); cada um cresce para os lados (e o de baixo para cima) conforme o texto.
func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_read_key_labels()
	_build_top()
	_build_bottom()


func _build_top() -> void:
	var top: VBoxContainer = VBoxContainer.new()
	_adopt(self, top, TOP_NAME)
	_hint_label = _add_label(top, HINT_NAME)
	_hint_label.text = _texts.get_text(KEY_HINT)
	_target_box = VBoxContainer.new()
	_adopt(top, _target_box, TARGET_BOX_NAME)
	_target_name = _add_label(_target_box, TARGET_NAME)
	_target_bar = _add_bar(_target_box, TARGET_BAR_NAME, TARGET_BAR_WIDTH_PX, BAR_HEIGHT_PX)
	_target_value = _add_label(_target_box, TARGET_VALUE_NAME)
	_fallen_label = _add_label(_target_box, FALLEN_NAME)
	_auto_label = _add_label(_target_box, AUTO_NAME)
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, MARGIN_PX)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _build_bottom() -> void:
	var bottom: VBoxContainer = VBoxContainer.new()
	_adopt(self, bottom, BOTTOM_NAME)
	_refusal_label = _add_label(bottom, REFUSAL_NAME)
	_refusal_label.visible = false
	var status: HBoxContainer = _add_row(bottom, STATUS_NAME)
	_add_label(status, STAMINA_CAPTION_NAME).text = _texts.get_text(KEY_STAMINA)
	_stamina_bar = _add_bar(status, STAMINA_BAR_NAME, STAMINA_BAR_WIDTH_PX, BAR_HEIGHT_PX)
	_stamina_value = _add_label(status, STAMINA_VALUE_NAME)
	_weapon_label = _add_label(status, WEAPON_NAME)
	_special_label = _add_label(status, SPECIAL_NAME)
	_special_label.text = _texts.get_text(KEY_ACTIVE)
	_special_label.modulate = STATE_COLORS[CombatHudModel.SkillState.ACTIVE]
	var skills: HBoxContainer = _add_row(bottom, SKILLS_NAME)
	for number: int in range(1, SKILL_ACTIONS.size() + 1):
		_slots.append(_build_slot(skills, number))
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, MARGIN_PX)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _build_slot(parent: Node, number: int) -> SlotNodes:
	var nodes: SlotNodes = SlotNodes.new()
	nodes.box = PanelContainer.new()
	_adopt(parent, nodes.box, SLOT_NAME % number)
	nodes.box.custom_minimum_size = Vector2(SLOT_WIDTH_PX, 0.0)
	var column: VBoxContainer = VBoxContainer.new()
	_adopt(nodes.box, column, SLOT_COLUMN_NAME)
	nodes.title = _add_label(column, SLOT_TITLE_NAME)
	nodes.detail = _add_label(column, SLOT_DETAIL_NAME)
	nodes.bar = _add_bar(column, SLOT_BAR_NAME, 0.0, SLOT_BAR_HEIGHT_PX)
	return nodes


## O texto da tecla de cada espaço, lido do InputMap (primeira palavra do texto do evento, ex.: "1", como o HUD e a InteractionView fazem; `as_text_physical_keycode` só existe no evento de tecla, e escrever o tipo dele no código é o que tools/check_input_keys proíbe).
func _read_key_labels() -> void:
	_key_labels.clear()
	for action: StringName in SKILL_ACTIONS:
		_key_labels.append(_key_label(action))


func _key_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return NO_KEY
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	return events[0].as_text().get_slice(" ", 0) if not events.is_empty() else NO_KEY


## Põe o nó sob `parent` com o nome fixo e SEM pegar o mouse (os cliques têm de chegar ao controlador).
func _adopt(parent: Node, node: Control, node_name: String) -> void:
	node.name = node_name
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)


func _add_row(parent: Node, row_name: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	_adopt(parent, row, row_name)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", GAP_PX)
	return row


func _add_label(parent: Node, label_name: String) -> Label:
	var label: Label = Label.new()
	_adopt(parent, label, label_name)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_constant_override("outline_size", OUTLINE_PX)
	label.add_theme_color_override("font_outline_color", COLOR_OUTLINE)
	return label


func _add_bar(parent: Node, bar_name: String, width_px: float, height_px: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	_adopt(parent, bar, bar_name)
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = BAR_STEP
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width_px, height_px)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return bar
