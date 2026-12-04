# Math Plane

Math Plane é um jogo educativo desenvolvido como projeto da disciplina de **Desenvolvimento de Games**. A proposta é praticar as quatro operações matemáticas de forma visual e interativa. O jogador controla um avião e escolhe um caminho entre os balões para atingir a meta de cada desafio.

Este repositório reúne o projeto completo do Godot, com os scripts, as cenas e os recursos usados no desenvolvimento, além da versão exportada para jogar no navegador.

## Como rodar o jogo

### Pelo navegador

Abra [Jogar Math Plane no GitHub Pages](https://isabelamontandon.github.io/math-plane/web/) e clique em **Jogar**. Você pode jogar direto pelo link, sem instalar o Godot.

### Pelo Godot

O projeto foi desenvolvido com o **Godot Engine 4.7.2 Stable**.

1. No GitHub, clique em **Code → Download ZIP** e extraia o arquivo.
2. Abra o **Godot 4.7.2 Stable**. No Gerenciador de Projetos, clique em **Importar** e selecione o arquivo `project.godot` na pasta extraída.
3. Abra o projeto e pressione **F5** para iniciar o jogo pelo menu principal.

## Sobre o jogo

Cada ilha corresponde a uma estação do ano e a uma operação matemática.

| Ilha | Operação |
| --- | --- |
| Verão | Soma |
| Outono | Multiplicação |
| Inverno | Subtração |
| Primavera | Divisão |

Use **↑** e **↓** para mover o avião entre as quatro linhas de balões. Os balões com operações alteram o valor **Atual**. Os balões vazios mantêm esse valor. O objetivo é fazer o valor **Atual** chegar à **Meta**.

| Dificuldade | Como funciona |
| --- | --- |
| **Explorador** | Os balões ficam parados. Use **→** para avançar quando escolher uma linha. |
| **Piloto** | Os balões se movem em velocidade moderada. A primeira coluna de balões começa vazia. |
| **Comandante** | Os balões se movem mais rápido. |

Nas ilhas, o desempenho nas fases rende estrelas. No **Hangar**, você pode equipar as peças do avião e os visuais dos pilotos que já desbloqueou.

No **Ranqueado**, as quatro operações se alternam e você tem **1 minuto e 30 segundos** para resolver o máximo de contas. O modo funciona sem vidas e tem um **ranking local por dificuldade**. Ao final da partida, você pode informar um nome para salvar a pontuação ou sair sem registrá-la.

## Organização do repositório

| Caminho | Conteúdo |
| --- | --- |
| `project.godot` | Arquivo que identifica o projeto e guarda as configurações do Godot. |
| `export_presets.cfg` | Configuração da exportação para Web. |
| `assets/` | Imagens, fontes, músicas e efeitos sonoros. |
| `scenes/ui/` | Telas do jogo, como o menu, o mapa, o Hangar e o Ranqueado. |
| `scenes/gameplay/` | Cenas das partidas, do avião e dos balões. |
| `scripts/ui/` | Lógica das telas e dos menus. |
| `scripts/gameplay/` | Regras das partidas, movimentação e operações dos balões. |
| `scripts/core/` | Configurações, áudio, progresso, personalização e ranking local. |
| `web/` | Arquivos gerados na exportação do Godot e publicados pelo GitHub Pages. A entrada do jogo é `web/index.html`. |

## Integrantes

- Enzo Ascaneo
- Isabela Montandon Bustamante
- Laura Carvalho Dalsan
- Vinícius Constantino Almeida