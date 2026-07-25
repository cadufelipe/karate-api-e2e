@e2e @regression
Feature: Jornada E2E de pedido na loja — integracao entre os recursos Pet e Store

  # Cenario de negocio ponta a ponta atravessando dois recursos distintos:
  # o pet e cadastrado, um pedido de compra e feito para ele, o pedido e
  # consultado, cancelado e ambos os recursos sao removidos ao final.

  Background:
    * url baseUrl
    * def DataUtils = Java.type('br.com.qa.karate.utils.DataUtils')

  @e2e
  Scenario: Comprar um pet cadastrado, consultar o pedido e cancela-lo

    # ------------------------------------------------------------------
    # 1. Setup — o pet que sera comprado precisa existir
    # ------------------------------------------------------------------
    * def petId = DataUtils.idAleatorio()
    * def nomePet = DataUtils.nomeAleatorio('Pet-Pedido')
    * def criado = call read(helper + '@criar') { petId: '#(petId)', nome: '#(nomePet)' }
    * match criado.petCriado.status == 'available'

    # Estoque antes da compra, para comparacao posterior
    Given path storePath, 'inventory'
    When method get
    Then status 200
    * def disponivelAntes = response.available

    # ------------------------------------------------------------------
    # 2. Criar o pedido de compra
    # ------------------------------------------------------------------
    * def pedidoId = DataUtils.idAleatorio()
    * def dataEnvio = DataUtils.dataEnvioFutura(7)

    Given path storePath, 'order'
    And request
      """
      {
        id: #(pedidoId),
        petId: #(petId),
        quantity: 2,
        shipDate: '#(dataEnvio)',
        status: 'placed',
        complete: false
      }
      """
    When method post
    Then status 200
    And match response ==
      """
      {
        id: '#(pedidoId)',
        petId: '#(petId)',
        quantity: 2,
        shipDate: '#string',
        status: 'placed',
        complete: false
      }
      """
    * print 'Pedido criado:', pedidoId

    # ------------------------------------------------------------------
    # 3. Consultar o pedido — precisa estar persistido e vinculado ao pet
    # ------------------------------------------------------------------
    Given path storePath, 'order', pedidoId
    And retry until responseStatus == 200
    When method get
    Then status 200
    And match response.id == pedidoId
    # A ligacao entre os dois recursos e o ponto central deste teste
    And match response.petId == petId
    And match response.quantity == 2
    And match response.status == 'placed'
    And match response.complete == false

    # O pet referenciado continua consultavel de forma independente
    Given path petPath, petId
    When method get
    Then status 200
    And match response.id == petId

    # ------------------------------------------------------------------
    # 4. Cancelar o pedido
    # ------------------------------------------------------------------
    Given path storePath, 'order', pedidoId
    When method delete
    Then status 200
    And match response.message == '' + pedidoId

    # O pedido deixa de existir
    Given path storePath, 'order', pedidoId
    When method get
    Then status 404
    And match response.message == 'Order not found'

    # ------------------------------------------------------------------
    # 5. Teardown — cancelar o pedido nao pode remover o pet
    # ------------------------------------------------------------------
    Given path petPath, petId
    When method get
    Then status 200
    And match response.id == petId

    * def removido = call read(helper + '@remover') { petId: '#(petId)' }

  @e2e @negative
  Scenario: Pedido inexistente nao pode ser consultado nem cancelado
    * def pedidoId = DataUtils.idAleatorio()

    Given path storePath, 'order', pedidoId
    When method get
    Then status 404
    And match response.message == 'Order not found'

    Given path storePath, 'order', pedidoId
    When method delete
    Then status 404
