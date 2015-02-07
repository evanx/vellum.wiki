
<h2>Bash script to keep an encrypted text file of passwords</h2>

<img align="right" style="margin-left: 4px" src="http://jroller.com/evanx/resource/gnome-keys-250.png" width="175" />

On a secret cloud server, with ssh key access only, I like to keep a encrypted text file with passwords that I can never remember e.g. because I seldom use some of them, and/or have too many of them. 

The following bash script prompts for a password for encryption using openssl, decrypts the file, lets me vi the plain text contents, and then encrypts it again.

```shell
#!/bin/bash

if ! echo $BASH | grep -q '/bin/bash' 
then
  exit 1
fi

set -u 

cd

dir=.secret
enc=info.enc
txt=info.txt

if [ ! -d $dir ]
then
  echo "Creating $dir in $HOME"
  mkdir $dir
fi

cd $dir || exit

c0rm() {
  if [ -f $txt ]
  then
    echo "Removing $txt"
    rm -f $txt
  fi
  ls -l 
  cat $enc
}

trap c0rm EXIT

c0passwd() {
  echo -n "Password: "
  read -s passwd
  echo
}

c0enc() {
  openssl enc -aes-256-cbc -a -salt -in $txt -out $enc -k "$passwd"
}

c0dec() {
  openssl enc -d -aes-256-cbc -a -in $enc -out $txt -k "$passwd"
}

c0cat() {
  c0dec
  cat $txt
}

c0vi() {
  if [ -f $enc ] 
  then
    c0dec || exit
  fi
  vi $txt
  c0enc
}

c0passwd

if [ $# -gt 0 ]
then
  command=$1
  shift
  c$#$command $@
else
  c0vi
fi
```

Note the `EXIT` signal trap to ensure that we remove the temporary plain text copy.

The script must be run with `bash` rather than `sh` for the `read -s` to work.

```shell
$ bash cryptox.sh
Password: 
Removing info.txt
total 4
-rw-r--r-- 1 root root 45 Feb  7 13:02 info.enc
U2FsdGVkX1+f85jAdlprDPcYpMVTKThgw/yKdawuX+s=
```

We use AES symmetric encryption courtesy of openssl, and also elect for the file to Base64 encoded via the `-a` option.

```shell
  openssl enc -aes-256-cbc -a -salt -in $txt -out $enc -k "$passwd"
```

The next exercise is to rewrite this in Node.js, whose crypto uses openssl under the hood, to edit encrypted text stored in Redis ;)

<iframe src="evanx.github.io/embed-tweet-hipster-node-redis.html"></iframe>
<blockquote class="twitter-tweet" lang="en"><p>It doesn&#39;t matter what problem I&#39;m solving: I&#39;ll find a way to use node and redis to solve it!</p>&mdash; Hipster Hacker (@hipsterhacker) <a href="https://twitter.com/hipsterhacker/status/399271822379593729">November 9, 2013</a></blockquote>
<script async src="//platform.twitter.com/widgets.js" charset="utf-8"></script>