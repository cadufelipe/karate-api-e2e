/**
 * Configuracao global do Karate.
 * Executado uma vez antes de cada Scenario, define o contexto compartilhado.
 *
 * Troca de ambiente:  mvn test -Dkarate.env=dev
 */
function fn() {

  var env = karate.env; // vem de -Dkarate.env
  if (!env) {
    env = 'qa';
  }
  karate.log('>> karate.env selecionado:', env);

  var config = {
    env: env,
    baseUrl: 'https://petstore.swagger.io/v2',
    petPath: '/pet',
    storePath: '/store',
    // Massa de dados estatica, compartilhada entre as features
    testData: read('classpath:br/com/qa/karate/data/pet-payloads.json'),
    // Caminho do helper reutilizavel de setup/teardown
    helper: 'classpath:br/com/qa/karate/common/pet-helper.feature'
  };

  // Overrides por ambiente — a mesma suite roda contra qualquer instancia da API
  if (env === 'dev') {
    config.baseUrl = 'https://petstore.swagger.io/v2';
  } else if (env === 'qa') {
    config.baseUrl = 'https://petstore.swagger.io/v2';
  } else if (env === 'local') {
    config.baseUrl = 'http://localhost:8080/v2';
  }

  // Timeouts de conexao/leitura (ms) — evita build travado no CI
  karate.configure('connectTimeout', 15000);
  karate.configure('readTimeout', 30000);

  // Politica padrao do `retry until`, usada onde ha consistencia eventual
  karate.configure('retry', { count: 3, interval: 2000 });

  // Cabecalhos aplicados a todas as requisicoes
  karate.configure('headers', {
    'Accept': 'application/json',
    'User-Agent': 'karate-api-e2e/1.0'
  });

  return config;
}
