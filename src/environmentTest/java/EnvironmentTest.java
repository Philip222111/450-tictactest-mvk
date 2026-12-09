import java.net.InetSocketAddress;
import java.net.Socket;
import java.net.SocketTimeoutException;
import java.net.ConnectException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.regex.Pattern;

import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.Timeout;

import static org.junit.jupiter.api.Assertions.*;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

@Timeout(15)
class EnvironmentTest {
    private static final Duration REQUEST_TIMEOUT = Duration.ofSeconds(4);
    private static final HttpClient HTTP = HttpClient.newBuilder()
            .connectTimeout(REQUEST_TIMEOUT).build();
    private static final String ENVIRONMENT = System.getProperty("environment");
    private static URI app;
    private static URI console;

    @BeforeAll
    static void readParameters() {
        assertTrue("staging".equals(ENVIRONMENT) || "prod".equals(ENVIRONMENT),
                "Pass -Penvironment=staging or -Penvironment=prod");
        app = url("appUrl");
        console = url("consoleUrl");
    }

    private static URI url(String property) {
        URI uri = URI.create(System.getProperty(property));
        assertTrue(uri.getHost() != null && ("http".equals(uri.getScheme())
                || "https".equals(uri.getScheme())), "Supply a public HTTP(S) URL via -P" + property);
        return uri;
    }

    private static HttpResponse<String> get(String path) throws Exception {
        return HTTP.send(HttpRequest.newBuilder(app.resolve(path)).timeout(REQUEST_TIMEOUT)
                .GET().build(), HttpResponse.BodyHandlers.ofString());
    }

    private static String body(String path) throws Exception {
        var response = get(path);
        assertEquals(200, response.statusCode(), path);
        return response.body();
    }

    private static String field(String config, String name, String fallback) {
        var matcher = Pattern.compile("\\b" + name + "\\s*:\\s*\"([^\"]*)\"").matcher(config);
        return matcher.find() ? matcher.group(1) : fallback;
    }

    @Test
    @DisplayName("TZ-U01 | Frontend und Konsole verwenden dieselbe Zielumgebung")
    void consoleAndBackendUseSameEnvironment() throws Exception {
        String config = body("/config.js");
        assertEquals(console, app.resolve(field(config, "consoleUrl", "")));
        assertEquals(app.resolve("/backend-version.json"),
                app.resolve(field(config, "backendVersionUrl", "/backend-version.json")));
        assertEquals(app.resolve("/terminal/"), console);
        assertTrue(body("/").contains("src=\"config.js\""));
    }

    @Test
    @DisplayName("TZ-U02 | Staging zeigt den STAGING-Hinweis")
    void stagingLabelEnabled() throws Exception {
        assumeTrue("staging".equals(ENVIRONMENT));
        assertEquals("staging", field(body("/config.js"), "environment", ""));
        assertTrue(body("/").contains("id=\"staging-label\" hidden>STAGING</p>"));
        assertTrue(body("/app.js").contains("stagingLabel.hidden = config.environment !== 'staging'"));
    }

    @Test
    @DisplayName("TZ-U03 | Prod zeigt keinen STAGING-Hinweis")
    void stagingLabelDisabledOnProd() throws Exception {
        assumeTrue("prod".equals(ENVIRONMENT));
        assertEquals("prod", field(body("/config.js"), "environment", ""));
        assertTrue(body("/").contains("id=\"staging-label\" hidden>STAGING</p>"));
        assertTrue(body("/app.js").contains("stagingLabel.hidden = config.environment !== 'staging'"));
    }

    @Test
    @DisplayName("TZ-U04 | Prod-Port 22 ist von aussen geschlossen")
    void prodDoesNotExposeSsh() throws Exception {
        assumeTrue("prod".equals(ENVIRONMENT));
        try (var socket = new Socket()) {
            socket.connect(new InetSocketAddress(app.getHost(), 22), 2000);
            fail("Prod accepts connections on port 22");
        } catch (ConnectException | SocketTimeoutException expected) {
            // Rejected or filtered.
        }
    }

    @Test
    @DisplayName("TZ-U05 | Prod gibt keine Debug- oder internen Betriebsdetails aus")
    void prodDoesNotExposeInternals() throws Exception {
        assumeTrue("prod".equals(ENVIRONMENT));
        var response = get("/.git/config");
        assertTrue(response.statusCode() == 403 || response.statusCode() == 404);
        assertFalse(response.headers().firstValue("Server").orElse("").contains("/"));
        var diagnostic = Pattern.compile("(?i)stack\\s*trace|java\\.lang\\.|/opt/tictactest|debug=true");
        assertFalse(diagnostic.matcher(response.body() + body("/") + body("/config.js")).find());
    }
}
