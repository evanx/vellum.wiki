

<h4>Custom trust manager</h4>

So for a private server, we should trust only client certificates that are explicitly imported into our truststore, irrespective of their certificate chain. For this purpose, we implement a custom <tt>X509TrustManager</tt>.
```java
public class ExplicitTrustManager implements X509TrustManager {
    final private Map<String, X509Certificate> certificateMap = new HashMap();

    public ExplicitTrustManager(KeyStore trustStore) throws GeneralSecurityException {
        this.delegate = KeyStores.findX509TrustManager(trustStore);
        for (String alias : Collections.list(trustStore.aliases())) {
            X509Certificate certificate = (X509Certificate) trustStore.getCertificate(alias);
            String commonName = Certificates.getCN(certificate.getSubjectDN());
            certificateMap.put(commonName, certificate);
        }
    }
    ...
}
```
where we build a map of our trusted certificates for lookup by their common name.
