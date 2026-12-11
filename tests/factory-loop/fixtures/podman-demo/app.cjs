const http = require('node:http');
const scenario = require('./scenario.json');

http.createServer((request, response) => {
  if (request.method !== 'POST' || request.url !== '/jobs') {
    response.writeHead(404).end();
    return;
  }
  let body = '';
  request.on('data', chunk => { body += chunk; });
  request.on('end', () => {
    const job = JSON.parse(body);
    const result = scenario.name === 'wrong-result' ? 41 : job.left + job.right;
    response.setHeader('content-type', 'application/json');
    response.end(JSON.stringify({ id: job.id, status: 'completed', result }));
  });
}).listen(8080, '127.0.0.1');

if (scenario.name !== 'missing-coverage') {
  console.log('PULSE');
  setInterval(() => console.log('PULSE'), 500);
}
