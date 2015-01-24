
A script to test docker build

<pre>
which docker || exit 1

netstat -ntlp  2>/dev/null | grep -qv 8888 || exit 1

mkdir -p ~/dockernodetest 

cd ~/dockernodetest || exit 1

pwd

echo "
  var http = require('http');
  http.createServer(function (req, res) {
    res.writeHead(200, {'Content-Type': 'text/plain'});
    res.end('Hello, Dockerized Node World');
  }).listen(8888);
  console.info('test web app started');
" > index.js

echo "
  mkdir -p testapp
  cd testapp
  cp /tmp/index.js .
  nodejs index.js
" > start.sh

echo "
  FROM ubuntu:14.04
  RUN apt-get update
  RUN apt-get install -y nodejs npm
  RUN npm install http -g
  ADD start.sh /tmp/
  ADD index.js /tmp/
  RUN chmod +x /tmp/start.sh
  CMD /tmp/start.sh
" > Dockerfile

ls -l 

c0_build_nodetest() {
  docker build -t nodetest .
  docker ps -a
}

c0_run_detached_nodetest1() {
  docker run -d --name nodetest1 -p 8888:8888 nodetest 
  docker ps -a
  sleep 1
  if curl -s 'http://localhost:8888' 
  then
    echo
    echo "curl succeed! if on your locahost, try in your browser: http://localhost:8888"
  else 
    echo
    echo "curl failed!"
  fi
  echo "if you interrrupt this script, check: docker ps -a"
  echo "and if necessary, to cleanup: docker rm -f nodetest1"
}

c0_attach_nodetest1() {
  echo "attach - press ctrl-pq to detach"
  docker attach nodetest1
  echo 
  docker ps -a
}

c0_exec_nodetest1_bash() {
  echo "exec bash - press enter to see shell, ctrl-pq to detach, or type exit to stop the container"
  docker exec nodetest1 /bin/bash
  echo
  docker ps -a
}

c0_rm_nodetest1() {
  if docker ps | grep -q nodetest1
  then
    echo "removing container"
    docker rm -f nodetest1
  fi
}

c0_default() {
  c0_rm_nodetest 
  c0_build_nodetest 
  c0_run_detached_nodetest1
  #c0_attach_nodetest1
  #c0_exec_nodetest1_bash
  c0_rm_nodetest1
}

if [ $# -gt 0 ]
then
  command=$1
  shift
  c$#_$command $@
else
  c0_default
fi
</pre>

If you need a private repo to checkout, include the following in your `Dockerfile`, to add the private key to the container.

<pre>
  RUN mkdir /root/.ssh
  ADD id_rsa /root/.ssh/
</pre>

and the following in your `start.sh` script.

<pre>
  touch /root/.ssh/known_hosts
  chmod 700 /root/.ssh
  chmod 600 /root/.ssh/*
  ssh-keyscan github.com >> /root/.ssh/known_hosts
</pre>

Then you should be able to `git clone` your private repo.

The following method is in the "dangerzone" - it removes all containers from your host. This is only safe is the only container is your test one!

<pre>
c0_rm_all() {
  for name in `docker ps -a | grep -v ^CONTAINER | cut -f1 -d' '`
  do 
    docker rm -f $name
  done
}
</pre>

Good luck!
