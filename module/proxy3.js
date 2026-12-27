// Proxy SSH WebSocket - usage : node proxy3.js -dport 109 -mport 700
const net = require('net');

function arg(name, def) {
  const i = process.argv.indexOf(name);
  return i > -1 ? process.argv[i + 1] : def;
}
const dhost = arg('-dhost', '127.0.0.1');
const dport = Number(arg('-dport', 109));
const mport = Number(arg('-mport', 700));
const RESPONSE = 'HTTP/1.1 101 Websocat Started\r\nContent-Length: 1048576000000\r\n\r\n';

const server = net.createServer((client) => {
  const target = net.connect(dport, dhost);
  const close = () => { client.destroy(); target.destroy(); };
  for (const s of [client, target]) {
    s.setKeepAlive(true, 60000);           // détecte les clients disparus
    s.setTimeout(60 * 60 * 1000, close);   // ferme après 1 h sans trafic
    s.on('error', close);
    s.on('close', close);                  // ferme toujours les deux côtés
  }
  client.write(RESPONSE);
  client.pipe(target);                     // pipe() limite l'usage mémoire
  target.pipe(client);
});

server.on('error', (e) => { console.error(e.message); process.exit(1); });
server.listen(mport, () => console.log(`Port ${mport} -> ${dhost}:${dport}`));
