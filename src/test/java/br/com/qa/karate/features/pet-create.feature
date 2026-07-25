@regression
Feature: Cadastro de pets (POST) — payloads, massa dinamica e interop com Java

  Background:
    * url baseUrl
    * def DataUtils = Java.type('br.com.qa.karate.utils.DataUtils')

  @smoke
  Scenario: Cadastrar pet a partir da massa externa deve devolver o corpo integro
    * def petId = DataUtils.idAleatorio()
    * def nome = DataUtils.nomeAleatorio('Massa-Externa')
    * def payload = testData.petBase
    * set payload.id = petId
    * set payload.name = nome

    Given path petPath
    And request payload
    When method post
    Then status 200
    # A resposta deve espelhar exatamente o payload enviado
    And match response == payload

    * def removido = call read(helper + '@remover') { petId: '#(petId)' }

  @regression
  Scenario Outline: Cadastrar pets de categorias distintas — <categoriaNome>
    * def petId = DataUtils.idAleatorio()
    * def nome = DataUtils.nomeAleatorio('<categoriaNome>')

    Given path petPath
    And request
      """
      {
        id: #(petId),
        name: '#(nome)',
        category: { id: <categoriaId>, name: '<categoriaNome>' },
        photoUrls: ['https://cdn.exemplo.com/pets/<categoriaId>.jpg'],
        tags: [{ id: <categoriaId>, name: '<tagNome>' }],
        status: 'available'
      }
      """
    When method post
    Then status 200
    And match response.id == petId
    And match response.category == { id: <categoriaId>, name: '<categoriaNome>' }
    And match response.tags[0].name == '<tagNome>'

    * def removido = call read(helper + '@remover') { petId: '#(petId)' }

    # Examples dinamico: a tabela vem do JSON externo, nao esta hardcoded aqui.
    #
    # Atencao: a expressao do Examples dinamico e avaliada em um escopo isolado,
    # antes do karate-config.js e do Background. Variaveis como `testData` NAO
    # existem ai — por isso o read() precisa ser feito inline.
    Examples:
      | read('classpath:br/com/qa/karate/data/pet-payloads.json').categorias |

  @regression
  Scenario Outline: Cadastrar pet em cada status previsto pelo contrato — <status>
    * def petId = DataUtils.idAleatorio()
    * def nome = DataUtils.nomeAleatorio('Status-<status>')

    Given path petPath
    And request { id: #(petId), name: '#(nome)', photoUrls: ['https://cdn.exemplo.com/p.jpg'], status: '<status>' }
    When method post
    Then status 200
    And match response.status == '<status>'

    Given path petPath, petId
    And retry until responseStatus == 200
    When method get
    Then status 200
    And match response.status == '<status>'

    * def removido = call read(helper + '@remover') { petId: '#(petId)' }

    Examples:
      | status    |
      | available |
      | pending   |
      | sold      |

  @regression
  Scenario: Cadastro em lote via helper deve gerar recursos independentes
    * def cadastrarPet =
      """
      function(indice) {
        var utils = Java.type('br.com.qa.karate.utils.DataUtils');
        var args = { petId: utils.idAleatorio(), nome: utils.nomeAleatorio('Lote-' + indice) };
        return karate.call('classpath:br/com/qa/karate/common/pet-helper.feature@criar', args);
      }
      """
    * def resultados = karate.repeat(3, cadastrarPet)
    * def ids = karate.map(resultados, function(r){ return r.petCriado.id })

    And match ids == '#[3] #number'

    # Nenhum id pode se repetir entre os pets criados
    * def totalUnicos =
      """
      (function(){
        var vistos = {};
        var total = 0;
        for (var i = 0; i < ids.length; i++) {
          if (!vistos[ids[i]]) { vistos[ids[i]] = true; total++; }
        }
        return total;
      })()
      """
    And match totalUnicos == 3

    # Teardown de todo o lote
    * karate.forEach(ids, function(id){ karate.call('classpath:br/com/qa/karate/common/pet-helper.feature@remover', { petId: id }) })
