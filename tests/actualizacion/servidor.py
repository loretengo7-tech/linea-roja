"""Imita lo que el juego usa de la API de GitHub: exige la clave, redirige los archivos a otra direccion y ahi rechaza la clave.
python3 -I servidor.py puerto carpeta      (carpeta/corte: si existe, corta la descarga de los .pck una vez pasado ese byte)"""
import http.server, json, os, re, sys
PORT, D = int(sys.argv[1]), sys.argv[2]; TOK = 'Bearer github_pat_prueba_1234567890'


class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def out(self, code, body=b'', h={}):
        self.send_response(code); [self.send_header(k, v) for k, v in h.items()]; self.send_header('Content-Length', str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_GET(self):
        au = self.headers.get('Authorization', ''); base = 'http://127.0.0.1:%d' % PORT; files = sorted(os.listdir(D + '/release'))
        if self.path.startswith('/repos/'):
            if au != TOK and (au or not os.path.exists(D + '/publico')): return self.out(401 if au else 404, b'{}')      # como GitHub: a quien no tiene clave le dice que no existe
            if self.path.endswith('/releases/latest'): return self.out(200, json.dumps({'assets': [{'name': f, 'url': '%s/repos/a/%d' % (base, i)} for i, f in enumerate(files)]}).encode())
            m = re.search(r'/repos/a/(\d+)$', self.path)
            return self.out(302, b'', {'Location': '%s/bytes/%s?firma=x' % (base, files[int(m[1])])}) if m and self.headers.get('Accept') == 'application/octet-stream' else self.out(404)
        m = re.match(r'/bytes/([\w.-]+)\?firma=x$', self.path)
        if not m: return self.out(404)
        if au: open(D + '/clave_filtrada', 'w').write(self.path); return self.out(400)
        b = open(D + '/release/' + m[1], 'rb').read(); r = re.match(r'bytes=(\d+)-(\d+)$', self.headers.get('Range', ''))
        if not r: return self.out(200, b)
        a, z = int(r[1]), int(r[2]); c = D + '/corte'
        if m[1].endswith('.pck') and os.path.exists(c) and z > int(open(c).read()): return self.out(503)
        self.out(206, b[a:z + 1], {'Content-Range': 'bytes %d-%d/%d' % (a, z, len(b))})


http.server.ThreadingHTTPServer(('127.0.0.1', PORT), H).serve_forever()
