

Self-signed peer certificates in a truststore are effectively root CA certificates. Consequently, a rogue certificate can be issued using the keystore of a trusted certificate, i.e. abusing it as a CA certificate, as follows.
```java
$ keytool -keystore keystore.jks -alias mykey -gencert -infile rogue.csr -dname "CN=client" \
    -validity 365 -rfc -outfile rogue.signed.pem \
```
where our compromised keystore is used sign the CSR from the rogue keystore, using Java7's keytool -gencert.

The rogue certificate is trusted by virtue of being signed by a trusted certificate. This enables an attack without having to tamper with our truststore. D'oh! 

When we are compromised, at least we should have measures in place to hamper such attacks and reduce their stealth. Therefore, we should trust only certificates that are explicitly imported into our truststore, irrespective of their certificate chain. For this purpose, we implement a custom X509TrustManager.
```java
public class ExplicitTrustManager implements X509TrustManager {
    final private Map<String, X509Certificate> certificateMap = new HashMap();

    public ExplicitTrustManager(KeyStore trustStore) throws GeneralSecurityException {
        for (String alias : Collections.list(trustStore.aliases())) {
            certificateMap.put(alias, (X509Certificate) trustStore.getCertificate(alias));
        }
    }
    ...
}
```
where the trusted certificates in our truststore are put into a map.

We implement the methods required for an <tt>X509TrustManager</tt>.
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


<h4>Disclaimer</h4>

This trust manager is a prototype and should not be used in production without much further review.


<h4>Moreover</h4>

In an upcoming article, We'll introduce a trust manager to automate certificate enrollment, e.g. new clients' certificates are imported into a dynamic truststore when they connect for the first time.


<h4>Resources</h4>

You can browse the code for this exercise on <a href="https://github.com/evanx/vellum">github.com/evanx/vellum</a>.


<h4>Other reading</h4>

Also relating to Java crypto in this blog: <a href="https://weblogs.java.net/blog/evanx/archive/2013/01/24/password-salt">Password Salt</a> for secure passwords; and leveraging the <a href="https://weblogs.java.net/blog/evanx/archive/2012/11/07/google-authenticator-thus-enabled">Google Authenticator</a> mobile app for multi-factor authentication for your own sites.

