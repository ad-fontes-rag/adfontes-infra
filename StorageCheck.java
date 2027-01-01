import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;

public class StorageCheck {
  public static void main(String[] args) throws Exception {
    var directory = Path.of(System.getenv("ADFONTES_DOCUMENT_STORAGE_PATH"));
    var marker = directory.resolve(".persistence-check");
    if (args[0].equals("write")) {
      Files.writeString(marker, args[1], StandardOpenOption.CREATE_NEW);
    } else {
      if (!Files.readString(marker).equals(args[1])) {
        throw new IllegalStateException("Document volume changed during app replacement");
      }
      Files.delete(marker);
    }
  }
}
