#!/usr/bin/env python3
"""A stand-in for Ollama, for checking the director's link without a model (step 56).

It answers the two calls the game makes (docs.ollama.com): GET /api/tags, and POST /api/chat with "stream": false
and a JSON schema in "format". It checks that each question is put the way Ollama wants it, keeps what it was sent
(--log), and answers by the name of the model asked for:

    stand-in:4b        the last of the paths offered (so it differs from the rules' first when there are two),
                       its words with markup and a line break in them, for the game to make plain
    stand-in:plain     the same, in plain words (for the screenshots)
    stand-in:slow      the same, three seconds late
    stand-in:wrong     a path that wasn't offered
    stand-in:garbled   not JSON at all
    anything else      404, as Ollama answers for a model it doesn't have

    python3 tools/ollama_stand_in.py --port 18434 --log /tmp/stand_in.jsonl

It is not a model and says nothing about how a real one behaves: the first real test is the owner's, with Ollama.
"""
import argparse, json, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MODELS = ['stand-in:4b', 'stand-in:plain', 'stand-in:slow', 'stand-in:wrong', 'stand-in:garbled']
ARGS = None


def problems(body):
    """What is wrong with a question, as Ollama's /api/chat wants it."""
    out = []
    if not isinstance(body.get('model'), str) or not body['model']:
        out.append('no model named')
    if body.get('stream') is not False:
        out.append('"stream" is not false')
    msgs = body.get('messages')
    if not isinstance(msgs, list) or [m.get('role') for m in msgs if isinstance(m, dict)] != ['system', 'user']:
        out.append('messages are not a system message and a user message')
    elif not all(isinstance(m.get('content'), str) and m['content'].strip() for m in msgs):
        out.append('a message has no content')
    fmt = body.get('format')
    enum = (((fmt or {}).get('properties') or {}).get('pick') or {}).get('enum') if isinstance(fmt, dict) else None
    if not isinstance(fmt, dict) or fmt.get('type') != 'object' or not isinstance(enum, list) or not enum:
        out.append('"format" is not a schema whose pick is one of a list')
    elif sorted(fmt.get('required') or []) != ['pick', 'why', 'words']:
        out.append('the schema does not require pick, why and words')
    return out


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def send(self, code, obj):
        data = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        try:
            self.wfile.write(data)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def do_GET(self):
        if self.path == '/api/tags':
            self.send(200, {'models': [{'name': m, 'model': m, 'size': 0} for m in MODELS]})
        else:
            self.send(404, {'error': 'not found'})

    def do_POST(self):
        raw = self.rfile.read(int(self.headers.get('Content-Length', 0) or 0))
        try:
            body = json.loads(raw)
        except ValueError:
            return self.send(400, {'error': 'invalid JSON'})
        if self.path != '/api/chat':
            return self.send(404, {'error': 'not found'})
        wrong = problems(body)
        if ARGS.log:
            with open(ARGS.log, 'a') as f:
                f.write(json.dumps({'problems': wrong, 'body': body}) + '\n')
        if wrong:
            return self.send(400, {'error': '; '.join(wrong)})
        model = body['model']
        if model not in MODELS:
            return self.send(404, {'error': f'model "{model}" not found, try pulling it first'})
        enum = body['format']['properties']['pick']['enum']
        if model == 'stand-in:slow':
            time.sleep(3)
        reply = {'pick': enum[-1], 'why': 'It is the last on the list, which is how a stand-in chooses.',
                 'words': 'Abel, a word [b]with[/b] you.\nThere is a matter that will not keep till spring.'}
        if model == 'stand-in:wrong':
            reply['pick'] = 'a_path_nobody_offered'
        if model == 'stand-in:plain':
            reply['words'] = 'A word with you, if you have a minute. There is a matter here that will not keep till spring.'
        content = 'I cannot say.' if model == 'stand-in:garbled' else json.dumps(reply)
        self.send(200, {'model': model, 'created_at': time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()),
                        'message': {'role': 'assistant', 'content': content}, 'done': True, 'done_reason': 'stop'})


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--port', type=int, default=18434)
    ap.add_argument('--log', default='')
    ARGS = ap.parse_args()
    ThreadingHTTPServer(('127.0.0.1', ARGS.port), Handler).serve_forever()
