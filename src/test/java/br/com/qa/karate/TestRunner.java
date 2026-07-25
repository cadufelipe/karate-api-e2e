package br.com.qa.karate;

import com.intuit.karate.Results;
import com.intuit.karate.Runner;
import net.masterthought.cucumber.Configuration;
import net.masterthought.cucumber.ReportBuilder;
import org.apache.commons.io.FileUtils;
import org.junit.jupiter.api.Test;

import java.io.File;
import java.util.ArrayList;
import java.util.Collection;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * Runner unico da suite.
 *
 * Execucao completa:      mvn clean test
 * Somente smoke:          mvn clean test -Dkarate.tags="@smoke"
 * Somente E2E:            mvn clean test -Dkarate.tags="@e2e"
 * Excluindo um grupo:     mvn clean test -Dkarate.tags="~@known-issue"
 * Trocando o ambiente:    mvn clean test -Dkarate.env=dev
 * Ajustando paralelismo:  mvn clean test -Dkarate.threads=3
 */
class TestRunner {

    private static final String FEATURES_PATH = "classpath:br/com/qa/karate";
    private static final String REPORT_DIR = "target/karate-reports";

    /**
     * A Petstore e uma instancia publica compartilhada. Paralelismo baixo por
     * padrao para nao sobrecarregar a API nem provocar throttling no CI.
     */
    private static final String THREADS_PADRAO = "3";

    @Test
    void executarSuite() {
        int threads = Integer.parseInt(System.getProperty("karate.threads", THREADS_PADRAO));
        String tags = System.getProperty("karate.tags");

        Runner.Builder<?> builder = Runner.path(FEATURES_PATH)
                .outputCucumberJson(true)
                .reportDir(REPORT_DIR);

        // Filtro de tags opcional: -Dkarate.tags="@smoke" ou "~@known-issue"
        if (tags != null && !tags.isBlank()) {
            builder = builder.tags(tags.split("\\s*,\\s*"));
        }

        Results results = builder.parallel(threads);

        gerarRelatorioHtml(REPORT_DIR);

        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    /**
     * Converte os JSON produzidos pelo Karate em um relatorio HTML agregado,
     * publicado como artefato do pipeline.
     */
    private static void gerarRelatorioHtml(String karateOutputPath) {
        File diretorio = new File(karateOutputPath);
        if (!diretorio.exists()) {
            return;
        }

        Collection<File> arquivosJson = FileUtils.listFiles(diretorio, new String[]{"json"}, true);
        if (arquivosJson.isEmpty()) {
            return;
        }

        List<String> caminhos = new ArrayList<>(arquivosJson.size());
        arquivosJson.forEach(arquivo -> caminhos.add(arquivo.getAbsolutePath()));

        Configuration config = new Configuration(new File("target"), "karate-api-e2e");
        config.addClassifications("Projeto", "Testes E2E de API publica com Karate");
        config.addClassifications("API sob teste", "Swagger Petstore v2");
        config.addClassifications("Ambiente", System.getProperty("karate.env", "qa"));

        new ReportBuilder(caminhos, config).generateReports();
    }
}
