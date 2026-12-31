import java.net.HttpURLConnection;
import java.net.URI;

public class Readiness {
  public static void main(String[] args) throws Exception {
    var url = URI.create("http://127.0.0.1:8080/actuator/health/readiness");
    var connection = (HttpURLConnection) url.toURL().openConnection();
    connection.setInstanceFollowRedirects(false);
    connection.setConnectTimeout(1500);
    connection.setReadTimeout(2000);
    if (connection.getResponseCode() != 200) System.exit(1);
  }
}
