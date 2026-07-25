@smoke @regression
Feature: Consulta de pets (GET) — contrato, filtros e schema

  Background:
    * url baseUrl
    * def DataUtils = Java.type('br.com.qa.karate.utils.DataUtils')

    # Schema reutilizado pelos cenarios desta feature.
    # ## = campo opcional; # = obrigatorio.
    * def petSchema =
      """
      {
        id: '#number',
        name: '##string',
        category: '##object',
        photoUrls: '##[] #string',
        tags: '##[]',
        status: '##string'
      }
      """

  @smoke
  Scenario: Buscar pets por status deve retornar apenas pets do status pedido
    Given path petPath, 'findByStatus'
    And param status = 'available'
    When method get
    Then status 200
    And match response == '#[_ > 0]'
    # Todo item retornado precisa respeitar o filtro aplicado
    And match each response contains { status: 'available' }
    # Criterio nao funcional de aceite
    And assert responseTime < 15000

  @smoke
  Scenario: Colecao retornada deve respeitar o schema do recurso Pet
    Given path petPath, 'findByStatus'
    And param status = 'sold'
    When method get
    Then status 200
    And match header Content-Type contains 'application/json'
    # match each aponta o indice exato do item que quebrar o contrato
    And match each response == petSchema

  @regression
  Scenario: Filtro aceita multiplos status na mesma consulta
    * def statusPedidos = ['available', 'pending']

    Given path petPath, 'findByStatus'
    And param status = statusPedidos
    When method get
    Then status 200
    And match response == '#[_ > 0]'

    # A regra e de subconjunto, nao de igualdade: pode nao existir nenhum pet
    # em um dos status pedidos, mas nunca pode vir um status fora do filtro.
    # Por isso `contains only` seria a asercao errada aqui.
    * def statusRetornados = $response[*].status
    * def statusForaDoFiltro = karate.filter(statusRetornados, function(s){ return !statusPedidos.includes(s) })
    And match statusForaDoFiltro == '#[0]'

  @regression
  Scenario Outline: Consulta por status valido nao deve falhar — <status>
    Given path petPath, 'findByStatus'
    And param status = '<status>'
    When method get
    Then status 200
    And match response == '#array'

    # A expressao do Examples dinamico roda em escopo isolado, antes do
    # karate-config.js e do Background: `testData` nao existe aqui, o read()
    # precisa ser inline.
    Examples:
      | read('classpath:br/com/qa/karate/data/pet-payloads.json').statusValidos |

  @regression
  Scenario: Pet recem-cadastrado deve ser recuperavel e integro
    * def petId = DataUtils.idAleatorio()
    * def nome = DataUtils.nomeAleatorio('Consulta')
    * def criado = call read(helper + '@criar') { petId: '#(petId)', nome: '#(nome)' }

    Given path petPath, petId
    And retry until responseStatus == 200
    When method get
    Then status 200
    And match response == petSchema
    And match response.id == petId
    And match response.name == nome
    # O corpo consultado deve ser identico ao corpo devolvido na criacao
    And match response == criado.petCriado

    * def removido = call read(helper + '@remover') { petId: '#(petId)' }

  @regression
  Scenario: Inventario da loja deve expor as contagens por status
    Given path storePath, 'inventory'
    When method get
    Then status 200
    And match response == '#object'
    # A API mantem chaves livres (dados sujos vindos de terceiros),
    # mas os status oficiais precisam existir e ser numericos
    And match response contains { available: '#number' }
    And match response contains { pending: '#number' }
    And match response contains { sold: '#number' }
    And assert response.available > 0
