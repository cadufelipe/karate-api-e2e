# Testes E2E de API com Karate

[![Testes E2E de API](https://github.com/cadufelipe/karate-api-e2e/actions/workflows/ci.yml/badge.svg)](https://github.com/cadufelipe/karate-api-e2e/actions/workflows/ci.yml)
[![Karate](https://img.shields.io/badge/Karate-1.4.1-brightgreen)](https://github.com/karatelabs/karate)
[![Java](https://img.shields.io/badge/Java-17-orange)](https://adoptium.net/)
[![Maven](https://img.shields.io/badge/Maven-3.9-blue)](https://maven.apache.org/)

Suite de testes automatizados de API REST construida com [Karate DSL](https://github.com/karatelabs/karate),
cobrindo jornadas **ponta a ponta (E2E)** contra uma API publica real.

**29 cenarios**, todos executando contra a API de verdade — sem mock, sem stub, sem resposta gravada.

---

## API sob teste

[**Swagger Petstore v2**](https://petstore.swagger.io/) — `https://petstore.swagger.io/v2`

A escolha da API foi um criterio tecnico do projeto, nao um detalhe. Os requisitos eram:

| Requisito | Por que importa |
|---|---|
| CRUD com persistencia real | Sem isso nao existe E2E: um `POST` seguido de `GET` precisa devolver o recurso criado. APIs que simulam escrita (JSONPlaceholder, DummyJSON) tornam a jornada ficticia. |
| Sem autenticacao | Nenhum segredo no repositorio e nenhum `secret` obrigatorio para o CI rodar em um fork. |
| Sem limite agressivo de requisicoes | Uma suite paralela em CI diario precisa de folga. |
| Erros significativos | Cenarios negativos exigem que a API responda `404`/`400` de forma consistente. |

A primeira candidata foi a `api.restful-api.dev`, descartada apos os testes: ela impoe
**50 requisicoes por 24h** no uso anonimo e responde `405` com mensagem de limite ao
estourar a cota — o que deixaria o pipeline vermelho por motivo alheio ao codigo.
A Petstore foi validada com 35 requisicoes em rajada sem qualquer throttling.

---

## Stack

| Ferramenta | Uso |
|---|---|
| Karate DSL 1.4.1 | Framework de testes de API (BDD + asercoes + client HTTP) |
| Java 17 | Runtime e interop para geracao de massa |
| Maven + Maven Wrapper | Build — `./mvnw` dispensa Maven instalado |
| JUnit 5 | Runner e integracao com o ciclo do Maven |
| Cucumber Reporting | Relatorio HTML agregado |
| GitHub Actions | CI em push, PR, agendamento diario e disparo manual |

---

## Como executar

Requisito unico: **JDK 17+**. O Maven vem pelo wrapper.

```bash
# Suite completa (29 cenarios)
./mvnw clean test

# Apenas os testes de fumaca (10 cenarios, ~15s)
./mvnw clean test -Dkarate.tags="@smoke"

# Apenas as jornadas ponta a ponta
./mvnw clean test -Dkarate.tags="@e2e"

# Excluindo o defeito conhecido documentado
./mvnw clean test -Dkarate.tags="~@known-issue"

# Trocando o ambiente alvo
./mvnw clean test -Dkarate.env=local

# Ajustando o paralelismo (padrao: 3 threads)
./mvnw clean test -Dkarate.threads=5
```

No Windows use `mvnw.cmd` no lugar de `./mvnw`.

### Relatorios

Apos a execucao:

- `target/karate-reports/karate-summary.html` — relatorio nativo do Karate, com
  request e response completos de cada passo
- `target/cucumber-html-reports/overview-features.html` — relatorio agregado

No CI os dois sao publicados como artefato **inclusive quando a suite falha**,
que e exatamente quando eles importam.

---

## Estrutura

```
src/test/java/
├── karate-config.js                    # Configuracao global: ambientes, timeouts, headers, massa
├── logback-test.xml                    # Nivel de log por pacote
└── br/com/qa/karate/
    ├── TestRunner.java                 # Runner paralelo + geracao do relatorio HTML
    ├── common/
    │   └── pet-helper.feature          # Setup/teardown reutilizavel (@ignore)
    ├── data/
    │   └── pet-payloads.json           # Massa de dados externa
    ├── features/
    │   ├── pet-e2e.feature             # Jornada completa do ciclo de vida
    │   ├── store-order-e2e.feature     # Jornada cruzando os recursos Pet e Store
    │   ├── pet-read.feature            # Consultas, filtros e schema
    │   ├── pet-create.feature          # Cadastro e variacoes de payload
    │   └── pet-negative.feature        # Cenarios negativos
    └── utils/
        └── DataUtils.java              # Geracao de massa unica (interop Java)
```

---

## Cobertura

| Feature | Cenarios | Tags | O que cobre |
|---|:--:|---|---|
| `pet-e2e` | 2 | `@e2e @smoke` | Ciclo de vida completo e comportamento pos-exclusao |
| `store-order-e2e` | 2 | `@e2e` | Compra de um pet, consulta e cancelamento do pedido |
| `pet-read` | 8 | `@smoke` | Filtros, contrato/schema, inventario da loja |
| `pet-create` | 8 | `@regression` | Categorias, todos os status, cadastro em lote |
| `pet-negative` | 9 | `@negative` | `404`, `400`, filtros invalidos, payload malformado |
| **Total** | **29** | | |

### A jornada E2E principal

`pet-e2e.feature` executa em um unico cenario, com o estado de cada passo
alimentando o proximo — como faria um consumidor real da API:

```
POST /pet                 → cadastra e valida o corpo devolvido
GET  /pet/{id}            → confirma que o recurso existe
PUT  /pet                 → substitui integralmente
GET  /pet/{id}            → confirma persistencia (nao apenas o eco do PUT)
POST /pet/{id} (form)     → atualizacao parcial via form-urlencoded
GET  /pet/{id}            → confirma que campos nao enviados sobreviveram
GET  /pet/findByStatus    → confirma que o pet aparece no filtro
DELETE /pet/{id}          → remove
GET  /pet/{id}            → 404: o recurso deixou de existir
```

O passo mais importante e o ultimo. Um teste que so valida o `DELETE` retornando
`200` nao provou nada: provar exige consultar de novo e receber `404`.

---

## Recursos do Karate demonstrados

| Recurso | Onde |
|---|---|
| Jornada E2E com estado encadeado | `pet-e2e.feature` |
| Features reutilizaveis (`call read`) com `@ignore` | `common/pet-helper.feature` |
| Chamada de cenario por tag (`@criar` / `@remover`) | `pet-helper.feature` |
| `Scenario Outline` com tabela estatica | `pet-create.feature` |
| `Scenario Outline` dinamico, lendo massa de JSON externo | `pet-read.feature`, `pet-create.feature` |
| Validacao de schema com matchers fuzzy (`#string`, `##object`, `#[_ > 0]`) | `pet-read.feature` |
| `match each` para validar colecoes item a item | `pet-read.feature` |
| JsonPath para extrair e agregar (`$response[*].status`) | `pet-read.feature`, `pet-e2e.feature` |
| Interop com Java para geracao de massa | `utils/DataUtils.java` |
| `karate.repeat` / `karate.map` / `karate.filter` / `karate.forEach` | `pet-create.feature`, `pet-read.feature` |
| `retry until` para consistencia eventual | `pet-e2e.feature`, `store-order-e2e.feature` |
| `form field` para `application/x-www-form-urlencoded` | `pet-e2e.feature` |
| Configuracao por ambiente | `karate-config.js` |
| Execucao paralela e filtro por tags | `TestRunner.java` |

---

## Decisoes de projeto

**Setup e teardown em toda escrita.** A Petstore e uma instancia publica e
compartilhada. Todo cenario que cria um recurso o remove ao final, via helper
centralizado. Testes que sujam o ambiente alheio nao sao aceitaveis.

**Massa unica por execucao.** `DataUtils` gera ids na faixa `1.000.000.000+` e
nomes com timestamp. Sem isso, execucoes paralelas — as minhas e as de qualquer
outra pessoa usando a mesma API publica — colidiriam.

`idAleatorio()` retorna `int` e nao `long` de proposito: garante serializacao
JSON como inteiro puro, sem notacao cientifica.

**Paralelismo conservador (3 threads).** A API e de terceiros. O ganho de ir
alem nao compensa o risco de throttling no CI.

**Asercao de subconjunto, nao de igualdade.** No filtro por multiplos status,
`contains only` seria errado: pode legitimamente nao existir nenhum pet em um
dos status pedidos. A regra correta e que nenhum status **fora** do filtro
apareca — implementada com `karate.filter`.

**Retry contido.** `retry until` aparece so onde ha consistencia eventual real,
limitado a 3 tentativas. Retry generalizado transforma bug intermitente em teste
verde e destroi a confianca na suite.

---

## Achados sobre a API

Testar de verdade produz informacao sobre o sistema. Os desvios abaixo foram
encontrados durante a construcao da suite e estao **fixados como cenarios**, de
modo que qualquer mudanca de comportamento seja detectada:

| Achado | Comportamento | Onde |
|---|---|---|
| Vazamento de detalhe interno | `GET /pet/{id}` com id nao numerico devolve `java.lang.NumberFormatException` no corpo da resposta, expondo a stack interna | `pet-negative.feature` `@known-issue` |
| Parametro obrigatorio nao validado | `GET /pet/findByStatus` sem o parametro `status` responde `200` com lista vazia, em vez de `400` | `pet-negative.feature` |
| Filtro invalido silencioso | `status` invalido (`AVAILABLE`, `12345`) responde `200` com lista vazia, sem sinalizar erro | `pet-negative.feature` |

O cenario do vazamento de stack e marcado com `@known-issue`: ele afirma o
comportamento atual e **falha de proposito no dia em que for corrigido**,
forcando uma revisao consciente do contrato. Para excluir da execucao:

```bash
./mvnw clean test -Dkarate.tags="~@known-issue"
```

---

## CI

O workflow `.github/workflows/ci.yml` roda em:

- push na `main`
- pull request para a `main`
- agendamento diario as 9h (dias uteis) — a API e externa e pode regredir sem
  nenhum commit neste repositorio
- disparo manual, com escolha de tags e ambiente

---

## Licenca

MIT
