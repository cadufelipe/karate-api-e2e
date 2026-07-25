@ignore
Feature: Helpers reutilizaveis de setup e teardown de pets

  # Feature marcada com @ignore: nao e coletada pelo runner.
  # Existe para ser invocada por outras features via `call read(...)`,
  # concentrando o setup/teardown em um unico ponto de manutencao.
  #
  # Uso:
  #   * def criado = call read(helper + '@criar') { petId: 123, nome: 'Rex' }
  #   * def _      = call read(helper + '@remover') { petId: 123 }

  Background:
    * url baseUrl

  @criar
  Scenario: Cadastrar um pet e devolver o corpo criado
    * def payload = karate.get('payload', null)
    * def corpo =
      """
      payload != null ? payload : {
        id: petId,
        name: nome,
        category: { id: 1, name: 'cachorros' },
        photoUrls: ['https://cdn.exemplo.com/pets/1.jpg'],
        tags: [{ id: 1, name: 'vacinado' }],
        status: 'available'
      }
      """

    Given path petPath
    And request corpo
    When method post
    Then status 200
    And match response.id == corpo.id

    * def petCriado = response
    * karate.log('[setup] pet cadastrado:', response.id)

  @remover
  Scenario: Remover um pet pelo id (teardown)
    Given path petPath, petId
    When method delete
    Then status 200
    * karate.log('[teardown] pet removido:', petId)
