# Fluxo de trabalho: precisão primeiro

Como usar o NemoChonk Nano 95B (Gyro-M) para programar neste PC. A prioridade é **acertar**, mesmo que demore. O fluxo é uma proposta: ainda não foi testado com este modelo nesta máquina.

## Qual modelo usar

| Situação | Modelo |
|---|---|
| **Precisa acertar e dá para esperar** (padrão) | NemoChonk em tudo |
| **Brownfield:** mexer em sistema que já existe | NemoChonk no discovery, no plano e na revisão. No build também, ou Qwen4 se ele for grande |
| **Greenfield que vai para produção** | NemoChonk na arquitetura e no plano, Qwen4 no build, NemoChonk na revisão dos marcos |
| **Protótipo, script, ferramenta pequena** | Só Qwen4 |

Os dois modelos não cabem juntos na placa, e cada troca custa alguns minutos. Troque por etapa, nunca por mensagem. Em tarefa pequena ou média, ficar só no NemoChonk pode empatar no tempo.

**Greenfield vira brownfield** quando o projeto já tem regras que você não lembra de cabeça, ou quando uma mudança começa a quebrar outra parte.

### Quanto demora

Só para gerar 50 mil tokens, contando o raciocínio. Leitura de arquivos e testes entram por fora.

| Modelo | tok/s | Tempo |
|---|---|---|
| NemoChonk Gyro-M, conversa curta | 25 a 45 (estimado) | 19 a 33 min |
| NemoChonk Gyro-M, 200K+ preenchidos | 18 a 35 (estimado) | 24 a 46 min |
| Qwen4, código | 160 a 200 (medido) | 4 a 5 min |

## Regras de precisão

1. **Testes antes de mexer.** Trave o comportamento atual com testes. É a única prova que não depende da opinião do modelo.
2. **Toda afirmação do discovery com `arquivo:linha`.** O que não foi confirmado entra como hipótese.
3. **Você aprova o `PLAN.md`** antes de qualquer código.
4. **Um passo do plano por sessão**, começando do `DISCOVERY.md` e do `PLAN.md`, não da conversa antiga.
5. **Revisão em sessão nova**, só com o diff, o discovery e o plano.
6. **Contexto abaixo de ~100K sempre que der.** Os 256K são folga, não meta: com o contexto cheio o modelo fica mais lento e pode deixar passar detalhes.
7. **Raciocínio `high` por padrão e `max` no plano e na revisão.**
8. **Se o código não bater com o plano, parar e avisar.** Nada de improvisar.

## Etapas em brownfield

### 1. Discovery (`high`)

Uma parte do sistema por vez. Se passar de ~100K, salve o que achou e continue em outra sessão.

```text
Tarefa: <o que precisa mudar>

Investigue o sistema antes de propor qualquer solução. Não altere código.
- Use busca para achar quem chama, quem grava no banco, configurações, jobs e integrações envolvidos. Leia só o necessário.
- Escreva DISCOVERY.md seguindo o modelo abaixo.
- Toda afirmação precisa de arquivo:linha. Se não confirmou no código, ponha em "Hipóteses".
- Termine com as perguntas que só eu posso responder.
```

Modelo do `DISCOVERY.md`:

```markdown
# Discovery: <tarefa>
## Como funciona hoje
<fluxo passo a passo, com arquivo:linha>
## Quem depende disso
<chamadas, tabelas, jobs, integrações, com arquivo:linha>
## Regras de negócio escondidas
## Testes que já existem e o que não está coberto
## Riscos
## Hipóteses (não confirmadas)
## Perguntas
```

### 2. Plano (`max`, na mesma sessão)

```text
Com base no DISCOVERY.md e nas minhas respostas, escreva PLAN.md seguindo o modelo abaixo.
- Passos pequenos, cada um testável e fácil de desfazer.
- O primeiro passo é travar o comportamento atual com testes.
- Quem for executar não verá esta conversa: o plano precisa bastar sozinho.
Não altere código.
```

Modelo do `PLAN.md`:

```markdown
# Plano: <tarefa>
## Objetivo e critério de pronto
## O que não pode mudar
## Passos
### 1. <nome>
- Arquivos:
- Mudança:
- Teste e comando para rodar:
- Como desfazer:
## Fora do escopo
```

**Pare aqui, leia e aprove o plano.**

### 3. Build (`high`, uma sessão por passo)

```text
Leia DISCOVERY.md e PLAN.md. Execute somente o passo <N>.
- Rode os testes do passo e mostre a saída.
- Se o código não bater com o plano, pare e explique a diferença, sem improvisar.
- Não mexa em nada fora dos arquivos do passo.
```

Faça um commit por passo. Se o mesmo erro aparecer duas vezes, volte ao plano em vez de insistir.

### 4. Revisão (`max`, sessão nova)

```text
Leia DISCOVERY.md, PLAN.md e o diff. Procure erros, não elogie.
- O que mudou de comportamento além do que o plano pedia?
- O que depende do código alterado e não foi testado?
- Cada problema com arquivo:linha e um exemplo concreto de como ele falha.
Não altere código.
```

## Greenfield para produção

1. **NemoChonk, `max`:** arquitetura, banco, autenticação, módulos e contratos de API no `PLAN.md`. São as decisões caras de mudar depois.
2. **Qwen4:** uma fatia que funcione de ponta a ponta, com testes, e crescer a partir dela em commits pequenos.
3. **NemoChonk:** revisão nos marcos importantes, ou quando o Qwen4 errar a mesma coisa duas vezes.

## Como saber se dá para confiar

O `bench\filled.py` esconde um código no texto e confere se o modelo o acha, mas é um teste fácil. O melhor teste é real: pegue um bug antigo que você já sabe como foi resolvido, volte o código para antes da correção e peça só o discovery, sem contar a resposta.

| Data | Bug | Achou a causa? | `arquivo:linha` certos? | Afirmações erradas | Contexto usado |
|---|---|---|---|---|---|
| | | | | | |
