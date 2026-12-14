# Arquitetura

## Fluxo de uma ação do jogador
1. O cliente (ex.: `CartasClient`) chama `AventuraFn:InvokeServer("equipar", chave)`.
2. O servidor (`Aventura`) checa o limite de frequência (0,15 s), valida o tipo e se a carta existe, e aplica a mudança em `sessions[player]`.
3. O servidor chama `inventoryChanged`, que atualiza a base, os seguidores (`Data.PickTeam`) e envia `StateUpdate` ao cliente.
4. Os dados são salvos periodicamente e ao sair (`DataStore` + `BindToClose`).

## Módulos do servidor
| Módulo | Responsabilidade |
|---|---|
| `GameServer` | Sessões, captura, base e renda, seguidores, chefão global, salvamento, remotes principais |
| `Farm` | Recursos, Oficina e evolução ★ |
| `Arena` | PvP 3v3 por turnos |
| `Extras` | Diário, álbum, missões semanais, clãs, troca, rankings (`OrderedDataStore`), produtos (`ProcessReceipt`), eventos |
| `Novidades` | Tutorial, funil de analytics, fusão, ilhas e portais, banner raro |
| `Aventura` | Menu Mundos, Guardiões, Boto Encantado, presentes de Natal, Cartas (equipar) |
| `IslandGen` / `TerrainGen` / `World` | Geração procedural do terreno, das ilhas e da decoração |

## Fórmulas principais (em `Data`)
- `Data.BattleStats(item)`: HP, ataque, poder e habilidade, a partir de raridade, nível, mutação e evolução.
- `Data.ItemIncome(item)`: renda por segundo na base.
- `Data.PickTeam(d, n)`: cartas equipadas primeiro, completando com as mais fortes.
