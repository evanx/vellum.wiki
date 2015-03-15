

In a recent blog <a href="https://weblogs.java.net/blog/evanx/archive/2015/02/07/final-quadrilogy-java-crypto-featuring-dual-control-pci-compliance">entry</a>, I publicized my <a href="https://github.com/evanx/vellum/wiki/FinalQuadrilogy">Final Quadrilogy</a> on Java SSL.

This article is a much shortened version of the <a href="https://github.com/evanx/vellum/wiki/LocalCa">Local CA</a> article in that series.


<h4>Overview</h4>

CA-signed certificates are used for public server authentication. In this article, we consider a private network of devices connecting to our servers i.e. via client-authenticated SSL, where devices have client certificates which we explicitly trust, and none other.

Let's setup a private CA to sign certificates with our own CA key. We will sign our server certificates, and discuss signing client certificates as well.

<img align="right" style="margin-left:4px" src="http://evanx.github.io/images/jroller/Gnome-application-certificate-250-crop.png">


<h4>Keystore vs truststore</h4>

A "keystore" contains a private key, which has a public key certificate. Additionally the keystore must contain the certificate chain of that key certificate, through to its root certificate, which is self-signed by definition.
 
A "truststore" contains peer or CA certificates that we trust. By definition we trust any peer certificate chain that includes a certificate in our truststore. That is to say, if our truststore contains a CA certificate, then we trust all certificates issued by that CA.

Note that since the keystore must contain the certificate chain of the key certificate, whereas the truststore must not contain the certificate chain of included trusted certificates, they differ critically in this respect. 


<h4>Client certificate management</h4>

Clearly a certificate with a duplicate common name impersonates the original certificate with that name. So when issuing a client certificate, we must take care to ensure the uniqueness of its "Common Name," and should add the certificate (or at least its unique identifier) to a registry of some sort. 

In order to review access, we clearly require a perfect record of all issued certificates. If a certificate is signed but not recorded, or its record is deleted, our server is forever vulnerable to that rogue certificate. 

We could record our signed certificates into a keystore file as follows.
<pre>
$ keytool -keystore server.issued.jks -importcert -alias client \
      -file client.pem 

Certificate was added to keystore
</pre>
where this is not a truststore per se, but just a database of issued certificates. 

Interestingly, we consider signing our client certificates to avoid having such a truststore containing all our clients' self-signed certificates, but nevertheless end up with one, which is telling.

We could similarly record revoked client certificates. However for private networks where the number of certificates is relatively small, it is simpler and more secure to trust clients explicitly, rather than implicitly trusting all client certificates signed by our CA, and then having to manage revocation lists.

If the number of clients is large, then probably we need to automate enrollment, which is addressed in the companion article <a href="https://github.com/evanx/vellum/wiki/ClientAuthentication">Client Authentication</a> in this series, which proposes a dynamic SQL truststore for client certificates.

Alternatively we might use a client certificate authentication server, e.g. my <a href="https://github.com/evanx/authserver">github.com/evanx/authserver</a>, which I was prompted to build by writing this article. However, it is Node and not Java.


<h4>Self-signed client certificates</h4>

We prefer self-signed client certificates which are explicitly imported into our server truststore, where they can be reviewed. In this case, they are "revoked" by removing them from the truststore.

However, self-signed client keys are effectively CA keys, and so rogue certificates can be created using compromised client keys, e.g. using <tt>keytool -gencert.</tt> So we implement a custom <tt>TrustManager,</tt> as presented in the <a href="https://github.com/evanx/vellum/wiki/ExplicitTrustManager">Explicit Trust Manager</a> article in this series.

If using self-signed server certificates, then this explicit trust manager would protect clients against rogue certificates issued by a compromised server key. However, we must detect when our server has been compromised, and then generate a new server key. In this event, we must update each client's truststore appropriately, which might be quite a burden.

So the best approach for a private server is to sign its certificate using an offline CA key. Our private clients trust its root CA certificate, which cannot be compromised (except by physical access). In the event that our server is compromised, we can generate a new server key, sign it using our offline CA key, and our clients are unaffected.

Note that it does not help to buy a server certificate from a public CA, as our clients must trust only our private server, and not any server signed that by that CA. Clearly we need a CA key specific to our server, and none other.


<h4>Root CA certificate</h4>

Naturally, self-signed certificate (i.e. a root certificate e.g. a CA certificate) is its own signing or "issuing" certificate. Therefore its "Issuer" and "Subject" are the same. For example, inspect a GoDaddy root certificate yourself as follows.
<pre>
$ curl -s https://certs.godaddy.com/repository/gd-class2-root.crt | 
    openssl x509 -text | grep 'Issuer:\|Subject:'
</pre>


<h4>Local CA key</h4>

While our server naturally resides in a DMZ accessible to the Internet, our CA key should be isolated on a more secure internal machine. In fact, our root CA key should be generated offline, where it can never be compromised. In this case, we would transfer the "Certificate Signing Request" (CSR) to our offline CA computer, and return its signed certificate e.g. using a USB stick.


<h4>Server certificate signing</h4>

We create a keystore containing a private key and its self-signed certificate (for starters) using <tt>keytool -genkeypair.</tt>
<pre>
$ keytool -keystore server.jks -genkeypair -alias server -noprompt \
      -dname "CN=server.com" -keyalg rsa -keysize 2048 -validity 365
</pre>

Naturally the common name of a server certificate is its domain name. This is validated by the client e.g. the browser, that the certificate's "Common Name" matches the host name used to lookup its IP address.

We export a "Certificate Signing Request" (CSR) using <tt>-certreq.</tt>
<pre>
$ keytool -keystore server.jks -alias server -certreq -rfc \
      -file server.csr
</pre>

We can sign the CSR using using <tt>-gencert.</tt> 
<pre>
$ keytool -keystore ca.jks -alias ca -gencert -infile server.csr \
      -dname "CN=server.com" \
      -validity 365 -rfc -outfile server.signed.pem \
      -ext BasicConstraints:critical=ca:false,pathlen:0 \
      -ext KeyUsage:critical=keyEncipherment \
      -ext ExtendedKeyUsage:critical=serverAuth
</pre>
where we set the X509v3 extensions to restrict the key usage for good measure, as we see for certificates we buy from a public CA.

We import this signed certificate reply into our server keystore. But keytool will not allow a signed certificate to be imported unless its parent certificate chain is already present in the keystore. So we must import our CA cert first.
<pre>
$ keytool -keystore server.jks -alias ca -importcert -file ca.pem

$ keytool -keystore server.jks -alias server -importcert \
      -file server.signed.pem
</pre>


<h4>Certificate chain</h4>

We can list the certificate chain as follows.
<pre>
$ keytool -keystore server.jks -alias server -list -v
...
Certificate chain length: 2

Certificate[1]:
Owner: CN=server.com
Issuer: CN=ca

Certificate[2]:
Owner: CN=ca
Issuer: CN=ca
</pre>

The first certificate of the chain is our key certificate, and the last certificate is the root CA certificate. By definition the "root" certificate of a chain is self-signed.


<h4>openssl</h4>

We can use openssl to connect to the SSLServerSocket and inspect its key certificate chain as follows.
<pre>
$ openssl s_client -connect localhost:4444
...
Certificate chain
 0 s:/CN=server.com
   i:/CN=ca
 1 s:/CN=ca
   i:/CN=ca
</pre>

This demonstrates why the keystore requires a certificate chain, i.e. to send to the peer for validation. The peer validates the chain, and checks it against our trusted certificates. It stops checking as soon as it encounters a certificate in the chain that it trusts. Therefore the chain for a trusted certificate need not be stored in the truststore, and actually must not be, otherwise we trust <i>any</i> certificate issued by that trusted certificate's root, irrespective of the trusted certificate itself. For example, if our clients must trust only our server, whose certificate happens to be issued by GoDaddy, we certainly don't want those private clients to trust any server with a certificate issued by GoDaddy.


<h4>Client keystore</h4>

We create the private keystore on each of our clients.
<pre>
$ keytool -keystore client.jks -genkeypair -keyalg rsa -keysize 2048 \
      -validity 365 -alias client -dname "CN=client"
</pre>
We print our certificate as PEM text using -exportcert -rfc.
<pre>
$ keytool -keystore client.jks -alias client -exportcert -rfc 
----BEGIN CERTIFICATE-----
MIIDxTCCAq2gAwIBAgIBADANBgkqhkiG9w0BAQsFADCBgzELMAkGA1UEBhMCVVMx
...
</pre>
We inspect the certificate using openssl.
<pre>
$ keytool -keystore client.jks -alias client -exportcert -rfc |
    openssl x509 -text -in client.pem
Enter keystore password:
Certificate:
    Data:
        Version: 3 (0x2)
        Serial Number: 345747950 (0x149bb1ee)
    Signature Algorithm: sha256WithRSAEncryption
        Issuer: CN=client
        Validity
            Not Before: Feb 14 11:27:19 2015 GMT
            Not After : Feb 14 11:27:19 2016 GMT
        Subject: CN=client
        Subject Public Key Info:
            Public Key Algorithm: rsaEncryption
                Public-Key: (2048 bit)
...
</pre>
We import each client's self-signed certificate into our server truststore.
<pre>
$ keytool -keystore server.trust.jks -alias client -importcert \
      -file client.pem
</pre>


<h4>Conclusion</h4>

Public CA certificates are typically used for public server authentication. However, we are primarily concerned with client authentication for access to a private server. 

<img align="right" style="margin-left:4px" src="http://evanx.github.io/images/jroller/gnome-keys-250.png" />

Our clients should trust only our server, and not any server certificate issued by some public CA. Naturally, if our server is compromised, we need to change our server key. In this event, if our clients specifically trust our server, then we must update every client's truststore. To avoid this burden, we rather use an offline server CA key to sign our server certificate. Our clients trust that private CA certificate, and so are unaffected by a server key change.

We could similarly sign our client certificates. But then we must then support certificate revocation. To avoid that burden, we prefer self-signed client certificates.

However, we note that self-signed client certificates are effectively CA certificates, and so compromised client keys can be used to create rogue certificates. So we implement a custom trust manager to ensure that the peer's key certificate is in the truststore, and disregard its chain.


<h4>Further reading</h4>

 See the companion article <a href="https://weblogs.java.net/blog/evanx/archive/2015/02/13/explicit-trust-manager-self-signed-certificates">Explicit Trust Manager</a>.

This is part of <a href="https://weblogs.java.net/blog/evanx/archive/2015/02/07/final-quadrilogy-java-crypto-featuring-dual-control-pci-compliance">Final Quadrilogy</a> on Java crypto. 

<a href="https://twitter.com/evanxsummers">@evanxsummers</a>

