@negative @regression
Feature: Cenarios negativos — comportamento da API diante de entradas invalidas

  Background:
    * url baseUrl
    * def DataUtils = Java.type('br.com.qa.karate.utils.DataUtils')

  @negative
  Scenario: Consultar pet inexistente deve retornar 404 com corpo de erro padronizado
    * def petId = DataUtils.idAleatorio()

    Given path petPath, petId
    When method get
    Then status 404
    And match response == { code: 1, type: 'error', message: 'Pet not found' }

  @negative
  Scenario: Excluir pet inexistente deve retornar 404
    * def petId = DataUtils.idAleatorio()

    Given path petPath, petId
    When method delete
    Then status 404

  @negative
  Scenario Outline: Filtro por status invalido nao deve retornar pets — <status>
    Given path petPath, 'findByStatus'
    And param status = '<status>'
    When method get
    Then status 200
    # A API responde 200 com lista vazia em vez de 400.
    # O teste fixa esse comportamento para que qualquer mudanca seja percebida.
    And match response == '#[0]'

    Examples:
      | status          |
      | inexistente     |
      | AVAILABLE       |
      | 12345           |

  @negative
  Scenario: Consulta sem o parametro obrigatorio status retorna lista vazia
    # O contrato declara `status` como parametro obrigatorio, mas a API
    # responde 200 com lista vazia em vez de 400. O teste fixa o comportamento
    # real para que uma futura correcao para 400 seja detectada.
    Given path petPath, 'findByStatus'
    When method get
    Then status 200
    And match response == '#[0]'

  @negative @known-issue
  Scenario: Id nao numerico expoe detalhe interno da implementacao
    # DEFEITO DOCUMENTADO (information disclosure):
    # a API devolve a excecao Java crua no corpo da resposta em vez de uma
    # mensagem generica. Este cenario fixa o comportamento atual para que a
    # correcao seja percebida — quando o vazamento for corrigido, o teste
    # falha e obriga a revisao consciente do contrato.
    #
    # Excluir da execucao com:  mvn test -Dkarate.tags="~@known-issue"
    Given path petPath, 'id-nao-numerico'
    When method get
    Then status 404
    And match response.message contains 'NumberFormatException'
    * karate.log('[ALERTA] a API vazou detalhe interno:', response.message)

  @negative
  Scenario: Payload JSON malformado deve ser rejeitado com 400
    Given path petPath
    And header Content-Type = 'application/json'
    And request '{ "id": '
    When method post
    Then status 400
    And match response == { code: 400, type: 'unknown', message: 'bad input' }
    # O corpo de erro nao pode conter um recurso criado
    And match response.id == '#notpresent'

  @negative
  Scenario: Atualizacao via form em pet inexistente deve retornar 404
    * def petId = DataUtils.idAleatorio()

    Given path petPath, petId
    And form field name = 'fantasma'
    And form field status = 'sold'
    When method post
    Then status 404
