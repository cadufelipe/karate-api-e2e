package br.com.qa.karate.utils;

import java.util.concurrent.ThreadLocalRandom;

/**
 * Utilitario Java exposto as features via interop do Karate:
 *
 *   * def DataUtils = Java.type('br.com.qa.karate.utils.DataUtils')
 *   * def petId = DataUtils.idAleatorio()
 *
 * A Petstore e uma instancia publica e compartilhada: gerar id e nome unicos
 * por execucao evita colisao entre cenarios rodando em paralelo e entre
 * execucoes concorrentes de outras pessoas.
 */
public final class DataUtils {

    /** Faixa alta de ids, distante da massa de exemplo mantida pela API. */
    private static final int ID_MINIMO = 1_000_000_000;
    private static final int ID_MAXIMO = 2_000_000_000;

    private DataUtils() {
        // classe utilitaria
    }

    /**
     * Id unico dentro da faixa reservada aos testes.
     * Retorna int (e nao long) de proposito: garante serializacao JSON
     * como inteiro puro, sem notacao cientifica.
     */
    public static int idAleatorio() {
        return ThreadLocalRandom.current().nextInt(ID_MINIMO, ID_MAXIMO);
    }

    /** Nome unico e rastreavel, sufixado com timestamp e numero aleatorio. */
    public static String nomeAleatorio(String prefixo) {
        return String.format("%s-%d-%d",
                prefixo,
                System.currentTimeMillis(),
                ThreadLocalRandom.current().nextInt(1000, 9999));
    }

    /** Data futura no formato aceito pelo campo shipDate da Petstore. */
    public static String dataEnvioFutura(int diasAFrente) {
        return java.time.OffsetDateTime.now(java.time.ZoneOffset.UTC)
                .plusDays(diasAFrente)
                .format(java.time.format.DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss.SSSZ"));
    }
}
