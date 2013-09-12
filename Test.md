<h4><tt>DualControlGenSecKey</tt></h4>

Step 1 for any data security endeavour is to generate an encryption key, which preferrably not even root can pwn. Whereas <tt>keytool</tt> prompts for a password entered by a single admin, we introduce <tt>DualControlGenSecKey</tt> to handle multiple password submissions via SSL.

``` java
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
