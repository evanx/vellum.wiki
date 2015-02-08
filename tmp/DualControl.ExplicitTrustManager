<h4>ExplicitTrustManager</h4>

See the [Explicit Trust Manager](ExplicitTrustManager) article in this [series](FinalQuadrilogy). For the completeness of this article, we include the `ExplicitTrustManager` implementation here.  

Self-signed peer certificates in a truststore are effectively root CA certificates. Consequently, a rogue certificate can be issued using the keystore of a trusted certificate. The rogue certificate is trusted by virtue of being signed by a trusted certificate. This enables an attack without having to tamper with the truststore. If we are compromised, at least we should have measures in place to hamper attacks and reduce their stealth.

Therefore, we should trust only certificates that are explicitly imported into our truststore, irrespective of their certificate chain. For this purpose, we implement a custom `X509TrustManager`.
```java
public class ExplicitTrustManager implements X509TrustManager {
   final private Map<String, X509Certificate> certificateMap = new HashMap();

   public ExplicitTrustManager(KeyStore trustStore) 
         throws GeneralSecurityException {
      for (String alias : Collections.list(trustStore.aliases())) {
         certificateMap.put(alias, (X509Certificate) 
            trustStore.getCertificate(alias));
      }
   }
    ...
}
```
where the trusted certificates in our truststore are put into a map.

We implement the methods required for an `X509TrustManager.`
```java
@Override
public X509Certificate[] getAcceptedIssuers() {
   return new X509Certificate[0];
}

@Override
public void checkClientTrusted(X509Certificate[] chain, String authType) 
      throws CertificateException {
   checkTrusted(chain);
}

@Override
public void checkServerTrusted(X509Certificate[] chain, String authType) 
      throws CertificateException {
   checkTrusted(chain);
}
```
We check that the peer key certificate is trusted, i.e. the first certificate in the peer certificate chain.
```java
private void checkTrusted(X509Certificate[] chain) 
      throws CertificateException {
   if (chain.length == 0) {
      throw new CertificateException("Invalid cert chain length");
   }
   X509Certificate trustedCertificate = certificateMap.get(
          Certificates.getCN(chain[0].getSubjectDN()));
   if (trustedCertificate == null) {
      throw new CertificateException("Untrusted peer certificate");
   }
   if (!Arrays.equals(chain[0].getPublicKey().getEncoded(),
          trustedCertificate.getPublicKey().getEncoded())) {
      throw new CertificateException("Invalid peer certificate");
   }
   trustedCertificate.checkValidity();
}
```
where we where lookup the trusted certificate with the same common name as the peer certificate. We check the equality of the peer certificate via its public key. This thwarts a spoofing attack using a rogue certificate crafted with the same common name.


