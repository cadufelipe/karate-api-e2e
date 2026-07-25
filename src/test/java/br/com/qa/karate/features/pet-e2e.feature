@e2e @regression
Feature: Jornada E2E do ciclo de vida de um pet

  # Fluxo ponta a ponta em um unico cenario: o estado produzido por cada passo
  # alimenta o passo seguinte, como faria um consumidor real da API.
  #
  #   POST -> GET -> PUT -> GET -> POST (form) -> GET -> findByStatus -> DELETE -> GET (404)

  Background:
    * url baseUrl
    * def DataUtils = Java.type('br.com.qa.karate.utils.DataUtils')

  @e2e @smoke
  Scenario: Ciclo de vida completo — cadastrar, consultar, atualizar, buscar e excluir

    # ------------------------------------------------------------------
    # 1. CREATE — o pet e cadastrado com id gerado pelo proprio teste
    # ------------------------------------------------------------------
    * def petId = DataUtils.idAleatorio()
    * def nomeOriginal = DataUtils.nomeAleatorio('Rex')
    * def payload = testData.petBase
    * set payload.id = petId
    * set payload.name = nomeOriginal

    Given path petPath
    And request payload
    When method post
    Then status 200
    And match response ==
      """
      {
        id: '#(petId)',
        name: '#(nomeOriginal)',
        category: { id: 1, name: 'cachorros' },
        photoUrls: '#[1]',
        tags: '#[1]',
        status: 'available'
      }
      """
    * print 'Pet cadastrado para a jornada E2E:', petId

    # ------------------------------------------------------------------
    # 2. READ — o recurso deve estar consultavel pelo id
    # ------------------------------------------------------------------
    # A Petstore e eventualmente consistente: o retry evita falso negativo
    # sem mascarar uma indisponibilidade real (limite de 3 tentativas).
    Given path petPath, petId
    And retry until responseStatus == 200
    When method get
    Then status 200
    And match response.id == petId
    And match response.name == nomeOriginal
    And match response.status == 'available'

    # ------------------------------------------------------------------
    # 3. UPDATE (PUT) — substituicao integral do recurso
    # ------------------------------------------------------------------
    * def nomeAtualizado = DataUtils.nomeAleatorio('Rex-Atualizado')
    * def payloadAtualizado = karate.merge(payload, { name: nomeAtualizado, status: 'pending' })
    * set payloadAtualizado.category = { id: 2, name: 'gatos' }

    Given path petPath
    And request payloadAtualizado
    When method put
    Then status 200
    And match response.id == petId
    And match response.name == nomeAtualizado
    And match response.status == 'pending'
    And match response.category == { id: 2, name: 'gatos' }
    # O id permanece estavel e o nome de fato mudou
    And match response.name != nomeOriginal

    # Confirma persistencia real, e nao apenas o eco da resposta do PUT
    Given path petPath, petId
    When method get
    Then status 200
    And match response.name == nomeAtualizado
    And match response.status == 'pending'

    # ------------------------------------------------------------------
    # 4. UPDATE PARCIAL — a Petstore expoe isso via form-urlencoded
    # ------------------------------------------------------------------
    * def nomeFinal = DataUtils.nomeAleatorio('Rex-Final')

    Given path petPath, petId
    And form field name = nomeFinal
    And form field status = 'sold'
    When method post
    Then status 200
    And match response.message == '' + petId

    Given path petPath, petId
    When method get
    Then status 200
    And match response.name == nomeFinal
    And match response.status == 'sold'
    # Campos nao enviados no form devem sobreviver a atualizacao parcial
    And match response.photoUrls == payload.photoUrls

    # ------------------------------------------------------------------
    # 5. BUSCA POR FILTRO — o pet deve aparecer na consulta por status
    # ------------------------------------------------------------------
    Given path petPath, 'findByStatus'
    And param status = 'sold'
    When method get
    Then status 200
    And match response == '#[_ > 0]'
    * def idsEncontrados = $response[*].id
    And match idsEncontrados contains petId

    # ------------------------------------------------------------------
    # 6. DELETE — remocao do recurso
    # ------------------------------------------------------------------
    Given path petPath, petId
    When method delete
    Then status 200
    And match response.code == 200
    And match response.message == '' + petId

    # ------------------------------------------------------------------
    # 7. VERIFICACAO FINAL — o recurso nao existe mais
    # ------------------------------------------------------------------
    Given path petPath, petId
    When method get
    Then status 404
    And match response == { code: 1, type: 'error', message: 'Pet not found' }

    * print 'Jornada E2E concluida para o pet:', petId

  @e2e
  Scenario: Pet excluido nao pode ser consultado nem removido novamente
    * def petId = DataUtils.idAleatorio()
    * def nome = DataUtils.nomeAleatorio('Idempotencia')

    # Setup delegado ao helper reutilizavel
    * def criado = call read(helper + '@criar') { petId: '#(petId)', nome: '#(nome)' }
    * match criado.petCriado.id == petId

    Given path petPath, petId
    When method delete
    Then status 200

    # O recurso some da API
    Given path petPath, petId
    When method get
    Then status 404
    And match response.message == 'Pet not found'

    # Segunda exclusao do mesmo recurso deve ser rejeitada
    Given path petPath, petId
    When method delete
    Then status 404
