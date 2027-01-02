"""A stand-in for Google Play: what play.py sends, and what it does when things go wrong."""
import base64, http.server, json, os, pathlib, re, subprocess, sys, tempfile, threading
ROOT = pathlib.Path(sys.argv[1]); d = pathlib.Path(tempfile.mkdtemp()); bad = 0
def check(ok, label):
    global bad; bad += not ok; print("ok  " if ok else "FAIL", label)
subprocess.run(["openssl","genpkey","-algorithm","RSA","-pkeyopt","rsa_keygen_bits:2048","-out",d/"k.pem"],check=True,capture_output=True)
subprocess.run(["openssl","pkey","-in",d/"k.pem","-pubout","-out",d/"p.pem"],check=True)
bundle = d/"a.aab"; bundle.write_bytes(os.urandom(70*1024*1024+123))
S = {}
class H(http.server.BaseHTTPRequestHandler):
    protocol_version="HTTP/1.1"
    def log_message(self,*a): pass
    def say(self,code,body=b"{}",**h):
        self.send_response(code); [self.send_header(k.replace("_","-"),v) for k,v in h.items()]
        self.send_header("Content-Length",str(len(body))); self.end_headers(); self.wfile.write(body)
    def go(self):
        body=self.rfile.read(int(self.headers.get("Content-Length") or 0)); p=self.path; S["calls"].append((self.command,p))
        if p=="/token":
            a=dict(x.split("=",1) for x in body.decode().split("&"))["assertion"]; h,c,s=a.split(".")
            un=lambda x: base64.urlsafe_b64decode(x+"="*(-len(x)%4))
            (d/"s").write_bytes(un(s)); (d/"t").write_bytes((h+"."+c).encode())
            S["signed"]=subprocess.run(["openssl","dgst","-sha256","-verify",d/"p.pem","-signature",d/"s",d/"t"],capture_output=True).returncode==0
            S["claim"]=json.loads(un(c)); return self.say(200,b'{"access_token":"PASS"}')
        if self.headers.get("Authorization")!="Bearer PASS" and "/session" not in p: return self.say(401,b'{"error":{"message":"no pass"}}')
        if p.endswith("/edits"): return self.say(200,b'{"id":"E1"}')
        if "/bundles?" in p: S["got"]=bytearray(); return self.say(200,b"",Location=f"http://127.0.0.1:{port}/session")
        if p=="/session":
            r=self.headers["Content-Range"]; m=re.match(r"bytes (\d+)-(\d+)/(\d+)",r)
            if m:
                S["n"]+=1
                if S["n"]==S.get("drop"): S["got"]+=body[:1024*1024]; return self.say(503,b"busy")
                assert int(m[1])==len(S["got"]),"a gap"; S["got"]+=body
            if len(S["got"])==int(r.rsplit("/",1)[1]): return self.say(200,b'{"versionCode":527000}')
            return self.say(308,b"",Range=f"bytes=0-{len(S['got'])-1}")
        if "/tracks/" in p:
            if S.get("refuse"): return self.say(400,b'{"error":{"message":"Only releases with status draft may be created on draft app."}}')
            S["track"]=(p,json.loads(body)); return self.say(200)
        if p.endswith(":commit"): S["commit"]=True; return self.say(200)
        self.say(404)
    do_POST=do_PUT=go
srv=http.server.ThreadingHTTPServer(("127.0.0.1",0),H); port=srv.server_port; threading.Thread(target=srv.serve_forever,daemon=True).start()
(d/"acc.json").write_text(json.dumps({"client_email":"x@y","token_uri":f"http://127.0.0.1:{port}/token","private_key":(d/"k.pem").read_text()}))
def run(**env):
    S.clear(); S.update(calls=[],n=0,**{k:env.pop(k) for k in list(env) if k in("drop","refuse")})
    return subprocess.run([sys.executable,"-I",ROOT/"tools/packaging/play.py","org.mmoconcept.kettlewick",bundle,d/"acc.json"],capture_output=True,text=True,env={"PATH":os.environ["PATH"],"PLAY_API":f"http://127.0.0.1:{port}",**env})
r=run(); check(r.returncode==0 and S["signed"],"it signs in with the account's key: "+(r.stdout+r.stderr).strip().replace("\n"," · "))
check(S["claim"]["scope"].endswith("/androidpublisher"),"and asks for nothing but publishing")
check(bytes(S["got"])==bundle.read_bytes() and S["n"]==3,"the whole bundle arrives, in three pieces")
check(S["track"][0].endswith("/edits/E1/tracks/internal") and S["track"][1]["releases"]==[{"versionCodes":["527000"],"status":"completed"}] and S.get("commit"),"into internal testing, and nowhere else")
r=run(drop=2); check(r.returncode==0 and bytes(S["got"])==bundle.read_bytes(),"a piece that breaks off is taken up where it stopped")
r=run(PLAY_STATUS="draft"); check(S["track"][1]["releases"][0]["status"]=="draft" and "Publish it" in r.stdout,"a draft waits for a person")
r=run(refuse=True); check(r.returncode!=0 and not S.get("commit") and "draft app" in r.stderr,"when Google says no, nothing is published: "+r.stderr.strip())
print(f"Play failures {bad}"); sys.exit(bad>0)
