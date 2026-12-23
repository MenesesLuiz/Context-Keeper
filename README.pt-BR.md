# Context Keeper

Read in English: [README.md](README.md)

> Um plugin do Claude Code que monta, na sua máquina, um segundo cérebro **feito para a IA**, e que se alimenta sozinho.

## O que é

O Context Keeper é um plugin com uma skill. Ele entrevista você, propõe um plano e, depois que você aprova, monta uma pasta de notas em Markdown puro no seu computador: as suas áreas, projetos, decisões e preferências. A IA carrega essa pasta no início de toda sessão, recarrega depois de cada compactação e registra o que foi decidido sem você precisar pedir.

## O problema

A IA esquece. Depois de muitas mensagens, o contexto é compactado e os detalhes somem. Numa conversa nova, você explica tudo de novo.

Muita gente tenta resolver isso com Obsidian ou Notion. Essas ferramentas foram feitas para pessoas navegarem. Sozinha, a IA não sabe que o vault existe, o que ler primeiro nem quando escrever. O Context Keeper traz as regras e a automação que tornam uma pasta de notas útil para a IA. O Obsidian é opcional: o padrão recomendado é uma pasta simples, e dá para abri-la no Obsidian a qualquer momento.

## Como funciona

```
       toda sessão              ao entrar num assunto          só quando precisa
 +------------------------+    +-------------------------+    +-----------------------+
 | QUENTE (~2-3k tokens)  | -> | MORNA                   | -> | FRIA                  |
 | CLAUDE.md regras+mapa  |    | Projetos/X/Indice.md    |    | Decisoes/, Pesquisa/  |
 | (neutro)               |    | "Estado atual"          |    | Diario/, AGORA.md     |
 +------------------------+    +-------------------------+    +-----------------------+
            ^                                                              |
            +--------------- checkpoint: a IA atualiza as notas <----------+
```

- **Um mapa neutro.** O `CLAUDE.md` da raiz tem as regras e o mapa de todas as pastas, uma linha cada. Ele não favorece nenhum assunto. A IA lê um arquivo e vai direto ao projeto certo, em vez de procurar no seu disco. O mapa é reconstruído a partir das suas pastas reais, inclusive as que você cria à mão.
- **Três camadas.** Quente: o `CLAUDE.md`, carregado em toda sessão (cerca de 2-3 mil tokens; cresce com o mapa). Morna: o índice de um assunto, lido quando o assunto aparece. Fria: decisões, pesquisas e diário, lidos só quando precisa.
- **Regras de alimentação.** A IA registra decisões, estado dos projetos, descobertas e as suas preferências, com datas absolutas e sem duplicar notas.

Os hooks (Claude Code):

| Hook | O que faz |
|---|---|
| Início da sessão | Atualiza o mapa e mostra quando ele mudou. Logo após uma compactação, recarrega o arquivo de agora e a última entrada do diário. |
| Checkpoint | Quando o contexto cresce 50.000 tokens desde o último checkpoint, pede à IA que salve no cérebro antes que a compactação resuma a conversa. |
| Por mensagem | Quando uma mensagem cita claramente uma pasta do mapa, acrescenta o "Estado atual" dela uma vez por sessão. Assuntos que você não citou nunca são carregados. |
| Memória do ambiente (opcional) | Uma nota por computador com o sistema, hostname, modelo do hardware, caminho do cérebro, plugins e skills dele. A IA nota o que falta no outro computador e oferece a instalação. Desligada por padrão; a skill oferece se você usa mais de um computador. |
| Sincronização pelo GitHub (opcional) | Baixa no início da sessão e sobe depois de cada checkpoint, num repositório privado. |
| Commits locais | Com o git ligado para o cérebro, faz commit local depois de cada checkpoint, sem rede. |

| Nível | O que faz | Ferramentas |
|---|---|---|
| 1 Manual | Estrutura e regras. A IA usa o cérebro quando você pede. | Qualquer uma, inclusive o claude.ai na web (uma cópia estática enviada a um Projeto) |
| 2 Conectado | A IA carrega o cérebro sozinha e segue as regras de alimentação. | Claude Code, Codex, Gemini CLI, Cursor, Claude Desktop (guia ainda não testado de ponta a ponta) |
| 3 Automático | O nível 2, mais os hooks acima. | Claude Code |

## Por que não a memória nativa?

O Context Keeper não substitui nenhum recurso da sua ferramenta de IA. Ele acrescenta:

- **Uma estrutura para a vida toda,** em todas as suas áreas e projetos, com decisões, diário e perfil, em pastas que são suas.
- **Um mapa sempre fiel e neutro,** reconstruído a partir das pastas reais, para a IA achar qualquer assunto sem favorecer nenhum.
- **Um checkpoint antes da compactação,** para as decisões ficarem escritas antes de a conversa ser resumida.
- **Montagem por entrevista,** com um plano que você aprova antes de qualquer coisa ser criada.
- **Sincronização entre máquinas** pelo seu próprio repositório privado no GitHub.
- **Markdown puro,** que outras IAs também usam (Codex, Gemini CLI e Cursor, pelos arquivos de instrução delas).

## Instalação

Numa sessão do Claude Code:

```
/plugin marketplace add MenesesLuiz/Context-Keeper
/plugin install context-keeper@context-keeper
```

Depois, peça: *"Quero montar um segundo cérebro para você não esquecer das coisas."* Os hooks ficam inativos até o cérebro existir.

### Pré-requisitos

- **Git.** Os hooks e scripts rodam com `bash`. O macOS e o Linux já têm o bash; instale o git se `git --version` falhar. No Windows, instale o [Git for Windows](https://git-scm.com/download/win), que traz o Git Bash.
- **Claude Code**, instalado pelo instalador oficial. No Windows, o executável que vem dentro do app de desktop do Claude fica numa pasta virtualizada e não funciona como comando comum no terminal.

### Como atualizar

O Claude Code não atualiza sozinho plugins de marketplaces de terceiros. Ligue a atualização automática uma vez:

- **Recomendado:** deixe a skill fazer isso. Na montagem, ela oferece acrescentar `"autoUpdate": true` ao marketplace `context-keeper` em `~/.claude/settings.json`, com backup.
- **À mão:** em `/plugin` > **Marketplaces**, selecione `context-keeper` e escolha **Enable auto-update**. O botão ao lado do plugin, na lista de plugins, só liga e desliga o plugin.

Com ela ligada, as versões novas chegam alguns minutos depois da primeira mensagem de uma sessão e são carregadas na sessão seguinte. Para atualizar na hora, rode `claude plugin marketplace update context-keeper` e abra uma sessão nova. Se a versão ainda não mudar:

```bash
git -C ~/.claude/plugins/marketplaces/context-keeper pull
```

### Outras formas de instalar

- **Skill avulsa (Claude Code):** copie `skills/context-keeper/` para `~/.claude/skills/`. O nível 3 então exige que a skill edite o seu `~/.claude/settings.json` (com backup).
- **Claude Desktop / claude.ai:** compacte `skills/context-keeper/` em `.zip` e envie em *Configurações → Capacidades → Skills*. Esses apps não têm hooks. O Claude Desktop chega ao nível 2 pela extensão Filesystem (o guia ainda não foi testado de ponta a ponta). O claude.ai na web não lê arquivos locais, então funciona no nível 1, com uma cópia estática das notas principais enviada a um Projeto.

## Uso

- *"Salva no cérebro o que a gente decidiu hoje."*
- *"No que eu estava trabalhando?"*
- *"Importa meu vault do Obsidian para o cérebro."*
- *"Revisa meu segundo cérebro."*

A entrevista acontece em português, e o cérebro é criado com nomes em português; a raiz é `CLAUDE.md` em todos os idiomas.

```
SegundoCerebro/
├── CLAUDE.md         regras, navegação e o mapa (neutro, carregado em toda sessão)
├── AGORA.md          foco atual e pendências (lido sob demanda)
├── Perfil/           quem você é e como gosta que a IA trabalhe
├── Trabalho/, Faculdade/, ...   uma pasta por área da sua vida, cada uma com o seu Indice.md
├── Projetos/         uma pasta por projeto, com os arquivos e o contexto dele
├── Diario/           uma entrada por sessão relevante
├── Inbox/, Templates/, Arquivo/
└── .context-keeper/  configuração e estado dos hooks
```

A skill recomenda guardar cada projeto, com o código, numa pasta própria dentro de `Projetos/`, e mostra os movimentos exatos. Quem move é você.

### Vários computadores (opcional)

A primeira pergunta da skill é como começar: um cérebro só neste computador, um cérebro novo guardado num repositório **privado** do GitHub, ou um cérebro que você já guarda no GitHub. Com a sincronização ligada, cada sessão baixa o que mudou no outro computador, cada checkpoint sobe as mudanças, e `/context-keeper:sync` faz as duas coisas quando você quiser. Nada sobe quando a sessão fecha, então **rode `/context-keeper:sync` antes de trocar de computador**. Conflitos nunca são resolvidos sem você: a IA mostra as duas versões e você escolhe.

## Privacidade e segurança

- Tudo são arquivos locais no seu computador. O plugin não envia nada para lugar nenhum, a não ser que a sincronização esteja ligada. As notas que a IA lê vão para o provedor da IA, como qualquer arquivo que ela lê.
- Com a sincronização, as notas vão para um repositório **privado** do GitHub. A skill avisa se o repositório estiver público. O GitHub continua sendo um terceiro.
- A memória do ambiente vem desligada. Quando ligada, a nota de cada computador guarda o sistema, o hostname, o modelo do hardware e o caminho do cérebro (que contém o seu nome de usuário no sistema). Com a sincronização ligada, ela vai para o seu repositório privado.
- Antes de todo commit e push que o plugin faz, os arquivos alterados passam por uma checagem de padrões comuns de segredos (senhas, tokens de API, chaves no estilo GitHub, AWS e OpenAI, chaves privadas). Se algo aparecer, o commit é bloqueado. Um commit que você faz à mão sobe como está.
- A IA é orientada a nunca registrar segredos no cérebro.
- A skill nunca move, renomeia nem apaga seus arquivos.
- Ela pergunta antes de mexer em qualquer coisa fora da pasta do cérebro e faz backup de qualquer arquivo de configuração antes de alterá-lo.
- Nada é commitado num repositório que você já tinha sem que você concorde no plano.

## Evidências

- **Avaliação da skill (0.4.1):** 4 personas fictícias, 32 assertivas. Com a skill: 100%. Sem ela: 56%, ou 69% sem contar as 6 assertivas sobre as convenções da própria skill. As assertivas vêm de uma avaliação feita fora deste repositório e ainda não publicada.
- **Rodada anterior (0.2.0):** 97% com a skill, 71% sem ela.
- **Custo dos hooks, medido no Git Bash (Windows):** o hook por mensagem leva de 0,14 a 0,32 s. O início da sessão leva cerca de 1,6 s num cérebro real de cerca de 30 pastas, e cerca de 2,4 s com a memória do ambiente ligada.
- **Testes automáticos:** 43 testes dos hooks em [`tests/test-hooks.sh`](tests/test-hooks.sh). Os cenários de teste estão em `tests/skill-evals.json`; os usuários fictícios são gerados por `tests/make-personas.sh`.

## Comandos

| Comando | O que faz |
|---|---|
| `/context-keeper:checkpoint` | Salva no cérebro o que foi decidido e feito nesta conversa |
| `/context-keeper:map` | Lê as pastas do cérebro, atualiza o mapa e pede descrição das novas |
| `/context-keeper:review` | Confere a saúde do cérebro e propõe uma limpeza |
| `/context-keeper:sync` | Sincroniza agora com o repositório privado do GitHub (baixa, depois sobe) |

## Estrutura do repositório

```
.claude-plugin/              plugin.json e marketplace.json
skills/context-keeper/       SKILL.md, references/, assets/ (modelos em en/ e pt-BR/), scripts/
hooks/hooks.json             hooks do plugin (SessionStart, UserPromptSubmit, Stop)
commands/                    checkpoint, map, review, sync
tests/                       test-hooks.sh, skill-evals.json, make-personas.sh
```

## Licença

[MIT](LICENSE). O histórico de mudanças está no [CHANGELOG.md](CHANGELOG.md) e o plano de evolução no [ROADMAP.md](ROADMAP.md), ambos em inglês.
