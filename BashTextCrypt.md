
<h2>Bash script to keep an encrypted text file of passwords</h2>

<img align="right" style="margin-left: 4px" src="http://jroller.com/evanx/resource/gnome-keys-250.png" width="175" />

On a secret cloud server, with ssh key access only, I like to keep a encrypted text file with passwords that I can never remember e.g. because I seldom use some of them, and/or have too many of them. 

The following bash script prompts for a password for encryption using openssl, decrypts the file, lets me vi the plain text contents, and then encrypts it again.

```shell
```

Note the `EXIT` signal trap to ensure that we remove the temporary plain text copy.

We use AES symmetric encryption courtesy of openssl, and also elect for the file to Base64 encoded.

The shell must be run with `bash` rather than `sh` for the `read -s` to work.

```shell
$ bash edit.sh
Password: 
Removing info.txt
total 4
-rw-r--r-- 1 root root 45 Feb  7 13:02 info.enc
U2FsdGVkX1+f85jAdlprDPcYpMVTKThgw/yKdawuX+s=
```

The next exercise is to rewrite this is Node.js, whose crypto uses openssl under the hood ;)

<blockquote class="twitter-tweet" lang="en"><p>It doesn&#39;t matter what problem I&#39;m solving: I&#39;ll find a way to use node and redis to solve it!</p>&mdash; Hipster Hacker (@hipsterhacker) <a href="https://twitter.com/hipsterhacker/status/399271822379593729">November 9, 2013</a></blockquote>
<script async src="//platform.twitter.com/widgets.js" charset="utf-8"></script>
