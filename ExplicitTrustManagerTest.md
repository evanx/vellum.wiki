

Say we intend to deploy hundreds of devices that connect to our private Java server to perform online transactions. We want client-authenticated SSL sockets. The question is, should we buy CA-signed certificates for each device, or use self-signed certificates?

<!--break-->

<img align="left" style="margin-left: 4px" src="http://jroller.com/evanx/resource/gnome-keys-250.png" />

<h4>CA-signed vs self-signed</h4>

CA-signed certificates are typically used for the authentication of public servers. However, our clients must trust our private server exclusively, and not any server certificate issued by some CA. So we need our own CA specific to our server, and none other.

Actually we are primarily concerned with client authentication, and we want to automate the deployment and enrollment of new devices. So we explore the efficacy of self-signed certificates for client devices, to simplify enrollment and reduce costs, without degrading security.


<h4>Rogue certificates</h4>

Self-signed peer certificates in a truststore are effectively root CA certificates. Consequently, a rogue certificate can be issued using the keystore of a trusted certificate, i.e. abusing it as a CA certificate, as follows.
```shell
$ keytool -keystore keystore.jks -alias mykey -gencert -validity 365 -rfc \
    -infile rogue.csr -outfile rogue.signed.pem -dname "CN=clientx"
```
where our compromised keystore is used sign a CSR from a rogue keystore, using Java7's <tt>keytool -gencert</tt>. (Alternatively, we could use <tt>openssl</tt>.)

The rogue certificate is trusted by virtue of being signed by a trusted certificate.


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
where we enable this trust manager for use on both client and server.

We check that the peer key certificate is trusted, i.e. the first certificate in the peer certificate chain.
```java
    private void checkTrusted(X509Certificate[] chain) 
            throws CertificateException {
        if (chain.length == 0) {
            throw new CertificateException("Invalid cert chain length");
        }
        X509Certificate trustedCertificate = certificateMap.get(
                Certificates.getCommonName(chain[0].getSubjectDN()));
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
where we lookup the trusted certificate with the same common name as the peer certificate. We check the equality of the peer certificate via its public key. This prevents a <a href="http://en.wikipedia.org/wiki/Spoofing_attack">spoofing attack</a> using a rogue certificate with the same common name.

We note that certificates are "revoked" by removing them from the truststore, and restarting our server.

Disclaimer: This trust manager is an untested prototype and should not be used in production without further review ;)

Incidently, we extract the common name as follows.
```java
public class Certificates {

    public static String getCommonName(Principal principal) throws CertificateException {
        String dname = principal.getName();
        try {
            LdapName ln = new LdapName(dname);
            for (Rdn rdn : ln.getRdns()) {
                if (rdn.getType().equalsIgnoreCase("CN")) {
                    return rdn.getValue().toString();
                }
            }
            throw new InvalidNameException("no CN: " + dname);
        } catch (Exception e) {
            throw new CertificateException(e.getMessage());
        }
    }    
}
```
where we use <tt>javax.naming.ldap.LdapName</tt>.
