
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
}
```


