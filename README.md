# Mistral NemoChonk Nano 95B na RTX 5060 Ti 16 GB: Strata no Windows, 256K

Roda o **NemoChonk Nano 95B** (Mistral 5 Nano: MoE de 95B no total, 6,7B ativos por token) numa **RTX 5060 Ti 16 GB** com **32 GB de RAM** e contexto de **256K**. A API é compatível com OpenAI, em `http://127.0.0.1:18080/v1`.

> **Ainda não medido nesta máquina.** Os números de velocidade abaixo são de outras pessoas. Os comandos foram conferidos com a simulação do Strata (`--plan`) e os benchmarks com um servidor de teste, mas os scripts de Windows e o container do Basalt ainda não rodaram num PC real. Os resultados entram aqui quando os 32 GB de RAM estiverem instalados.

Segue a mesma ideia do [qwen4-35b-a3b-5060ti](https://github.com/L4TN/qwen4-35b-a3b-5060ti) e do [muse-glimmer-5060ti](https://github.com/L4TN/muse-glimmer-5060ti), com uma diferença: aqui os experts **não cabem todos na VRAM**. A RAM e o PCIe passam a contar tanto quanto a placa.

## Por que essa combinação

| Escolha | Motivo |
|---|---|
| **[Strata](https://github.com/Niko1221/Strata) 0.2.44+** | Roda os GGUFs GSQ-RCO, guarda os experts mais usados na VRAM e já liga a decodificação especulativa (DMTP-5) sozinho |
| **Direto no Windows** | Sem WSL2 e Docker sobra mais RAM, e ela é o recurso mais apertado aqui |
| **[GSQ-RCO IQ3_XXS](https://huggingface.co/ISTA-DASLab/NemoChonk-Nano-95B-A7B-Preview-GSQ-RCO-GGUF)** | Mantém 99,8% da média do original e cabe em 256K com 32 GB de RAM. O IQ2_S é o plano B: ~1 ponto a menos e 2,7 GiB de RAM a menos |
| **256K de contexto** | O contexto deste modelo ocupa pouca memória. De 128K para 256K, o planejador do Strata só pede ~1,4 GiB a mais |
| **Visão desligada** | Economiza memória |

### Qualidade de cada build (medida pelo ISTA)

| Build | Tamanho | Média das tarefas | DeepSWE |
|---|---|---|---|
| Original | | 85,88 | 70,80 |
| IQ3_S | 39,97 GB | 85,76 | 69,91 |
| **IQ3_XXS (padrão)** | **37,01 GB** | **85,69** | **69,03** |
| IQ2_S (plano B) | 34,05 GB | 84,77 | 68,14 |
| IQ2_XS | 31,09 GB | 81,62 | 60,18 |
| IQ2_XXS | 28,14 GB | 82,29 | 57,52 |

### Cabe na memória?

Cálculo do planejador do Strata 0.2.44 para uma placa de 16 GB, em 256K e sem visão:

| Build | RAM usada, PC de 32 GB | Lido do SSD, PC de 32 GB | Lido do SSD, PC de 16 GB |
|---|---|---|---|
| IQ2_XXS | 16,1 GiB | 0 | 5,2 GiB |
| IQ2_S | 21,6 GiB | 0 | 10,7 GiB |
| **IQ3_XXS** | **24,3 GiB** | **0** | **13,4 GiB** |
| IQ3_S | 26,9 GiB | 0,2 GiB | 16,2 GiB |

**Com 16 GB de RAM não vale a pena:** parte do modelo é lida do SSD a cada resposta. Com 32 GB, deixe uns **26 GB livres** antes de ligar: na simulação, com 24 GiB livres 1,1 GiB já vai para o SSD. Se precisar do PC para outras coisas ao mesmo tempo, use o IQ2_S, que pede 23 GB.

### Velocidade publicada

[Strata 0.2.42](https://github.com/Niko1221/Strata/releases/tag/v0.2.42), contexto de 64K, com decodificação especulativa. A RAM dessas máquinas não foi informada.

| Placa | IQ3_S | IQ2_XXS |
|---|---|---|
| **RTX 5060 Ti 16 GB, x8** | **83,9 tok/s** | **95,9 tok/s** |
| RTX 4070 Ti Super 16 GB, PCIe 3.0 x8 | 56,2 tok/s | 90,4 tok/s |

O IQ3_XXS e o IQ2_S devem ficar entre os dois. Num PC com PCIe 3.0 e DDR4, espere menos: a estimativa para esta máquina, em conversa curta, é de 45 a 75 tok/s no IQ3_XXS e de 50 a 85 no IQ2_S.

## Requisitos

| Item | Recomendado | Observação |
|---|---|---|
| GPU | RTX 5060 Ti 16 GB | Driver da NVIDIA atualizado |
| RAM | 32 GB em dois pentes | Ligue o **XMP/DOCP**: DDR4 a 3200 tem 33% mais banda que a 2400 |
| PCIe | 4.0 | O Ryzen 5 5500 e as APUs 5600G/5700G ficam em 3.0 mesmo numa B550. O Ryzen 5 5600 usa 4.0 |
| Disco | ~50 GB livres em SSD | 37 GB do modelo, mais o draft e o motor |

## Passo a passo (Windows 11)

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

### Linux

O mesmo comando, sem os scripts:

```bash
strata launch --family nemochonk --model GSQ-RCO-IQ3_XXS --context 256k --vision off --access local --port 18080 --yes --no-tui
```

## Configuração do agente

| Campo | Valor |
|---|---|
| Base URL | `http://127.0.0.1:18080/v1` |
| Model ID | o que aparece em `http://127.0.0.1:18080/v1/models` |
| API key | qualquer (só responde neste PC) |
| Amostragem | `temperature 1.0`, `top_p 1.0`, `min_p 0.005` (já é o padrão do Strata) |
| Raciocínio | `reasoning_effort`: `none` / `low` / `high` (padrão) / `max` |

## Ajustes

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

```powershell
python bench\speed.py "strata iq3_xxs 256k"     # código, raciocínio e prosa, 3 rodadas de cada
python bench\filled.py "strata iq3_xxs 256k"    # velocidade com 32K, 64K, 128K e 200K já preenchidos
```

O `filled.py` também esconde um código no meio do texto e confere se o modelo o encontra. Rodadas iguais variam uns 10 a 15%, então não trate diferenças menores como ganho.

Enquanto o modelo gera texto, confira o PCIe em outro terminal. Com um processador PCIe 4.0, o esperado é `4, 8`:

```powershell
nvidia-smi --query-gpu=pcie.link.gen.current,pcie.link.width.current --format=csv
```

Os gargalos conhecidos, o que vamos testar e a tabela de resultados estão em [GARGALOS.md](GARGALOS.md). Como usar o modelo para programar, com os prompts de cada etapa, está em [FLUXO.md](FLUXO.md).

## Opção rápida: Basalt com EXL3 de 2.18 bpw (experimental)

O [fork do Basalt da abliter8-ai](https://github.com/abliter8-ai/basalt) roda um [pack menor](https://huggingface.co/abliter8-ai/NemoChonk-Nano-95B-A7B-GSQ-RCO-EXL3-Basalt), de 30,4 GiB. Uma 5060 Ti 16 GB fez **120,8 e 138,7 tok/s** com ele, mas com prompts curtos, temperatura 0 e 128K. São bem menos bits que o IQ3_XXS, então espere perda de qualidade.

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
| Lento e com o SSD trabalhando sem parar | Falta RAM. Feche programas, use `-StopWsl` ou desça para o `GSQ-RCO-IQ2_S` |
| PC Windows com 32 GB lendo do SSD mesmo com RAM livre | Bug anterior à 0.2.44 ([relato](https://github.com/Niko1221/Strata/pull/11643)). Atualize com `strata update` |
| Não sobe por falta de VRAM | Feche navegador e jogos |
| Porta ocupada | Outro modelo está ligado. Desligue-o ou mude `$Port` |
| `strata` não é reconhecido | Abra um terminal novo depois de instalar |

## Créditos e licenças

- [Strata](https://github.com/Niko1221/Strata) e [Basalt](https://github.com/jesdga95/basalt) (fork da [abliter8-ai](https://github.com/abliter8-ai/basalt)).
- Builds GSQ-RCO do [ISTA-DASLab](https://huggingface.co/ISTA-DASLab/NemoChonk-Nano-95B-A7B-Preview-GSQ-RCO-GGUF).
- Modelo da Mistral, sob a Mistral 5 Ecosystem Open-Weight License. Leia a licença antes de uso comercial.

Os scripts e textos deste repositório: MIT.
