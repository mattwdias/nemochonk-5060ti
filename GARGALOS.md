# Gargalos e melhorias a testar

O que limita a velocidade do NemoChonk Nano 95B neste PC, o que dá para mudar e como saber se funcionou. **O padrão (IQ3_S) ainda não foi medido nesta máquina;** o Gyro foi, [no WSL2 e com 16 GB de RAM](#medições-de-27122026-wsl2-16-gb-de-ram). "Publicado" é número de outra pessoa; "estimativa" é conta nossa.

**Regra:** não trocar inteligência por velocidade. O padrão é o **IQ3_S no Strata oficial, em 256K, no Ubuntu Server sem interface gráfica**. O IQ3_XXS é o plano B se faltar RAM (e o padrão no Windows), e nada abaixo do IQ2_S. O **Gyro-M com MTP**, o EXL3 2.18 no Basalt e o TernaryNet ficam só como teste: só entram se forem bem mais rápidos e empatarem em precisão.

## Ponto de partida

| Item | Hoje | Alvo |
|---|---|---|
| RAM | 16 GB | 32 GB em dois pentes (comprada, falta chegar) |
| Velocidade da RAM | DDR4 a 2400 (kit de 3200, XMP desligado) | 3200 |
| Processador | Ryzen 5 5500, PCIe 3.0 | Ryzen 5 5600 ou outro com PCIe 4.0 |
| Placa | RTX 5060 Ti 16 GB, x8 | a mesma |
| Overclock da GPU | memória a +2000 no Windows; no Linux precisa ser refeito | o maior valor estável (teste 8) |
| Disco | SSD SATA | só importa se faltar RAM |

**Estimativa com 32 GB e janela de 256K, sem contar o overclock da GPU:**

| Build | Conversa curta | 200K ou mais preenchidos |
|---|---|---|
| **IQ3_S (padrão)** | 30 a 55 tok/s | 20 a 40 tok/s |
| Gyro-M (teste) | 25 a 45 tok/s | 18 a 35 tok/s |
| IQ3_XXS | 45 a 70 tok/s | 28 a 48 tok/s |
| IQ2_S | 50 a 80 tok/s | 30 a 55 tok/s |

As faixas do Gyro-M e do IQ3_S foram revistas para baixo por causa do PCIe 3.0 x8. As do IQ3_XXS e do IQ2_S são da conta antiga e devem estar otimistas.

## Resumo

| # | Gargalo | Mudança | Custo | Situação |
|---|---|---|---|---|
| 1 | Falta RAM: experts lidos do SSD | 16 → 32 GB | já comprada | esperando chegar |
| 2 | Banda da RAM | ligar XMP/DOCP | grátis | a testar |
| 3 | RAM livre apertada | fechar WSL2 e programas, cache de conversas | grátis | a testar |
| 4 | Banda do PCIe | processador com PCIe 4.0 | um processador | só se o teste 4 indicar |
| 5 | Contexto cheio | conversas novas, compactar histórico | grátis | a medir |
| 6 | Leitura do prompt | reaproveitar o cache | grátis | a medir |
| 7 | VRAM: os experts não cabem todos | placa de 24 GB ou mais | alto | último recurso |
| 8 | Banda da VRAM | overclock da memória da GPU | grátis | +2000 no Windows; refazer e validar no Linux |
| 9 | Sistema operacional | Linux sem interface gráfica | grátis, dá trabalho | **escolhido como padrão**; falta medir |
| 10 | Gyro-M: experts que faltam calculados no processador | forçar o cálculo na placa | grátis | a testar |
| 11 | Gyro-M: draft que erra custa tempo | comparar MTP, lookup e desligado | grátis | a testar |

## Os gargalos

### 1. Falta de RAM

Pelo planejador do Strata 0.2.44 (placa de 16 GB, IQ3_S, 256K, sem visão), com 16 GB de RAM **16,2 GiB de experts são lidos do SSD**. Com 32 GB e 28,5 GiB livres, nada.

- **Confirmar:** o plano do `check` não avisa sobre SSD, e o disco fica parado no Gerenciador de Tarefas enquanto o modelo escreve.

### 2. Banda da RAM

Os experts que não cabem na placa ficam na RAM. De 2400 para 3200 a banda teórica sobe 33% (38,4 → 51,2 GB/s em canal duplo). O ganho em tok/s deve ser menor que isso.

- **Mudar:** ligar XMP/DOCP na BIOS. Com pentes de kits diferentes pode não estabilizar em 3200; nesse caso, tentar 3000 ou 2933.
- **Confirmar:** o `check` mostra a velocidade e o número de pentes. Rode um teste de memória antes de confiar no resultado.

### 3. RAM livre apertada

O IQ3_S em 256K usa cerca de 26 GiB de RAM. Na simulação, com 27 GiB livres cerca de 1 GiB já ia para o SSD; com 28,5, nada. O IQ3_XXS pede 26 livres e o IQ2_S, 23.

- **Mudar:** Linux sem interface gráfica (item 9), harness em outro computador e, se preciso, `NC_EXTRA="--set conversation-cache-mib=0"` em `~/.config/nemochonk.env`. No Windows: `start-nemochonk.bat -StopWsl` e navegador fechado. Desligar esse cache libera RAM, mas pode obrigar o modelo a reler conversas ao alternar entre elas.
- **Se não der:** desça para o IQ3_XXS.
- **Confirmar:** mesma velocidade com e sem o cache significa que a RAM não era o limite.

### 4. Banda do PCIe

A 5060 Ti usa 8 linhas. O Ryzen 5 5500 só tem PCIe 3.0 (~8 GB/s); com PCIe 4.0 são ~16 GB/s. A B550M já suporta 4.0.

Indício publicado (Strata 0.2.42, 64K): uma 4070 Ti Super em **PCIe 3.0 x8** fez 90,4 tok/s no IQ2_XXS e só 56,2 no IQ3_S, que é maior. A 5060 Ti fez 95,9 e 83,9 (84,9 e 72,3 sem speculative decoding). Os números são do próprio Strata, que não informa a versão do PCIe dela, nem processador, RAM ou sistema.

- **Mudar:** Ryzen 5 5600, 5600X, 5700X, 5800X ou 5800X3D. **Não servem:** 5500, 5600G, 5600GT, 5700G e 5700 sem X, todos PCIe 3.0.
- **Antes de comprar:** medir com os itens 1 a 3 resolvidos e olhar o tráfego com o modelo gerando texto. Se `rxpci` + `txpci` ficar longe de ~7.000 MB/s, o PCIe provavelmente não é o limite.

```powershell
nvidia-smi dmon -s ut
nvidia-smi --query-gpu=pcie.link.gen.current,pcie.link.width.current --format=csv
```

### 5. Contexto cheio

O tamanho da **janela** pesa pouco: de 128K para 256K são ~1,4 GiB. O que pesa é quanto dela está **preenchido**. Publicado: numa RTX 5090 (Strata 0.2.44) caiu de 333 para 219 tok/s com 60K preenchidos.

- **Mudar:** começar conversas novas por tarefa e compactar o histórico do agente.
- **Medir:** `bench\filled.py`, que testa 32K, 64K, 128K e 200K.

### 6. Leitura do prompt

Publicado em 64K: 1.364 a 1.550 tok/s na 5060 Ti e 785 a 1.256 na 4070 Ti Super em PCIe 3.0 x8. Nesse ritmo, um prompt novo de 256K leva de 3 a 5 minutos e meio (estimativa). Nas mensagens seguintes o cache evita reler tudo.

- **Mudar:** manter fixo o começo do prompt (sistema e ferramentas), para o cache valer. Os itens 2 e 4 também devem ajudar.
- **Medir:** coluna `reading tok/s` do `filled.py`.

### 7. VRAM

É a causa de fundo: o modelo tem 40 GB e a placa, 16. Mais VRAM deve dar o maior salto, e também é o mais caro. Só avaliar depois dos outros.

### 8. Banda da VRAM (overclock da memória da GPU)

No Windows, a placa roda com **+2000 na memória**; no Linux o teste começa em 0. Se for o valor do MSI Afterburner, a banda vai de ~448 para ~512 GB/s (+14%). No Muse e no Qwen4 quase tudo roda na VRAM. Aqui, o overclock só acelera a parte que está na placa: a estimativa é de **3 a 8% em tok/s**, menos que a variação entre rodadas. Deve render mais depois dos itens 2 e 4.

- **Risco:** overclock de memória alto demais pode deixar mais lento sem travar, porque a placa corrige ou repete transferências com erro.
- **Medir:** `speed.py` com 0, +1000 e +2000, pelo menos duas vezes cada. Se +2000 não ganhar de +1000, fique com o menor.
- **Validar:** `filled.py` com o contexto cheio. Se o código escondido só falhar com o overclock ligado, reduza.
- **Nos outros testes, mantenha o mesmo overclock**, senão não dá para saber o que causou o ganho.

### 9. Sistema operacional (Windows x Linux sem interface gráfica)

Não achamos teste do NemoChonk na mesma máquina nos dois sistemas. O ganho esperado é pequeno a moderado, por três motivos:

- **Mais RAM livre**, o que mais importa para o IQ3_S, que pede 28,5 GiB.
- **Mais VRAM livre:** o Ryzen 5 5500 não tem vídeo integrado, então o desktop ocupa a memória da 5060 Ti.
- **Driver:** no Windows, cada operação na fila de cópias para a placa tem um custo extra. A documentação do Strata cita ~84 µs em um caso.

WSL2 não conta: usa o driver do Windows e divide a RAM com ele. Por padrão, só enxerga [metade da RAM do PC](https://learn.microsoft.com/windows/wsl/wsl-config): com 32 GB seriam 16, pouco para o IQ3_S. O limite muda em `memory`, no `.wslconfig`. A banda da RAM e do PCIe não muda.

- **Overclock:** o MSI Afterburner não existe no Linux. Refaça com outra ferramenta, como o LACT, começando de zero e subindo aos poucos. O valor pode usar outra escala: +2000 no Afterburner pode aparecer como +4000 (não confirmado).
- **Mudar:** Ubuntu Server 24.04 com `scripts/linux/install.sh`, de preferência num SSD separado. Faça backup antes de mexer em partições.
- **Medir:** mesmo build, mesma janela e mesmos benchmarks. Refaça também a medição com o mesmo overclock da GPU, ou com zero nos dois sistemas.

### 10. Gyro-M: experts que faltam

Cerca de metade dos experts não cabe na placa. O motor mede o PCIe ao ligar e, **abaixo de 10 GB/s, calcula esses experts no processador**. Este PC deve medir uns 6 a 7 GB/s. O comentário no código cita ~0,71 ms por expert no processador e ~0,11 ms na placa num PCIe rápido; no nosso, a conta dá ~0,3 ms.

- **Mudar:** com o Gyro-M instalado e no modo de 32 GB ([GYRO.md](GYRO.md)), pôr `export STRATA_NC_COLD_GPU=1` em `~/.config/nemochonk.env` e rodar `start.sh --restart`.
- **Leitura do prompt:** já forçamos na placa (`STRATA_PCIE_COLD_PREFILL=1`, blocos de 4.096). No automático, um notebook com RTX 4090 levou 134 s para ler 22 mil tokens, contra 7 s com a placa. Para comparar, use `export STRATA_PCIE_COLD_PREFILL=0`.
- **PCIe 4.0 rende mais aqui:** um Ryzen 5 5600 (item 4) deve passar dos 10 GB/s e ligar esse caminho sozinho.
- **Confirmar:** o `check.sh` mostra a linha `PCIe H2D probe`, com `ON` ou `OFF`.

### 11. Gyro-M: speculative decoding

O MTP (`mtp-Nano-95B-A7B-Q6_K.gguf`) fica ligado no Gyro-M, com a temperatura 1.0 normal. **O ganho não é garantido.** Em 2x RTX 2080 Ti, com tudo na placa, o autor do fork mediu:

| | Sem draft | Com MTP |
|---|---|---|
| Código | 151 | 145 |
| JSON | 151 | 169 |
| Prosa | 151 | 113 |

Aqui a base é mais lenta, então o resultado pode ser outro para os dois lados: cada acerto economiza mais, mas o MTP ocupa placa e RAM, e um palpite errado pode chamar experts que estão fora dela.

- **Testar:** `NC_DRAFT=mtp`, `NC_DRAFT=lookup` (sem arquivo extra, bom para editar código que já está no prompt) e `NC_DRAFT=off`, com o `speed.py` em cada um.
- **Confirmar:** `mtp=` no `check.sh` é quanto do draft foi aceito.
- **Próximo candidato:** o drafter DFlash2 ganhou nos testes do autor (código de 151 para 173 e JSON para 209; numa RTX 4090 de notebook, de 111 para 117 e de 114 para 135). Exige converter outro arquivo, por isso ficou de fora.

## A descobrir quando a RAM chegar: Basalt com EXL3 de 2.18 bpw

A dúvida é se a velocidade compensa a perda de qualidade. **Ele não vira padrão** até medirmos.

| | IQ3_S no Strata | EXL3 2.18 no Basalt |
|---|---|---|
| **Neste PC, contexto baixo** (estimativa, com o overclock da GPU) | 30 a 55 tok/s | ~65 a 105 tok/s (conta antiga, deve estar otimista) |
| Publicado numa 5060 Ti 16 GB | 83,9 tok/s (64K) | 120,8 e 138,7 tok/s (prompts curtos, 128K) |
| Média das tarefas, contra o original | -0,1% (publicado) | ~-4% (estimativa) |
| DeepSWE (original: 70,8) | 69,9 (publicado) | ~58 a 62 (estimativa) |

Não há DeepSWE publicado do EXL3 2.18. A estimativa usa as notas do IQ2_XS e do IQ2_XXS, porque o desvio dele em relação ao original (KLD 0,093) fica perto do de um IQ2_XXS (0,109, de outro autor).

- **Medir a velocidade:** desligue o Strata (`scripts/linux/stop.sh`), suba o Basalt ([README](README.md#opção-rápida-basalt-com-exl3-de-218-bpw-experimental)) e rode os dois benchmarks, com o mesmo overclock da GPU da base.
- **Medir a precisão:** os mesmos ~10 bugs antigos nos dois modelos, como no [FLUXO.md](FLUXO.md).
- **Decidir:** se empatar nos bugs, o EXL3 vale a pena. Se errar dois ou mais a mais, fica o IQ3_S.

## Último da fila: TernaryNet

O [TernaryNet](https://huggingface.co/TernaryNet/T-NemoChonk-Nano-95B-A7B-Preview-GGUF) é o menor arquivo do NemoChonk Nano (24,65 GB). A ideia faz sentido aqui: com PCIe 3.0 e DDR4, um modelo menor deixa menos experts fora da placa. Mas, com 32 GB, o Strata aproveita melhor a mesma vantagem:

| | TernaryNet | IQ2_XXS no Strata | IQ2_S no Strata |
|---|---|---|---|
| Tamanho | 24,65 GB | 28,14 GB | 34,05 GB |
| Cabe em 32 GB de RAM sem usar o SSD | deve caber (estimativa) | sim | sim, com 23 GiB livres |
| Speculative decoding | ainda não | sim | sim |
| Experts mais usados na placa | o card não cita | sim | sim |
| DeepSWE (original: 70,8) | não publicado | 57,5 | 68,1 |

O card também mostra que ele empata em acerto com o UD-IQ2_XXS da Unsloth (89,5 e 89,4; original, 93,6), é mais lento com tudo na placa (147 contra 175 tok/s) e escreve 1,2x mais tokens. A velocidade com experts na RAM ainda não foi publicada.

- **Só testar depois da base** (IQ3_S ou IQ3_XXS no Strata, com 32 GB). Sem ela, não dá para saber se o resultado é bom.
- **Passa na frente se** sair o speculative decoding, que o autor já anunciou, se o Strata abrir o arquivo ou se alguém publicar mais de ~60 tok/s numa placa de 16 GB.
- **Como:** compilar o fork do llama.cpp indicado no card e baixar os ~25 GB. Use `--port 18080`, para o `speed.py` achar o servidor.
- **Decidir:** a mesma regra do EXL3. Precisa ser bem mais rápido e empatar com o IQ3_S nos mesmos bugs.

## O que já descartamos

| Opção | Por quê |
|---|---|
| **IQ2_XXS / IQ2_XS** | Mais rápidos, mas o DeepSWE cai de 68,1 para 57,5 / 60,2 |
| **EXL3 3.16 bpw** | Boa qualidade, mas são 41,3 GiB: o autor indica 64 GB de RAM ou mais |
| **Reduzir a janela para 128K** | Libera só ~1,4 GiB |
| **[chonk.cpp](https://github.com/V3sr/chonk.cpp/blob/main/docs/models/nemochonk.md)** | Rápido, mas com 32 GB de RAM teria de ler do SSD: pede ~64 GB no pacote padrão e 48 no Compact. Nos [testes com o IQ3_XXS](https://github.com/V3sr/chonk.cpp/blob/main/docs/benchmarks/nemochonk.md), usou 33,8 GiB |
| **llama.cpp comum, com experts fixos na RAM** | Lento: no teste do chonk.cpp numa RTX 5080 16 GB, esse modo, sem cache de experts nem draft, fez 28,9 tok/s, contra 115,9 com os dois |

## Como testar

1. Mude **uma coisa por vez**.
2. Rode os dois benchmarks, com um nome que diga o que mudou:

```bash
python3 bench/speed.py "iq3_s 256k linux ddr4-2400 pcie3 vram+0"
python3 bench/filled.py "iq3_s 256k linux ddr4-2400 pcie3 vram+0"
```

3. Anote na tabela. Rodadas iguais variam uns 10 a 15%: **só conta como efetivo o que passar disso** e se repetir numa segunda rodada.

## Medições de 27/12/2026 (WSL2, 16 GB de RAM)

As primeiras medições do NemoChonk neste PC, com contexto de 256K. O Qwen4 e o Muse entram só como comparação, e parte dos números deles é de outros dias:

| Modelo | Escrita | Leitura |
|---|---|---|
| Gyro-M | 10 a 16 tok/s | 2 a 13 tok/s em prompts curtos; 46 com 573 tokens |
| Gyro-S, ajuste inicial | 19 a 28 tok/s | 149 tok/s com 2.580 tokens |
| **Gyro-S, melhor ajuste** | **23 a 34 tok/s** | não anotada |
| Qwen4, contexto quase vazio | código 337, raciocínio 337, prosa 187 tok/s | ~1.800 a 4.000 tok/s |
| Qwen4, 145 mil tokens no contexto | código 191, prosa 146 tok/s | não anotada |
| Muse | código ~212 tok/s | ~1.600 tok/s |

- **O limite foi a RAM**, não o PCIe: veja [por que ficou lento](#por-que-ficou-lento).
- **O Gyro-S foi melhor que o Gyro-M** com 16 GB, por ser menor.
- **Prompts repetidos enganam:** o Gyro-S chegou a 44 a 52 tok/s em textos que já tinha visto, porque os experts certos já estavam na placa. Não conte com isso no uso real.
- **Não servem de base para os 32 GB:** mudam a RAM, o sistema e o build.

### Por que ficou lento

Com 16 GB, vários problemas se somaram:

1. **Parte do modelo vinha do SSD.** O Gyro-M tem 27,4 GB e não coube na placa e na RAM juntas. O SSD é SATA, e cada expert lido dele atrasa o resto.
2. **O processador calculava os experts de fora da placa.** No modo de 16 GB é sempre assim ([GYRO.md](GYRO.md#os-dois-modos)). *Estimativa:* a ~0,71 ms por expert (item 10), 100 experts por token no processador já dão 71 ms, ou ~14 tok/s. A conta é só uma ilustração, mas bate com os 10 a 16 medidos no Gyro-M.
3. **A RAM estava lenta:** XMP desligado, a 2400. *Suposição, a confirmar:* o PC usava um pente só, o que corta a banda pela metade.
4. **O WSL2** divide a RAM com o Windows e, por padrão, só enxerga metade dela.
5. **Sem MTP:** não cabia em 16 GB.

| Onde o expert está | Banda aproximada (teórica, não medida aqui) |
|---|---|
| Placa (VRAM), sem overclock | 448 GB/s |
| RAM DDR4-2400, dois pentes | 38 GB/s |
| RAM DDR4-2400, um pente | 19 GB/s |
| PCIe 3.0 x8 | ~8 GB/s; na prática, 6 a 7 (estimativa) |
| SSD SATA | ~0,5 GB/s |

**O indício está no próprio teste:** com prompts repetidos, o Gyro-S subiu de 23 a 34 para 44 a 52 tok/s no mesmo PC e no mesmo PCIe. A diferença é que os experts certos já estavam na placa.

**O PCIe 3.0 pesou pouco**, porque os experts eram calculados no processador em vez de ir para a placa. Com 32 GB ele passa a importar mais (item 4), mas é bem menos grave que o SSD.

**O que deve mudar com 32 GB:** o SSD sai do caminho, se houver RAM livre suficiente. Dois pentes a 3200 dão ~51 GB/s, até 2,7x um pente a 2400. E o speculative decoding passa a caber. Antes de medir, confira no `check` os 2 pentes, os 3200 e se não há aviso de SSD.

## Resultados

| Data | Configuração | Código | Raciocínio | Prosa | Código com 200K | Leitura com 200K | Efetivo? |
|---|---|---|---|---|---|---|---|
| | 1. Base: Linux, 32 GB, 2400, PCIe 3.0, VRAM em 0, IQ3_S 256K | | | | | | referência |
| | 1a. Base com VRAM +1000 | | | | | | |
| | 1b. Base com VRAM +2000 | | | | | | |
| | 2. + XMP 3200 | | | | | | |
| | 3. + cache de conversas desligado | | | | | | |
| | 4. + processador com PCIe 4.0 | | | | | | |
| | 5. IQ3_XXS com a melhor configuração | | | | | | |
| | 6. Windows, IQ3_XXS com a melhor configuração | | | | | | |
| | 7. Basalt, EXL3 2.18 256K, comparar com a base | | | | | | |
| 27/12/2026 | 0. Gyro-M e Gyro-S no modo de 16 GB, WSL2, 256K: [medições](#medições-de-27122026-wsl2-16-gb-de-ram) | | | | | | não comparar com os outros |
| | 8a. Gyro-M com MTP, 32 GB, comparar com a base | | | | | | |
| | 8b. Gyro-M com `STRATA_NC_COLD_GPU=1` | | | | | | |
| | 8c. Gyro-M com `NC_DRAFT=off` | | | | | | |
| | 8d. Gyro-M com `NC_DRAFT=lookup` | | | | | | |
| | 9. TernaryNet com experts na RAM, comparar com a base (por último) | | | | | | |

## Fontes

- Velocidades: [Strata 0.2.42](https://github.com/Niko1221/Strata/releases/tag/v0.2.42) e [0.2.44](https://github.com/Niko1221/Strata/releases/tag/v0.2.44)
- Gyro-M: [card da agentionai](https://huggingface.co/agentionai/NemoChonk-Nano-95B-A7B-Preview-Gyro-GGUF) e [guia do fork](https://github.com/grogroningem-code/Strata)
- Qualidade dos GGUFs: [card do ISTA](https://huggingface.co/ISTA-DASLab/NemoChonk-Nano-95B-A7B-Preview-GSQ-RCO-GGUF)
- TernaryNet: [card](https://huggingface.co/TernaryNet/T-NemoChonk-Nano-95B-A7B-Preview-GGUF)
- chonk.cpp: [benchmarks](https://github.com/V3sr/chonk.cpp/blob/main/docs/benchmarks/nemochonk.md)
- EXL3: [card da abliter8-ai](https://huggingface.co/abliter8-ai/NemoChonk-Nano-95B-A7B-GSQ-RCO-EXL3-Basalt)
- Memória: planejador do Strata 0.2.44, simulando 15,9 GiB de VRAM e 31,9 ou 15,9 GiB de RAM
