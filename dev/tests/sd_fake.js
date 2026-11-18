// Stream Deck de mentira para t_streamdeck.py: un servidor WebSocket en 127.0.0.1 (con la biblioteca ws del propio plugin).
// Escribe en la salida una linea JSON por suceso ({listen}, {open}, {rx}, {close}) y manda al plugin cada linea JSON que le llega
// por la entrada. Uso: node sd_fake.js <carpeta del plugin>
'use strict';
const path = require('path');
const { WebSocketServer } = require(path.join(process.argv[2], 'bin', 'node_modules', 'ws'));
const wss = new WebSocketServer({ host: '127.0.0.1', port: 0 });
let client = null;
function out(o) { process.stdout.write(JSON.stringify(o) + '\n'); }
wss.on('listening', function () { out({ listen: wss.address().port }); });
wss.on('connection', function (c) {
    client = c; out({ open: 1 });
    c.on('message', function (d) { let m; try { m = JSON.parse(d.toString()); } catch (e) { m = { bad: d.toString() }; } out({ rx: m }); });
    c.on('close', function () { out({ close: 1 }); });
});
let buf = '';
process.stdin.on('data', function (d) {
    buf += d.toString();
    let i;
    while ((i = buf.indexOf('\n')) >= 0) {
        const line = buf.substring(0, i).trim(); buf = buf.substring(i + 1);
        if (line === 'quit') { if (client) client.close(); wss.close(); setTimeout(function () { process.exit(0); }, 200); return; }
        if (line !== '' && client) client.send(line);
    }
});
