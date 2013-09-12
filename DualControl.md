
```java
public class DualControlGenSecKey {
    private int submissionCount;
    private String keyAlias;
    private String keyStoreLocation;
    private String keyStoreType;
    private String keyAlg;
    private int keySize;
    private char[] keyStorePassword;
    private Map<String, char[]> dualPasswordMap;
    private SSLContext sslContext;

    public static void main(String[] args) throws Exception {
        DualControlGenSecKey instance = new DualControlGenSecKey();
        try {
            instance.call(new VellumProperties(System.getProperties()), 
                    new ConsoleAdapter(System.console()));
        } catch (DualControlException e) {
            instance.console.writer().println(e.getMessage());
        } finally {
            instance.clear();
        }
    }
    ...
}
```

We hereby start the new 2013 "Dual Control" quadrilogy, part of the <a href="http://code.google.com/p/vellum">Enigma Posts</a>.
