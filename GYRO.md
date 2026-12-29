# Tutorial: Gyro-M na RTX 5060 Ti

O **Gyro-M** (27,4 GB) é a opção experimental deste repositório; o padrão é o IQ3_S. Há um modo para 16 GB e outro para 32 GB de RAM, e o script escolhe pela memória instalada.

> **Só o modo de 16 GB foi medido neste PC**, e no WSL2: [resultados](#medido-neste-pc). O de 32 GB, ainda não. As contas de RAM vêm do código do motor. O [fork do Strata](https://github.com/grogroningem-code/Strata) é experimental, e não achamos teste publicado em RTX 50.

## Os dois modos

| | 16 GB | 32 GB |
|---|---|---|
| Para que serve | **ver funcionando** e conferir as respostas | **uso real** e comparação com o IQ3_S |
| RAM livre necessária | ~14,5 GiB, no limite | ~26 GiB |
| O que fica na RAM | só os experts que não couberam na placa | todos os experts |
| Experts fora da placa | sempre no processador | podem ser calculados na placa |
| Contexto | 256K | 256K |
| Speculative decoding (MTP) | desligado: não cabe | ligado |
| Prompt longo | **muito lento** | lido na placa |

**256K com 16 GB:** a janela vazia custa pouco (~0,2 GiB), e cheia ocupa mais ~0,6 GiB de RAM. Mas encher é inviável nesse modo, porque a leitura do prompt é muito lenta.

**MTP com 16 GB:** pede mais ~1,7 GiB, e o Gyro-M já está no limite. O Gyro-S teria espaço, mas não funciona com o MTP. A alternativa é o `lookup`, na [seção 3](#3-com-16-gb-de-ram).

**A velocidade com 16 GB não diz como vai ficar com 32 GB.** Não use para decidir entre o Gyro-M e o IQ3_S.

## 1. Preparar

Instale o **Ubuntu Server 24.04 no SSD** ([passos 1 e 2 do README](README.md#passo-a-passo-ubuntu-server-2404)). Não rode direto do pendrive. Deixe pelo menos 40 GB livres.

**WSL2:** o motor funciona nele, e foi assim que medimos, mas sem o `install.sh`, que para ao detectar o WSL2. Também não é o ideal, porque o Windows divide a RAM com ele e, por padrão, só libera metade.

## 2. Instalar (igual nos dois modos)

```bash
git clone https://github.com/mattwdias/nemochonk-5060ti.git
cd nemochonk-5060ti
mkdir -p ~/.config && echo 'NC_ENGINE=gyro' >> ~/.config/nemochonk.env
./scripts/linux/install.sh --no-boot
```

O script instala o driver e o compilador da NVIDIA, compila o motor, roda o teste dele na placa, baixa o modelo (conferido por SHA-256) e liga. Depois do driver ele pede para reiniciar: rode `sudo reboot`, volte à pasta e repita a última linha.

## 3. Com 16 GB de RAM

Confira o modo e a RAM livre:

```bash
./scripts/linux/check.sh
```

Deve aparecer `Gyro-M (modo de 16 GB)`. Feche todo o resto: o Gyro-M só liga com **14,5 GiB livres**.

**Se faltar RAM ou o motor cair ao carregar, use o Gyro-S** (23,2 GB, pede ~11,5 GiB livres, um pouco menos fiel). Ele baixa outro arquivo e precisa de mais 24 GB de disco:

```bash
echo 'NC_GYRO=S' >> ~/.config/nemochonk.env
./scripts/linux/start.sh --restart
```

**Speculative decoding que dá para tentar hoje.** O MTP não cabe em 16 GB, mas o `lookup` não usa arquivo extra. Ele ajuda quando a resposta repete partes do prompt, como ao editar código que você colou:

```bash
echo 'NC_DRAFT=lookup' >> ~/.config/nemochonk.env
./scripts/linux/start.sh --restart
```

Compare com o `bench/speed.py` antes e depois. Para desligar, apague a linha e religue.

Comece com prompts curtos. Com esse caminho no processador, um notebook com RTX 4090 levou 134 s para ler 22 mil tokens. Harness costuma mandar prompts grandes logo na primeira mensagem, então deixe-o para os 32 GB. Se faltar pouca RAM, `NC_CONTEXT=64k` no mesmo arquivo alivia um pouco.

## 4. Com 32 GB de RAM

Instalado o segundo pente, ligue o XMP na BIOS. Apague de `~/.config/nemochonk.env` as linhas `NC_DRAFT`, `NC_CONTEXT` e `NC_GYRO=S`, se tiver usado alguma: com `NC_DRAFT=lookup` lá, o MTP não liga. Depois:

```bash
./scripts/linux/start.sh --restart
```

O modo muda sozinho: MTP ligado (baixa mais 1,8 GB) e leitura do prompt na placa. Confira com o `check.sh`, que deve mostrar `modo de 32 GB`.

Faça os testes nesta ordem, mudando uma linha do arquivo por vez e religando com `--restart`:

| Teste | Linha em `~/.config/nemochonk.env` |
|---|---|
| Calcular na placa os experts que faltam (o mais promissor) | `export STRATA_NC_COLD_GPU=1` |
| Sem speculative decoding | `NC_DRAFT=off` |
| Draft sem arquivo extra, bom para editar código | `NC_DRAFT=lookup` |

O porquê de cada um está em [GARGALOS.md](GARGALOS.md).

## Usar e medir

```bash
./scripts/linux/start.sh     # liga
./scripts/linux/stop.sh      # desliga
python3 bench/speed.py "gyro-m 16gb 256k"       # nos 32 GB: "gyro-m mtp 32gb 256k"
```

Com 32 GB, rode também o `bench/filled.py`, que enche o contexto até 200K. **Não rode com 16 GB:** a leitura demoraria demais.

Depois de alguns minutos de uso, religue com `--restart`: o motor passa a carregar primeiro os experts que você mais usa.

A API fica em `http://127.0.0.1:18080/v1` e **não tem chave**, então só atende o próprio PC. De outro computador, abra um túnel e use o mesmo endereço:

```bash
ssh -N -L 18080:127.0.0.1:18080 usuario@IP-DO-PC
```

## Medido neste PC

Em 27/12/2026, no WSL2, com 16 GB de RAM e contexto de 256K:

| Versão | Escrita | Leitura |
|---|---|---|
| Gyro-M | 10 a 16 tok/s | 2 a 13 tok/s em prompts curtos; 46 com 573 tokens |
| Gyro-S, ajuste inicial | 19 a 28 tok/s | 149 tok/s com 2.580 tokens |
| **Gyro-S, melhor ajuste** | **23 a 34 tok/s** | não anotada |

**Com 16 GB, use o Gyro-S.** O limite foi a RAM: o modelo não coube na placa e na RAM juntas, e parte dele era lida do SSD. A comparação com o Qwen4 e o Muse está em [GARGALOS.md](GARGALOS.md#medições-de-27122026-wsl2-16-gb-de-ram), junto com [por que ficou lento](GARGALOS.md#por-que-ficou-lento).

## Voltar ao IQ3_S

Só com 32 GB. Pede 55 GB livres no disco na primeira vez:

```bash
./scripts/linux/stop.sh
sed -i '/^NC_ENGINE=/d' ~/.config/nemochonk.env
./scripts/linux/install.sh --lan
```

## Se der errado

| Sintoma | O que fazer |
|---|---|
| A compilação ou o teste do motor falha | Guarde `~/.local/share/nemochonk/unit-test.log`. Nesse caso o caminho é o IQ3_S |
| `so ha X GiB de RAM livres` | Feche programas ou use o Gyro-S |
| O motor para ao carregar | Veja `~/.local/share/nemochonk/server.log`. Com 16 GB, o mais provável é falta de RAM |

## Qualidade

Medida pelo autor do quant:

| | Original | Gyro-M |
|---|---|---|
| 152 tarefas de agente de código | 129,5 | 132 (uma rodada; o ruído é de ~8 tarefas) |
| Desvio do original em código (KLD) | 0 | 0,039, com o mesmo token mais provável em 95,7% das vezes |
| Desvio do original em texto geral (KLD) | 0 | 0,078 |

Não há DeepSWE publicado do Gyro-M. O IQ3_S tem, e perde só 1,3%. Por isso vale comparar os dois nos mesmos bugs antes de confiar ([FLUXO.md](FLUXO.md)).

