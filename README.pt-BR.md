# Context Keeper

Read in English: [README.md](README.md)

> Um plugin do Claude Code que monta, na sua máquina, um segundo cérebro **feito para a IA** — e que se alimenta sozinho.

Toda IA esquece. Depois de muitas mensagens, o contexto é compactado e os detalhes somem. Numa conversa nova, você explica tudo de novo. Muita gente tenta resolver isso com Obsidian ou Notion, mas eles foram feitos para **humanos** navegarem: a IA não sabe que o vault existe, não sabe o que ler primeiro e não sabe quando deve escrever.

O Context Keeper resolve isso. Ele entrevista você, propõe um plano (**você escolhe**) e monta:

- **Um ponto de entrada** que a IA carrega em toda sessão: um `CLAUDE.md` neutro com as regras e o **mapa de todas as pastas**, para a IA ir direto ao projeto certo em vez de gastar tokens procurando no seu disco.
- **Um mapa que não desatualiza**: reconstruído a partir das suas pastas reais a cada início de sessão (e com `/context-keeper:map`), inclusive as pastas que você cria à mão.
- **Regras de alimentação**: a IA registra decisões, estado dos projetos, descobertas e as suas preferências sem você precisar pedir.
- **Automação** (Claude Code): o contexto é recarregado logo após cada compactação, e a IA é lembrada de fazer um *checkpoint* quando a conversa fica longa.
- **Contexto por mensagem** (Claude Code): quando você cita um projeto ou área, o "Estado atual" dele entra na conversa uma vez, para a IA saber do que você fala sem procurar. Assuntos que você não citou nunca são carregados.
- **Memória de cada computador** (opcional): uma nota por máquina com os plugins e skills dela, para a IA notar o que falta no seu outro computador e oferecer a instalação.

Tudo em Markdown puro, numa pasta comum do seu computador.

### E o Obsidian?

Não é necessário. A IA lê e escreve os arquivos direto do disco e não abre o Obsidian como uma pessoa faria, então para ela o Obsidian não muda nada. Por isso o padrão recomendado é **uma pasta simples**. Se você gosta do Obsidian para navegar pelas notas, a skill oferece essa opção e explica como configurar — e dá para abrir a pasta no Obsidian depois, a qualquer momento.

## Como funciona

```
       toda sessão              ao entrar num assunto          só quando precisa
 +------------------------+    +-------------------------+    +-----------------------+
 | QUENTE  (~2k tokens)   | -> | MORNA                   | -> | FRIA                  |
 | CLAUDE.md regras+mapa  |    | Projetos/X/Indice.md    |    | Decisoes/, Pesquisa/  |
 | (neutro)               |    | "Estado atual"          |    | Diario/, AGORA.md     |
 +------------------------+    +-------------------------+    +-----------------------+
            ^                                                              |
            +--------------- checkpoint: a IA atualiza as notas <----------+
```

| Nível | O que faz | Ferramentas |
|---|---|---|
| 1 Manual | Estrutura e regras. A IA usa o cérebro quando você pede. | Qualquer uma |
| 2 Conectado | A IA carrega o cérebro sozinha em toda sessão e segue as regras de alimentação. | Claude Code, Codex, Gemini CLI, Cursor, Claude Desktop |
| 3 Automático | O nível 2, mais o contexto recarregado após a compactação e pedidos automáticos de checkpoint. | Claude Code |

## Instalação

**Pré-requisitos (Claude Code):**
- **Git.** Os hooks e scripts rodam com `bash`. No macOS e no Linux ele já vem instalado; no Windows, instale o [Git for Windows](https://git-scm.com/download/win), que traz o Git Bash.
- **Claude Code**, instalado pelo instalador oficial. No Windows, o executável que vem dentro do app de desktop do Claude fica numa pasta virtualizada e não funciona como comando comum no terminal.

**Claude Code (recomendado: como plugin).** Numa sessão do Claude Code:

```
/plugin marketplace add MenesesLuiz/Context-Keeper
/plugin install context-keeper@context-keeper
```

O plugin traz a skill, os atalhos `/context-keeper:checkpoint`, `/context-keeper:map`, `/context-keeper:sync` e `/context-keeper:review` e os hooks de automação. Os hooks ficam inativos até você criar o seu cérebro.

### Como atualizar

O Claude Code não atualiza sozinho plugins de marketplaces de terceiros. Ligue a atualização automática uma vez:

- **Recomendado:** deixe a skill fazer isso. Ao montar o seu cérebro, ela oferece ligar a atualização automática deste plugin: acrescenta `"autoUpdate": true` ao marketplace `context-keeper` em `~/.claude/settings.json`, com backup.
- **À mão:** em `/plugin` > **Marketplaces**, selecione `context-keeper` e escolha **Enable auto-update**. O botão ao lado do plugin, na lista de plugins, só liga e desliga o plugin; não é a atualização automática.

Com ela ligada, as versões novas chegam alguns minutos depois da primeira mensagem de uma sessão (só reiniciar o app não dispara a atualização) e são carregadas na sessão seguinte. Para atualizar na hora, rode `claude plugin marketplace update context-keeper` e abra uma sessão nova. Se a versão ainda não mudar, renove a cópia do marketplace direto:

```bash
git -C ~/.claude/plugins/marketplaces/context-keeper pull
```

**Claude Code (como skill avulsa).** Copie `skills/context-keeper/` para `~/.claude/skills/`. Tudo funciona, mas a automação do nível 3 exige que a skill edite o seu `~/.claude/settings.json` (com backup).

**Claude.ai / Claude Desktop.** Compacte a pasta `skills/context-keeper/` em `.zip` e envie em *Configurações → Capacidades → Skills*. Esses apps não têm hooks, então o cérebro funciona até o nível 2.

## Uso

Numa conversa, diga algo como:

- *"Quero montar um segundo cérebro para você não esquecer das coisas."*
- *"Salva no cérebro o que a gente decidiu hoje."*
- *"Importa meu vault do Obsidian para o cérebro."*
- *"Revisa meu segundo cérebro."*

A entrevista acontece em português, e o cérebro é criado com nomes em português.

## O que é criado

```
SegundoCerebro/
├── CLAUDE.md         regras, navegação e o mapa de todas as pastas (neutro, carregado em toda sessão)
├── AGORA.md          foco atual, pendências, últimas decisões (lido sob demanda)
├── Perfil/           quem você é e como gosta que a IA trabalhe
├── Faculdade/, Trabalho/, ...   uma pasta por área da sua vida, cada uma com o seu Indice.md
├── Projetos/         uma pasta por projeto, com os arquivos e o contexto dele
├── Inbox/            capturas rápidas
├── Diario/           uma entrada por sessão relevante
├── Templates/        modelos de nota
├── Arquivo/          o que foi concluído (nada é apagado)
└── .context-keeper/  configuração e estado dos hooks
```

## Use o mesmo cérebro em vários computadores (opcional)

É opcional: se você usa um computador só, não precisa disso. A primeira pergunta da skill é como você quer começar: um cérebro novo só neste computador, um cérebro novo guardado num repositório **privado** do GitHub (criado pelo GitHub CLI ou pela web, como preferir), ou um cérebro que você já guarda no GitHub. Com a sincronização ligada:

- cada sessão começa baixando o que você mudou no outro computador, e a IA fica sabendo quais notas mudaram;
- cada checkpoint sobe as suas mudanças, depois de conferir que nenhuma nota tem um possível segredo;
- `/context-keeper:sync` faz o mesmo quando você quiser. Nada sobe quando você fecha uma sessão, então **rode `/context-keeper:sync` antes de trocar de computador**;
- conflitos nunca são resolvidos por você: a IA mostra as duas versões e você escolhe.

As suas notas passam a ficar no GitHub, um terceiro, mesmo com o repositório privado. Em outro computador, instale o plugin e rode a skill lá, escolhendo "trazer um cérebro que já está no GitHub": ela clona o repositório e configura só aquela máquina.

## Organize seus projetos dentro do cérebro

O cérebro funciona melhor como o seu espaço de trabalho: cada projeto numa pasta própria dentro de `Projetos/`, com os arquivos do projeto (documentos, código) e as notas de contexto dele. Assim a IA tem tudo de que precisa num lugar só, e abrir o Claude Code dentro de qualquer projeto já carrega as regras do cérebro.

A skill só **recomenda** essa organização e mostra os movimentos exatos. Ela nunca move, renomeia nem apaga seus arquivos: você faz isso quando quiser e, até lá, o cérebro registra onde cada projeto está.

## Privacidade

Tudo fica **no seu computador**. A skill não envia nada para lugar nenhum, faz backup de qualquer arquivo de configuração antes de alterá-lo e orienta a IA a **nunca** registrar senhas, tokens ou chaves. Se você versionar o cérebro com git, use um repositório **privado**.

## Licença

[MIT](LICENSE)

O plano de evolução está no [ROADMAP.md](ROADMAP.md) (em inglês).
