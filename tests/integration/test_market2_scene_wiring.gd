extends Inventory2SceneBase
## A tela de mercado que a CENA PRINCIPAL monta: a do estilo B (`Market2View`); a anterior só com `LW_MARKET_CLASSIC=1`.

const MARKET_CLASSIC_ENV: String = "LW_MARKET_CLASSIC"
const MARKET_VIEW_NAME: String = "MarketView"

var _had_market_env: bool = false
var _old_market_env: String = ""


func before_each() -> void:
	super()
	_had_market_env = OS.has_environment(MARKET_CLASSIC_ENV)
	_old_market_env = OS.get_environment(MARKET_CLASSIC_ENV)
	OS.unset_environment(MARKET_CLASSIC_ENV)


func after_each() -> void:
	if _had_market_env:
		OS.set_environment(MARKET_CLASSIC_ENV, _old_market_env)
	else:
		OS.unset_environment(MARKET_CLASSIC_ENV)
	await super()


func test_the_game_mounts_the_market_screen_in_the_b_style() -> void:
	await _enter()
	assert_true(_main.get_node(MARKET_VIEW_NAME) is Market2View, "O mercado do jogo é o do estilo B.")


func test_the_variable_brings_the_previous_market_screen_back() -> void:
	OS.set_environment(MARKET_CLASSIC_ENV, "1")
	await _enter()
	var view: Node = _main.get_node(MARKET_VIEW_NAME)
	assert_true(view is MarketView and not view is Market2View, "Com a variável, a tela anterior.")
