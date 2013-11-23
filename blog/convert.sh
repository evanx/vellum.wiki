
cd
cd NetBeansProjects/git/vellum.wiki

name=ExplicitTrustManager

cat $name.md |
  sed 's/```shell/<pre>/' |
  sed 's/```java/<pre>/' |
  sed 's/```/<\/pre>/' |
  sed ':a;N;$!ba;s/<\/pre>\n*/<\/pre>/g' > blog/$name.html
