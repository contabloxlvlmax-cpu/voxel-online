# Voxel Online: base de MMORPG em Godot 4.5

Uma base de MMORPG para celular: personagens voxel chibi, câmera isométrica, joystick e botões de habilidade, 6 classes, monstros, missão, XP/nível, chat e **online** (servidor + vários jogadores).

**Quase tudo é editado em arquivos `.json`, sem programar:** skins, personagens, classes, habilidades, monstros e o mapa.

![tela de classes](docs/selecao.png)
![jogo](docs/combate.png)

---

## 1. Como abrir e testar

**No PC (recomendado para editar):**
1. Baixe o Godot **4.5** (versão padrão, não a .NET) em https://godotengine.org/download
2. Abra o Godot, clique em **Importar**, escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para jogar.

**No celular (Android):**
- Instale o editor do Godot para Android (Play Store ou site oficial), copie esta pasta para o celular, importe o `project.godot` e aperte Play. Ou exporte um APK (seção 8).

**Controles:**
- No celular: joystick à esquerda, botões à direita (ATACAR, 3 habilidades, SUPREMA, ESQUIVA, POÇÃO). Segure ATACAR para atacar sem parar.
- No PC: WASD ou setas para andar, Espaço para atacar, 1/2/3 para as habilidades, R para a suprema, Shift para a esquiva e Q para a poção. O mouse também funciona nos botões da tela.

---

## 2. Pastas

```
data/
  classes/   uma classe por arquivo (status, habilidades, suprema, skins)
  skins/     a aparência de cada personagem (herói, monstro, NPC)
  monstros/  vida, dano, XP... de cada monstro
  mapas/     o mapa, desenhado com letras
assets/modelos/  coloque aqui modelos .glb do Blockbench (opcional)
scripts/     o código (GDScript)
             montador_mapa.gd = desenha o cenário; construtor.gd = junta tudo em poucas malhas (leve no celular)
             icones.gd = ícones desenhados por código; minimapa.gd = minimapa redondo
scenes/      menu, seleção de classe e mundo
```

Arquivo novo em `data/` aparece no jogo sozinho, sem mexer no código.

---

## 3. Criar uma SKIN (aparência)

Copie `data/skins/guardiao.json`, renomeie (ex.: `guardiao_dourado.json`) e edite. Os campos:

```json
{
 "nome": "Guardião Dourado",
 "escala": 1.0,
 "paleta": { "c": "#e9cf7a", "s": "#f0c18e", "b": "#ffffff", "o": "#22324f" },
 "cabeca": {
   "cor": "#e9cf7a",
   "frente": [
     "cccccccc",
     "cccccccc",
     "cssssssc",
     "sbossobs",
     "ssssssss",
     "cssssssc",
     "cccccccc",
     "cccccccc" ]
 },
 "corpo":  { "cor": "#2b4aa8", "cinto": "#6b4a2a", "frente": ["..."] },
 "bracos": { "cor": "#c9ccd6", "maos": "#7a5a3a", "ombreira": "#e0c060" },
 "pernas": { "cor": "#2b3550", "botas": "#5a3d22" },
 "acessorios": [
   { "parte": "cabeca", "pos": [0, 0.66, 0], "tam": [0.86, 0.22, 0.78], "cor": "#cfd2dc" }
 ],
 "arma":   { "tipo": "espada", "cor": "#dfe3ea", "detalhe": "#e0b040", "cabo": "#6b4a2a" },
 "escudo": { "cor": "#2b4aa8", "borda": "#e0b040" }
}
```

- **paleta:** cada letra vira uma cor.
- **frente / tras / lados / topo:** um desenho em pixel art feito de letras, que é pintado naquela face do bloco. Cada linha de texto é uma linha de pixels. Use `.` para pixel transparente (aparece a cor do bloco). Funciona na `cabeca`, no `corpo`, no `escudo` e em qualquer acessório (`frente`).
- **acessorios:** blocos extras como chapéu, chifres, capa, barba ou orelhas.
  - `parte`: `cabeca`, `corpo`, `braco_e`, `braco_d`, `perna_e`, `perna_d` ou `raiz`.
  - `pos`: posição em metros, relativa à parte.
  - `tam`: tamanho.
  - `rot`: rotação em graus.
  - `brilho: true`: o bloco brilha.
- **arma.tipo:** `espada`, `machado`, `cajado`, `maca`, `adaga` ou `arco`. Com `"duplo": true` ele segura uma em cada mão.
- **escala:** 1.0 é o normal. O chefe goblin usa 1.35.

Para a skin aparecer na tela de classes, coloque o nome do arquivo na lista `skins` da classe:
```json
"skins": ["guardiao", "guardiao_rubi", "guardiao_dourado"]
```
O jogador troca com as setas `<` `>` embaixo do herói. No online, todo mundo vê a skin que você escolheu.

**Modelo do Blockbench (opcional):** se quiser um modelo mais detalhado, faça no Blockbench (gratuito), exporte como **glTF (.glb)**, coloque em `assets/modelos/` e adicione na skin:
```json
"modelo": "res://assets/modelos/meu_heroi.glb"
```
Com modelo, a animação de andar/atacar procedural não é usada. Anime no próprio Blockbench, ou use os blocos.

---

## 4. Criar uma CLASSE

Copie `data/classes/guardiao.json`. Os campos principais:

- **stats:** `vida`, `mana`, `dano`, `velocidade`, `alcance`, `ataque` (`"corpo"` ou `"projetil"`), `recarga_ataque` e `cor_projetil`.
- **atributos:** valores de 0 a 100, só para as barras da tela de classes.
- **habilidades:** exatamente 3. **suprema:** 1.
- **ordem:** posição na lista de classes.

### Habilidades (sem programar)

Toda habilidade tem `tipo`, `nome`, `descricao`, `custo_mp`, `recarga` (segundos) e `cor`. Opcional: `icone` (espada, area, projetil, investida, cura, buff, estrela, machado...).

| tipo | o que faz | campos úteis |
|---|---|---|
| `area` | dano em volta (ou à frente) | `raio`, `dano`, `deslocamento`, `atordoa`, `repeticoes`, `intervalo` |
| `projetil` | atira algo | `dano`, `velocidade`, `alcance`, `tamanho`, `perfura`, `raio_impacto`, `atordoa` |
| `investida` | avança (ou recua) | `distancia`, `dano`, `para_tras`, `raio_impacto`, `dano_impacto` |
| `cura` | cura | `cura` (0.35 = 35% da vida) |
| `buff` | efeito temporário | `buff`: {`dano`, `velocidade`, `reducao`, `roubo_vida`}, `duracao` |

Nesses campos:
- `dano` é um multiplicador do dano do herói (1.5 = 150%).
- `atordoa` é a duração do atordoamento, em segundos.
- Dá para misturar: uma `area` com `cura` e `buff`, por exemplo.

### Efeitos visuais (sem programar)

Cada habilidade pode escolher o efeito que aparece na tela com o campo `"efeito"`, e a cor dele vem do campo `"cor"`:

| efeito | como fica |
|---|---|
| `giro` | redemoinho de cortes em volta do herói |
| `onda` | anel de choque que se espalha pelo chão |
| `explosao` | bola de fogo com fumaça e tremor de tela |
| `gelo` | espinhos de cristal saindo do chão |
| `chuva` | meteoros caindo na área |
| `chuva_flechas` | flechas caindo do céu |
| `salto` | herói pula em arco e racha o chão ao cair |
| `rastro` | rastro de vento atrás do herói |
| `teleporte` | some numa coluna de luz e reaparece |
| `cura` | partículas subindo + cruz de luz |
| `aura` | aura que acompanha o herói enquanto o buff dura |
| `escudo` | domo de energia em volta do herói |
| `milagre` | pilar de luz enorme + cruzes |
| `cortes` | vários cortes rápidos em volta (Mil Cortes) |

Para projéteis, o campo `"visual"` escolhe o formato: `fogo`, `flecha`, `martelo`, `arcano` ou `orbe`.
O ataque básico usa `stats.visual_projetil` (classes que atiram) ou `stats.cor_corte` (cor do corte corpo a corpo).
A suprema sempre ganha um clarão na tela e tremor extra.

Exemplo:
```json
{"tipo": "area", "nome": "Nova de Gelo", "raio": 4, "dano": 1.4, "atordoa": 1.5,
 "efeito": "gelo", "cor": "#8fdcff", "custo_mp": 20, "recarga": 8}
```

Os efeitos ficam todos em `scripts/efeitos.gd`. Para criar um novo, faça uma função nova e acrescente o nome dela no `match` de `tocar()`.

---

## 5. Criar um MONSTRO

`data/monstros/goblin.json`:
```json
{ "nome": "Goblin", "nivel": 1, "skin": "goblin", "vida": 45, "dano": 6,
  "velocidade": 2.8, "xp": 22, "ouro": 6, "alcance": 1.3, "visao": 8, "recarga": 1.4 }
```
A aparência é uma skin normal, em `data/skins/`. Para colocar o monstro no mapa, ligue uma letra a ele em `"monstros"` no mapa.

---

## 6. Editar o MAPA

`data/mapas/vila.json` → `"linhas"` é o mapa visto de cima: cada letra é um quadrado de 1 m.

| letra | o que é |
|---|---|
| `.` | grama |
| `,` | grama com flores |
| `#` | pedra (praça) |
| `=` | caminho de terra |
| `~` | água |
| `W` | muro |
| `T` | árvore |
| `H` | casa (centro de uma área 3x3) |
| `F` | fonte |
| `L` | poste de luz |
| `R` | rocha |
| `C` | cristal |
| `X` | árvore de Natal |
| `M` | barraca de feira (toldo listrado) |
| `O` | tocha |
| `P` | onde o jogador nasce |
| `N` | NPC |
| `G`, `B` | monstros (definidos em `"monstros"`) |

Outros campos do mapa:
- `"ambiente"`: `"noite"` ou `"dia"`.
- `"npcs"`: o nome, a skin e a fala do NPC.
- `"missao"`: os alvos, a quantidade e o XP de recompensa.

---

## 7. ONLINE

A rede usa **WebSocket** (funciona em hospedagem grátis como o Render e na versão Web do jogo).

No menu:
- **Jogar sozinho.**
- **Criar servidor e jogar:** seu aparelho vira servidor (porta 7777). Os outros, no mesmo Wi-Fi, entram digitando o seu IP (ex.: `192.168.0.10`).
- **Entrar:** digite o endereço do servidor. Um IP vira `ws://IP:7777`; um domínio vira `wss://domínio`. Exemplo: `meujogo.onrender.com`.

**Servidor grátis no Render (sem PC, sem cartão):** veja o arquivo `COMO-POR-ONLINE-NO-RENDER.md`.

**Servidor dedicado em qualquer máquina Linux:**
```
PORT=7777 godot --headless --path /caminho/do/projeto -- --servidor
```

Como funciona:
- O servidor controla os monstros.
- Cada aparelho controla o próprio herói e manda a posição 15 vezes por segundo.
- O dano é enviado ao servidor, que limita valores absurdos.
- O código de rede está todo em `scripts/rede.gd`.

---

## 8. Gerar o APK (Android)

1. No Godot: **Editor → Gerenciar Modelos de Exportação → Baixar**.
2. Instale o **JDK 17** e o **Android SDK**, depois configure em **Editor → Configurações do Editor → Exportar → Android** (guia: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).
3. **Projeto → Exportar → Android → Exportar Projeto.**

O preset já vem configurado com permissão de **internet** (necessária para o online) e com o filtro `*.json` (necessário para os dados entrarem no APK).

**Mods sem reexportar:** o jogo também lê `.json` de `user://mods/skins/`, `user://mods/classes/` etc. Dá para mandar skins novas para os jogadores sem gerar um APK novo.

---

## 9. O que ainda falta (próximos passos)

Esta é uma **base**. Para virar um MMORPG completo, faltam:

- **Contas e progresso salvo** (login + banco de dados no servidor). Hoje o nível zera ao sair.
- **Inventário, itens, loja e moedas.**
- **Pets e montarias:** a skin de um pet é uma skin normal, só falta a lógica.
- **Masmorras instanciadas** (cópia do mapa por grupo) e dificuldades.
- **Mais segurança:** hoje o cliente calcula o próprio dano. Num jogo público, o servidor deve calcular tudo.
- **Caminho inteligente dos monstros** (NavigationRegion3D). Hoje eles andam em linha reta.
- **Projéteis atravessam paredes.**
- **Versão Web:** a rede já é WebSocket; falta só exportar para Web no Godot.
- **Sons e música.**

---

Código sob licença MIT (veja `LICENSE`): pode modificar e vender o seu jogo. Toda a arte é feita de blocos gerados pelo próprio código e pelos JSON; não há imagens de terceiros.
