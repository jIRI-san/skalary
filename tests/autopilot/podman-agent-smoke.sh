#!/usr/bin/env bash
# Run inside the built image with --network none. The CLI and plugin are real;
# a loopback model fixture checks the selected agent without GitHub credentials.
set -euo pipefail
tmp=$(mktemp -d)
trap 'if [[ -n ${server:-} ]]; then kill "$server" 2>/dev/null || true; fi; rm -f "$tmp"/{port,seen,reply}; rmdir "$tmp"' EXIT

python3 - "$tmp" <<'PY' &
import json
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

root = Path(sys.argv[1])

class Fixture(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        request = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        instructions = '\n'.join(str(m['content']) for m in request['messages']
                                 if m['role'] in ('system', 'developer'))
        if 'whole-container CI parent' not in instructions or 'App CI slice worker' not in instructions:
            self.send_error(400, 'Native autopilot instructions missing')
            return
        (root / 'seen').touch()
        self.send_response(200)
        self.send_header('Content-Type', 'text/event-stream')
        self.end_headers()
        for delta, reason in [({'role': 'assistant', 'content': 'PODMAN_AGENT_OK'}, None), ({}, 'stop')]:
            chunk = {'id': 'probe', 'object': 'chat.completion.chunk', 'created': 1,
                     'model': request['model'], 'choices': [{'index': 0, 'delta': delta, 'finish_reason': reason}]}
            self.wfile.write(f'data: {json.dumps(chunk)}\n\n'.encode())
        self.wfile.write(b'data: [DONE]\n\n')

server = HTTPServer(('127.0.0.1', 0), Fixture)
(root / 'port').write_text(str(server.server_port))
server.serve_forever()
PY
server=$!
for ((i=0; i<50; i++)); do [[ -s "$tmp/port" ]] && break; sleep .1; done
export COPILOT_PROVIDER_BASE_URL="http://127.0.0.1:$(cat "$tmp/port")/v1"
export COPILOT_PROVIDER_TYPE=openai COPILOT_PROVIDER_WIRE_API=completions
args=()
for plugin in $(jq -er '.Companions[]' /opt/skalary/native-source.json); do
    args+=(--plugin-dir "/opt/skalary/plugins/$plugin")
done
timeout 45s copilot "${args[@]}" --agent autopilot:autopilot --model gpt-4.1 --no-ask-user \
    -p 'Runtime probe only. Use no tools.' >"$tmp/reply"
test -f "$tmp/seen"
grep -F PODMAN_AGENT_OK "$tmp/reply"
