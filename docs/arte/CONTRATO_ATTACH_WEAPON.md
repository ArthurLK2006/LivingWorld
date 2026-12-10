# Contrato do encaixe de arma do montador (ART-14a)

**Status:** implementado no ramo `art-14a-attach-weapon` (empilhado em `art-13b-guerreira-pecas`), à espera da revisão do Maestro. Só apresentação e só aditivo: `build`, `swap_part`, `play`, `is_playing`, `current_clip` e `set_paint` do `CharacterAssembler` seguem como estão (o `clear()` só passa a soltar também a arma presa), e os NPCs e as figuras atuais não mudam. Nada liga a arma ao jogo; sem máquina de estados, sem clipe novo e sem trava de chão (são PRs próprios). A frase "o `CharacterAssembler` NÃO muda" do contrato da figura inteira (entrega 6, `docs/modules/presentation.md`) vale para aquela entrega e para o Ice Warrior; este contrato é das peças modulares, e o parágrafo novo de `docs/modules/presentation.md` (incluído neste PR com o aval do Maestro, só ele) registra a ressalva.

## O que é
O `CharacterAssembler` passa a prender UMA arma rígida (malha separada, sem esqueleto; a da guerreira é `assets/characters/lwae/guerreira/espada_larga.glb`) a um osso do esqueleto montado, lendo um arquivo de dados que fica ao lado do ativo.

## API (`src/presentation/world_view/characters/`)
- `CharacterAssembler.attach_weapon(scene_path: String, attach: WeaponAttach) -> bool`: um `BoneAttachment3D` de nome `WeaponAttachment`, filho do esqueleto, com `bone_name = attach.bone` e a cena `res://` da arma por filha, com `transform = attach.transform` (malha da arma -> osso). O mundo da arma é a pose do osso no mundo x `attach.transform` (os testes conferem com tolerância de 1e-4, no idle e no walk). A arma acompanha a escala do personagem.
- `detach_weapon()` tira a arma (sem arma, não faz nada) e `has_weapon()` diz se há uma.
- Prender de novo troca a arma anterior, só depois de a nova estar pronta. `clear()` e `build()` removem a arma sem deixar nó órfão.
- Falso, sem exceção e SEM mudar o que já está preso, se: não há personagem montado; `attach` é nulo; o caminho não é `res://` (AGENTS 4.16); a cena não carrega ou a raiz dela não é 3D; o osso não existe no esqueleto.
- Atenção: `CharacterPainter.apply` percorre toda malha sob o montador (`CharacterSceneLoader.meshes_of`), inclusive a da arma já presa, e pinta as de material conhecido pela paleta. Para a arma ficar de fora da pintura, pinte ANTES de prender.
- O dado é o `WeaponAttach` (`RefCounted`: `bone: StringName` e `transform: Transform3D`). `WeaponAttach.load_file(path)` e `WeaponAttach.from_json(text, label)` devolvem `WeaponAttach.LoadResult` (`result: Result` e `attach: WeaponAttach`), no padrão do `CharacterCatalog`: a falha traz o código `WEAPON_ATTACH_INVALID` e a mensagem no formato "arquivo | item | campo | mensagem", o encaixe da falha é vazio, e nada lança erro; este código não escreve no log (só o próprio motor avisa dos literais `0e999` e `1e999`, ver Testes).

## Formato do arquivo (versão 1, fechada)
Ao lado do ativo: `<arma>.attach.json`. Para a espada da guerreira, `assets/characters/lwae/guerreira/espada_larga.attach.json`:
```json
{
	"version": 1,
	"bone": "hand_r",
	"transform": [
		0.191846, -0.021585, 0.981188, -0.022741,
		0.966675, 0.176837, -0.185118, 0.066642,
		-0.169515, 0.984003, 0.054792, 0.000587,
		0.0, 0.0, 0.0, 1.0
	]
}
```
- `version`: inteiro, igual a 1. `bone`: texto não vazio, o nome do osso do esqueleto. Chave desconhecida é erro (o encaixe por clipe, `per_clip`, fica para a versão 2).
- `transform`: exatamente 16 números finitos e dentro do float de 32 bits (módulo até 3,4e38), 4 linhas de 4 em ordem de linha, a matriz 3x4 da malha da arma para o osso mais a última linha exata 0, 0, 0, 1. Leitura: `Transform3D(Basis(Vector3(m0, m4, m8), Vector3(m1, m5, m9), Vector3(m2, m6, m10)), Vector3(m3, m7, m11))` (a convenção está provada em `tests/unit/test_character_pieces_guerreira.gd`).
- A base 3x3 é uma rotação: colunas de comprimento 1 e perpendiculares, determinante +1, tolerância [HIP] de 1e-3 (os números têm 6 casas). Escala, cisalhamento e espelho são recusados.
- Os números da espada são a empunhadura de porte (`CARRY`) medida nas peças reais da guerreira: o cabo atravessa o oco do punho fechado (a curvatura dos dedos é a mesma em todos os clipes da UAL, por isso UM encaixe por arma serve a todos). A direção da lâmina no mundo depende do braço de cada clipe: parada (idle, `Sword_Idle`) ela vai para a frente e um pouco para cima; no walk e no jog crus o braço balança e a espada cruza o corpo, por isso o andar e o correr armados serão compostos na entrega da máquina de estados (ART-14c), e não com outro encaixe.

## Testes
`tests/unit/test_weapon_attach.gd` (sem janela, com os ativos reais): o arquivo entregue vale `CARRY`; cada recusa de validação (versão, osso, quantidade e tipo dos números, NaN, infinito e fora do float de 32 bits, última linha errada nas três posições, base com escala, cisalhada ou espelhada, com os dois lados da tolerância de 1e-3, chave extra, JSON inválido, raiz que não é objeto); a estrutura do encaixe; a pose da espada em idle e walk; as recusas sem efeito (inclusive o caminho que não é `res://` com uma cena 3D válida servida pela memória e a cena que não é 3D); a troca; `detach_weapon`; `build()` e `clear()` sem nó órfão, e o `build()` que falha mantendo personagem e arma; e a não-regressão do personagem sem arma. NaN e infinito só chegam por texto como `0e999` e `1e999`, e o motor avisa "Exponent too high" em cada um (o teste declara os avisos).
