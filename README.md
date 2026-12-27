# Mistral NemoChonk Nano 95B na RTX 5060 Ti 16 GB: Gyro-M no Ubuntu Server, 256K

Roda o **NemoChonk Nano 95B** (Mistral 5 Nano: MoE de 95B no total, 6,7B ativos por token) numa **RTX 5060 Ti 16 GB** com **32 GB de RAM** e contexto de **256K**. A API é compatível com OpenAI, em `http://127.0.0.1:18080/v1`.

- **Padrão:** Gyro-M (27,4 GB) num [fork do Strata](https://github.com/grogroningem-code/Strata), com speculative decoding (MTP).
- **Alternativa anotada:** [IQ3_S no Strata oficial](#alternativa-iq3_s-no-strata-oficial), se o Gyro falhar ou errar mais.

> **Ainda não medido nesta máquina.** Os scripts de Linux só passaram por um ensaio com comandos simulados; os de Windows e o container do Basalt, nem isso. O fork é experimental e o guia dele só cita RTX 20, 30 e 40: a compilação para RTX 50 existe, mas não achamos teste publicado. Por isso o instalador roda o teste do próprio motor na placa antes de usá-lo.

Segue a mesma ideia do [qwen4-35b-a3b-5060ti](https://github.com/L4TN/qwen4-35b-a3b-5060ti) e do [muse-glimmer-5060ti](https://github.com/L4TN/muse-glimmer-5060ti), com uma diferença: aqui os experts **não cabem todos na VRAM**. A RAM e o PCIe passam a contar tanto quanto a placa.

## Por que essa combinação

| Escolha | Motivo |
|---|---|
| **[Gyro-M](https://huggingface.co/agentionai/NemoChonk-Nano-95B-A7B-Preview-Gyro-GGUF)** | 27,4 GB contra 39,97 do IQ3_S: cabe mais na placa e sobra RAM |
| **[Fork do Strata](https://github.com/grogroningem-code/Strata)** (commit fixo) | O Strata oficial ainda não abre o Gyro ([pedido aberto](https://github.com/Niko1221/Strata/issues/10979)). Este fork foi testado pelo autor em placas NVIDIA e abre o arquivo MTP |
| **Speculative decoding (MTP)** | Tenta adivinhar os próximos tokens, e o modelo grande confere. Não muda a qualidade; o ganho precisa ser medido |
| **Ubuntu Server, sem interface gráfica** | Sobra mais RAM e a placa fica livre para o modelo |
| **256K de contexto** | A memória do chat é comprimida (`kvarn65` + `q8`), com perda perto do ruído nos testes do autor |
| **Visão desligada** | Economiza memória |

### Qualidade do Gyro-M (medida pelo autor do quant)

| | Original | Gyro-M |
|---|---|---|
| 152 tarefas de agente de código | 129,5 | 132 (uma rodada; o ruído é de ~8 tarefas) |
| Desvio do original em código (KLD) | 0 | 0,039, com o mesmo token mais provável em 95,7% das vezes |
| Desvio do original em texto geral (KLD) | 0 | 0,078 |

Não há DeepSWE publicado do Gyro-M. O IQ3_S tem, e perde só 1,3%. Por isso vale comparar os dois nos mesmos bugs antes de confiar ([FLUXO.md](FLUXO.md)).

### Qualidade dos builds do Strata oficial (medida pelo ISTA)

| Build | Tamanho | Média das tarefas | DeepSWE |
|---|---|---|---|
| Original | | 85,88 | 70,80 |
| **IQ3_S (alternativa)** | **39,97 GB** | **85,76** | **69,91** |
| IQ3_XXS (padrão no Windows) | 37,01 GB | 85,69 | 69,03 |
| IQ2_S | 34,05 GB | 84,77 | 68,14 |
| IQ2_XS | 31,09 GB | 81,62 | 60,18 |
| IQ2_XXS | 28,14 GB | 82,29 | 57,52 |

### Cabe na memória?

**Gyro-M:** ~26 GiB de RAM, pela nossa soma a partir do código do motor (ele guarda na RAM uma cópia de todos os experts). Cabe em 32 GB, não em 16.

**Strata oficial:** cálculo do planejador do Strata 0.2.44 para uma placa de 16 GB, em 256K e sem visão:

| Build | RAM usada, PC de 32 GB | Lido do SSD, PC de 32 GB | Lido do SSD, PC de 16 GB |
|---|---|---|---|
| IQ2_XXS | 16,1 GiB | 0 | 5,2 GiB |
| IQ2_S | 21,6 GiB | 0 | 10,7 GiB |
| IQ3_XXS | 24,3 GiB | 0 | 13,4 GiB |
| **IQ3_S** | **26 a 27 GiB** | **0 com 28,5 GiB livres** | **16,2 GiB** |

**Com 16 GB de RAM não vale a pena:** parte do modelo é lida do SSD a cada resposta. Com 32 GB, o IQ3_S precisa de **28,5 GiB livres** antes de ligar: na simulação, com 27 livres, cerca de 1 GiB já vai para o SSD. O IQ3_XXS pede 26 e o IQ2_S, 23.

### Velocidade

Estimativa para este PC (Ryzen 5 5500, PCIe 3.0 x8, DDR4), com 32 GB:

| | Conversa curta | 200K ou mais preenchidos |
|---|---|---|
| **Gyro-M** | 25 a 45 tok/s | 18 a 35 tok/s |
| IQ3_S | 30 a 55 tok/s | 20 a 40 tok/s |

**O Gyro-M pode não ser o mais rápido aqui.** Com menos de 10 GB/s de PCIe, este motor calcula no processador os experts que não cabem na placa. Num notebook com RTX 4090, isso dava uns 50 tok/s com o Gyro-S, contra 106 a 115 na versão atual, que usa a placa. Os testes para contornar isso estão em [GARGALOS.md](GARGALOS.md).

Publicado por outras pessoas:

| Placa | Build | tok/s |
|---|---|---|
| 2x RTX 2080 Ti 22 GB (tudo na placa) | Gyro-M | 151 |
| RTX 3080 de notebook, 16 GB, 32 GB de RAM | Gyro-M | 60 a 70 |
| RTX 5060 Ti 16 GB, x8, Strata 0.2.42, 64K | IQ3_S | 83,9 |
| RTX 4070 Ti Super 16 GB, PCIe 3.0 x8, Strata 0.2.42, 64K | IQ3_S | 56,2 |

## Requisitos

| Item | Recomendado | Observação |
|---|---|---|
| GPU | RTX 5060 Ti 16 GB | Driver da NVIDIA atualizado |
| RAM | 32 GB em dois pentes | Ligue o **XMP/DOCP**: DDR4 a 3200 tem 33% mais banda que a 2400 |
| PCIe | 4.0 | O Ryzen 5 5500 e as APUs 5600G/5700G ficam em 3.0 mesmo numa B550. O Ryzen 5 5600 usa 4.0 |
| Disco | ~40 GB livres em SSD | 27 GB do modelo, 2 do MTP e o motor. O IQ3_S pede 55 |
| Driver | 580 ou mais novo | O instalador de Linux usa o 620. Evite os 615 anteriores ao 615.71.09 |

## Passo a passo (Ubuntu Server 24.04)

**1. Crie o pendrive.** Baixe a [ISO do Ubuntu Server 24.04](https://ubuntu.com/download/server) e grave com o [Rufus](https://rufus.ie) ou o [balenaEtcher](https://etcher.balena.io). O pendrive é apagado.

**2. Instale o Ubuntu no SSD.** Não rode direto do pendrive: o sistema ficaria na RAM.

- **O instalador apaga o disco escolhido.** Para manter o Windows, use outro SSD e confira o nome e o tamanho antes de confirmar.
- Marque **Install OpenSSH server**, para mexer no PC a partir de outro computador. Não instale desktop.
- Deixe pelo menos **40 GB livres** (100 se quiser testar também o IQ3_S). Na tela de disco, confira se o volume `/` usa o espaço todo: o instalador às vezes deixa uma parte de fora.

**3. Rode o instalador do repositório:**

```bash
git clone https://github.com/mattwdias/nemochonk-5060ti.git
cd nemochonk-5060ti
./scripts/linux/install.sh
```

Ele instala o driver e o compilador da NVIDIA, compila o motor, testa na placa, baixa o modelo e o MTP (~29 GB, conferidos por SHA-256) e deixa tudo ligando com o PC. Depois do driver, ele pede para reiniciar: rode `sudo reboot` e o mesmo comando de novo. `--no-boot` não liga o modelo junto com o PC.

**4. No dia a dia:**

```bash
./scripts/linux/check.sh             # RAM, PCIe, experts na placa e aceitação do MTP; não muda nada
./scripts/linux/start.sh             # liga (--restart aplica ajustes novos)
./scripts/linux/stop.sh              # desliga
```

Depois de alguns minutos de uso, rode `./scripts/linux/start.sh --restart` uma vez: o motor aprende quais experts você mais usa e passa a carregá-los primeiro na placa.

**5. Usar de outro computador.** O servidor do Gyro **não tem chave de API**, então só atende o próprio PC. No outro computador, abra um túnel SSH e use `http://127.0.0.1:18080/v1` normalmente:

```bash
ssh -N -L 18080:127.0.0.1:18080 usuario@IP-DO-PC
```

> Docker não serve para esta instalação: ele só funciona depois que o Linux e o driver já existem, e aqui não traria vantagem.

## Alternativa: IQ3_S no Strata oficial

É a opção com a menor perda medida (99,9% da média do original) e num motor mais testado. Pede **28,5 GiB de RAM livres** e mais 40 GB de disco. Para trocar:

```bash
./scripts/linux/stop.sh
mkdir -p ~/.config && echo 'NC_ENGINE=strata' >> ~/.config/nemochonk.env
./scripts/linux/install.sh
```

Com ele, `./scripts/linux/install.sh --lan` libera a API para a rede de casa, com chave (`strata launch --show-key`). Não abra a porta no roteador. O Strata já liga o speculative decoding dele sozinho.

Para voltar ao Gyro-M: `./scripts/linux/stop.sh`, apague a linha `NC_ENGINE=strata` e rode `./scripts/linux/start.sh`. Os arquivos dos dois ficam guardados.

## Alternativa: Windows 11 com IQ3_XXS

No Windows sobra menos RAM, então o padrão dos scripts é o **IQ3_XXS**, que pede 26 GB livres.

**1. Clone o repositório**

```powershell
git clone https://github.com/mattwdias/nemochonk-5060ti.git
cd nemochonk-5060ti
```

**2. Instale o Strata** com o instalador oficial (não pede administrador) e abra um terminal novo:

```powershell
irm -TimeoutSec 120 https://github.com/Niko1221/Strata/releases/latest/download/install.ps1 | iex
```

**3. Confira o PC.** Mostra RAM, PCIe e o plano do Strata, sem baixar nem mudar nada:

```powershell
.\check-nemochonk.bat
```

**4. Ligue o modelo.** Na primeira vez ele baixa o motor e os ~37 GB do modelo:

```powershell
.\start-nemochonk.bat
```

Se o Qwen4 ou o Muse estiverem rodando no WSL2, use `.\start-nemochonk.bat -StopWsl`. Isso executa `wsl --shutdown`, que **fecha tudo o que estiver aberto no WSL2** e libera a RAM dele. A tarefa de logon daqueles repositórios liga o WSL2 de novo no próximo logon.

**5. Desligue** quando terminar:

```powershell
.\stop-nemochonk.bat
```

## Configuração do agente

| Campo | Valor |
|---|---|
| Base URL | `http://127.0.0.1:18080/v1` |
| Model ID | `nemochonk-gyro-m`. No Strata oficial, o que aparece em `/v1/models` |
| API key | qualquer uma. No Strata oficial com `--lan`, a de `strata launch --show-key`, e a Base URL usa o IP do PC |
| Amostragem | `temperature 1.0`, `top_p 1.0`, `min_p 0.005` (já é o padrão nos dois motores) |
| Raciocínio | `reasoning_effort`: `none` / `low` / `high` (padrão) / `max`. No Gyro, o motor encerra o raciocínio em 8.192 tokens (`NC_THINK_BUDGET`), porque o modelo tende a andar em círculos |

## Ajustes

### Linux

Edite `~/.config/nemochonk.env` só com o que quiser mudar e rode `./scripts/linux/start.sh --restart`:

```bash
NC_DRAFT=off          # speculative decoding: mtp (padrão), lookup ou off
NC_THINK_BUDGET=0     # sem limite de raciocínio
```

As outras opções (`NC_ENGINE`, `NC_CONTEXT`, `NC_PORT`, `NC_REASONING`, `NC_DATA_DIR`, `NC_EXTRA` e as do Strata) estão comentadas em `scripts/linux/common.sh`.

### Windows

Crie `scripts\windows\config.local.ps1` (o git ignora) só com o que quiser mudar:

```powershell
$Build = 'GSQ-RCO-IQ2_S'   # plano B: ~1 ponto a menos, pede menos RAM
$MinFreeRamGB = 23
```

| Variável | Padrão | |
|---|---|---|
| `$Build` | `GSQ-RCO-IQ3_XXS` | os cinco builds da tabela, com o prefixo `GSQ-RCO-` |
| `$Context` | `256k` | `64k`, `128k`, `256k` |
| `$Port` | `18080` | a mesma dos outros dois repositórios: rode um modelo por vez |
| `$DataDir` | pasta padrão do Strata | onde guardar o modelo |
| `$MinFreeRamGB` | `26` | abaixo disso o start avisa e para (`-Force` ignora) |
| `$ExtraArgs` | vazio | por exemplo `@('--set', 'conversation-cache-mib=0')`, que desliga o cache de conversas na RAM |

Com o modelo já ligado, aplique a mudança com `.\start-nemochonk.bat -Restart`.

## Medir

Precisa de Python 3, sem pacotes extras. Os prompts são os mesmos do repositório do Muse:

```bash
export NC_KEY="$(strata launch --show-key)"            # só no Strata oficial com --lan
python3 bench/speed.py "gyro-m mtp 256k linux"     # código, raciocínio e prosa, 3 rodadas de cada
python3 bench/filled.py "gyro-m mtp 256k linux"    # velocidade com 32K, 64K, 128K e 200K já preenchidos
```

O `filled.py` também esconde um código no meio do texto e confere se o modelo o encontra. Rodadas iguais variam uns 10 a 15%, então não trate diferenças menores como ganho.

Enquanto o modelo gera texto, confira o PCIe em outro terminal. Com um processador PCIe 4.0, o esperado é `4, 8`:

```powershell
nvidia-smi --query-gpu=pcie.link.gen.current,pcie.link.width.current --format=csv
```

Os gargalos conhecidos, o que vamos testar e a tabela de resultados estão em [GARGALOS.md](GARGALOS.md). Como usar o modelo para programar, com os prompts de cada etapa, está em [FLUXO.md](FLUXO.md).

## Opção rápida: Basalt com EXL3 de 2.18 bpw (experimental)

O [fork do Basalt da abliter8-ai](https://github.com/abliter8-ai/basalt) roda um [pack menor](https://huggingface.co/abliter8-ai/NemoChonk-Nano-95B-A7B-GSQ-RCO-EXL3-Basalt), de 30,4 GiB. Uma 5060 Ti 16 GB fez **120,8 e 138,7 tok/s** com ele, mas com prompts curtos, temperatura 0 e 128K. São menos bits que o Gyro-M e o IQ3_S, então espere perda de qualidade.

Ele usou **24,5 GiB de RAM** no teste do autor com uma 5070 Ti. Isso combina mais com Linux nativo: no WSL2 de um PC de 32 GB fica no limite. Precisa de Docker com o NVIDIA Container Toolkit.

```bash
docker build -t basalt-abliter8:0.10.0 basalt/
./basalt/download.sh
./basalt/run.sh
```

`NC_CTX=131072 ./basalt/run.sh` usa 128K, o contexto dos testes publicados.

## Problemas comuns

| Sintoma | O que fazer |
|---|---|
| Lento e com o SSD trabalhando sem parar | Falta RAM. Feche programas, use `-StopWsl` no Windows ou desça para o `GSQ-RCO-IQ3_XXS` |
| PC Windows com 32 GB lendo do SSD mesmo com RAM livre | Bug anterior à 0.2.44 ([relato](https://github.com/Niko1221/Strata/pull/11643)). Atualize com `strata update` |
| Gyro: a compilação ou o teste do motor falha | Guarde o log (`~/.local/share/nemochonk/unit-test.log`) e use o IQ3_S |
| Gyro: fica mais lento com o MTP | `NC_DRAFT=off` em `~/.config/nemochonk.env` e `start.sh --restart` |
| Não sobe por falta de VRAM | Feche navegador e jogos |
| Porta ocupada | Outro modelo está ligado. Desligue-o ou mude `$Port` |
| `strata` não é reconhecido | Abra um terminal novo depois de instalar |

## Créditos e licenças

- Gyro-M e o arquivo MTP: [agentionai](https://huggingface.co/agentionai). Motor: [fork da grogroningem-code](https://github.com/grogroningem-code/Strata) (MIT).
- [Strata](https://github.com/Niko1221/Strata) e [Basalt](https://github.com/jesdga95/basalt) (fork da [abliter8-ai](https://github.com/abliter8-ai/basalt)).
- Builds GSQ-RCO do [ISTA-DASLab](https://huggingface.co/ISTA-DASLab/NemoChonk-Nano-95B-A7B-Preview-GSQ-RCO-GGUF).
- Modelo da Mistral, sob a Mistral 5 Ecosystem Open-Weight License. Leia a licença antes de uso comercial.

Os scripts e textos deste repositório: MIT.
