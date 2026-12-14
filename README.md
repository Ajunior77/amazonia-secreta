<p align="center">
  <img src="assets/icone.png" width="160" alt="Ícone Amazônia Secreta">
</p>

<h1 align="center">🐍 Amazônia Secreta: Capture Lendas + PvP</h1>

<p align="center">
  Jogo de captura de criaturas do <b>folclore amazônico</b> para Roblox, com ilhas flutuantes, cartas colecionáveis, chefões, Arena PvP e eventos ao vivo.<br>
  <i>Creature-collecting Roblox game based on Brazilian Amazon folklore. Written in Luau.</i>
</p>

<p align="center">
  <img alt="Luau" src="https://img.shields.io/badge/Luau-Roblox-00A2FF">
  <img alt="Linhas" src="https://img.shields.io/badge/c%C3%B3digo-~13.7k%20linhas-success">
  <img alt="Scripts" src="https://img.shields.io/badge/scripts-23-blueviolet">
  <img alt="Plataformas" src="https://img.shields.io/badge/PC%20%7C%20Celular-responsivo-orange">
</p>

<p align="center">
  <img src="assets/miniatura.png" width="760" alt="Miniatura do jogo">
</p>

---

## 🎮 Sobre o projeto

Projeto **autoral**, feito do zero em **Luau** (a linguagem do Roblox). O jogador explora 8 ilhas mágicas, captura criaturas do folclore brasileiro (Boitatá, Curupira, Boto, Iara, Mapinguari, Lobisomem…), monta seu time de cartas e enfrenta chefões e outros jogadores.

🔗 **Jogar:** [Amazônia Secreta no Roblox](https://www.roblox.com/games/) <!-- troque pelo link do seu jogo -->

## ✨ Funcionalidades

| Sistema | O que faz |
|---|---|
| 🏝️ **Mundo em ilhas** | Ilha central com 8 portais. Cada bioma é uma ilha flutuante gerada por código (terreno procedural com `Terrain:WriteVoxels`) |
| 🗺️ **Menu Mundos** | Teleporte instantâneo para ilhas liberadas, sua base, o Boto ou o Guardião de cada ilha |
| 🃏 **Cartas colecionáveis** | Cada criatura vira uma carta com modelo **3D em `ViewportFrame`**. O jogador equipa até 3, que o seguem e lutam por ele |
| 👑 **Guardiões e chefões** | Guardião fixo por ilha com HP escalado pelo nº de jogadores, ranking de dano e recompensa garantida. Chefão global com barra de vida, Minhocão gigante e Lobisomem na lua cheia |
| ⚔️ **Arena PvP 3v3** | Batalhas por turnos com habilidades (crítico, congelar, cura, esquiva, escudo…) |
| 🔥 **Fusão e evolução** | Caldeirão (3 iguais → 1 mais rara) e evolução ★ na Oficina |
| 🎄 **Eventos ao vivo** | Natal (40 presentes escondidos), Boto Encantado a cada 30 min, lua cheia, fim de semana e Hora do Boitatá |
| 🏆 **Social e retenção** | Recompensa de 7 dias, missões diárias e semanais, álbum, clãs, troca segura, bônus de amigo e rankings globais |
| 💰 **Monetização** | Game Passes, Developer Products com `ProcessReceipt` idempotente, Passe de Temporada e chances da roleta visíveis ao jogador |
| 📱 **Celular** | Interface responsiva (`UIScale`), barra compacta com ícones, painéis que minimizam e modo paisagem |
| 📈 **Analytics** | Funil de onboarding com `AnalyticsService` para ver onde o jogador desiste |

## 🧱 Arquitetura

```mermaid
flowchart LR
  subgraph Cliente["StarterPlayerScripts (cliente)"]
    GC[GameClient]:::c --> UI[CartasClient / AventuraClient / ExtrasClient / MobileUI]:::c
  end
  subgraph Compartilhado["ReplicatedStorage"]
    D[(Data)]:::s
    V[Visuals]:::s
    R{{Remotes}}:::s
  end
  subgraph Servidor["ServerScriptService (servidor)"]
    GS[GameServer]:::v --> F[Farm]:::v
    GS --> A[Arena]:::v
    GS --> X[Extras]:::v
    GS --> N[Novidades]:::v
    GS --> AV[Aventura]:::v
    IG[IslandGen / TerrainGen / World]:::v
  end
  UI <-->|RemoteEvent / RemoteFunction| R <--> GS
  GS --> DS[(DataStore)]
  D --- GS
  D --- GC
  V --- GS
  V --- UI
  classDef c fill:#1f6feb,color:#fff
  classDef s fill:#8957e5,color:#fff
  classDef v fill:#238636,color:#fff
```

**Decisões técnicas**
- **Servidor como autoridade:** moedas, capturas, batalhas e recompensas são calculadas no servidor. O cliente só pede ações, que passam por validação de tipo, existência e limite de frequência.
- **Módulos com injeção de dependência:** cada sistema (`Extras`, `Novidades`, `Aventura`…) recebe do `GameServer` só as funções de que precisa via `Init({...})`. Assim os sistemas ficam independentes e fáceis de ligar e desligar.
- **Dados compartilhados em `Data`:** criaturas, zonas, raridades e fórmulas (`BattleStats`, `ItemIncome`, `PickTeam`) ficam num módulo único usado por cliente e servidor.
- **Persistência segura:** salvamento em `DataStore` com `BindToClose`, rankings em `OrderedDataStore` e compras com recibo idempotente.
- **Visual 100% por código:** criaturas, ilhas, arenas e efeitos são gerados proceduralmente (`Visuals.Build`), sem depender de modelos externos.
- **Desempenho:** streaming em teleportes (`RequestStreamAroundAsync`) e partículas removidas das prévias 3D das cartas.

## 📁 Estrutura

```
src/
├── ReplicatedStorage/        # módulos compartilhados (cliente + servidor)
│   ├── Data.lua              # criaturas, zonas, fórmulas, passes, códigos
│   ├── ExtrasData.lua        # eventos, temporada, produtos
│   └── Visuals.lua           # construção procedural das criaturas
├── ServerScriptService/      # lógica do servidor
│   ├── GameServer.server.lua # núcleo: sessões, captura, base, chefões, salvamento
│   ├── Farm.lua · Arena.lua · Extras.lua · Novidades.lua · Aventura.lua
│   └── IslandGen / TerrainGen / World  # geração do mapa
└── StarterPlayerScripts/     # interface e efeitos do jogador
tools/                        # geradores Python e instaladores usados no desenvolvimento
assets/                       # ícone e miniatura
docs/                         # arquitetura e histórico de versões
```

## 🚀 Como abrir o projeto

**Opção 1: [Rojo](https://rojo.space)**, a ferramenta padrão para sincronizar código com o Roblox Studio:
```bash
rojo serve        # usa o default.project.json
```
Depois conecte pelo plugin do Rojo no Roblox Studio.

**Opção 2: manual.** Crie os scripts no Studio com os mesmos nomes e locais da pasta `src/` (`.server.lua` = Script, `.client.lua` = LocalScript, `.lua` = ModuleScript).

## 🛠️ Processo de desenvolvimento

- Desenvolvimento em **etapas pequenas**, com teste de cada uma no Roblox Studio (Play + Output sem erros) antes de publicar.
- Instaladores via Barra de Comandos (`tools/instaladores`) aplicam alterações de forma **idempotente**: localizam o trecho exato e falham com aviso se não encontrarem.
- Teste de celular com o **Device Simulator** do Studio.

## 👤 Autor

**Júnior**, estudante de Engenharia da Computação (Manaus/AM).

---

<sub>© 2026 Júnior. Todos os direitos reservados. O código está público para fins de portfólio. Não é permitido reutilizar ou republicar o jogo sem autorização.</sub>
