from pathlib import Path
import tempfile, os, subprocess, threading, time, json, ssl, socket, base64, hashlib, sys, shutil
root=Path(tempfile.mkdtemp(prefix="interrupt-native-fixture-"))
home=root/"godot/app_userdata/Radical Origins"; home.mkdir(parents=True)
exe=Path(sys.argv[1]).resolve()
fixture=Path(sys.argv[2])
ledger=home/"radical_realm_127_0_0_1_24781.json"; shutil.copyfile(fixture,ledger)
before=ledger.read_bytes(); assert json.loads(before)["version"]==17
(home/"eldryth_host.server").write_text("127.0.0.1:24781\n")
(home/"eldryth_access.json").write_text(json.dumps([hashlib.sha256(hashlib.sha256(("Eldryth/1/"+("a" if i==1 else "b")*32).encode()).hexdigest().encode()).hexdigest() for i in [1,2]]))
(home/"eldryth.live").touch()
subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-keyout",str(home/"eldryth.key"),"-out",str(home/"eldryth.crt"),"-days","1","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
env={**os.environ,"HOME":str(root),"XDG_CONFIG_HOME":str(root),"XDG_CACHE_HOME":str(root),"XDG_DATA_HOME":str(root)}
log=root/"server.log"
with log.open("w") as f:
 p=subprocess.Popen(["godot","--headless","--main-pack",str(exe),"--script",str(Path("release3159/economy_server_fixture.gd").resolve()),"--","--eldryth-secure","--live-checkpoints"],env=env,stdout=f,stderr=subprocess.STDOUT)
 error=[]; acknowledged=[]; stop=threading.Event()
 def supervisor():
  try:
   while not stop.is_set() and p.poll() is None:
    req=home/"commit.pending"
    if not req.exists():time.sleep(.004);continue
    m=json.loads(req.read_text());seq=m["seq"]
    assert seq==len(acknowledged)+1
    if seq==1:assert m=={"seq":1,"file":"","size":0}
    else:
     assert m["file"].startswith("radical_realm_127_0_0_1_24781.json")
     assert (home/(m["file"]+".tmp")).stat().st_size==m["size"]
    req.unlink()
    (home/"commit.ack").write_text(str(seq));(home/"commit.ack").rename(home/"commit.done")
    acknowledged.append(seq)
  except Exception as e:error.append(repr(e))
 th=threading.Thread(target=supervisor,daemon=True);th.start()
 try:
  for i in range(300):
   if "Eldryth TLS ready" in log.read_text():break
   if p.poll() is not None:raise AssertionError(log.read_text())
   time.sleep(.05)
  else:raise AssertionError(log.read_text())
  assert acknowledged and acknowledged[0]==1
  ctx=ssl.create_default_context(cafile=str(home/"eldryth.crt"))
  with socket.create_connection(("127.0.0.1",24781),timeout=3) as raw:
   with ctx.wrap_socket(raw,server_hostname="localhost") as s:
    key=base64.b64encode(os.urandom(16)).decode()
    s.sendall(("GET / HTTP/1.1\r\nHost: localhost:24781\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Key: "+key+"\r\n\r\n").encode())
    response=s.recv(4096).decode(errors="replace")
    assert response.startswith("HTTP/1.1 101"),response
    expected=base64.b64encode(hashlib.sha1((key+"258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest()).decode()
    assert expected in response
  assert ledger.read_bytes()==before, "Synthetic ledger unexpectedly changed"
  if len(sys.argv)>3:
   pack=Path(sys.argv[3]).resolve()
   base=Path(sys.argv[4]).resolve()
   flow=Path(sys.argv[5]).resolve()
   probe=Path(sys.argv[6]).resolve()
   clients=[]
   for i in [1,2]:
    croot=Path(tempfile.mkdtemp(prefix="interrupt-client-"));chome=croot/"godot/app_userdata/Radical Origins";chome.mkdir(parents=True)
    shutil.copyfile(home/"eldryth.crt",chome/"eldryth_test_ca.crt")
    cenv={**env,"HOME":str(croot),"XDG_DATA_HOME":str(croot),"XDG_CONFIG_HOME":str(croot),"XDG_CACHE_HOME":str(croot)}
    clog=Path.cwd()/f"release3159/client-{i}.log"
    stream=clog.open("w")
    client=subprocess.Popen(["godot","--headless","--main-pack",str(pack),"--script",str(probe),"--","--isolated-local-qa",str(i),str(base),str(flow)],env=cenv,stdout=stream,stderr=subprocess.STDOUT)
    clients.append((client,stream,clog))
   deadline=time.monotonic()+80
   codes=[]
   for client,stream,clog in clients:
    try:codes.append(client.wait(timeout=max(1,deadline-time.monotonic())))
    except subprocess.TimeoutExpired:client.kill();codes.append(client.wait())
    stream.close();print(clog.read_text()[-1500:])
   assert codes==[0,0],codes
   after=json.loads(ledger.read_bytes())
   assert after["version"]==17
   by_name={p["name"]:p for p in after["profiles"].values()}
   assert by_name["Interrupt QA 1"]["supplies"]==[6,3,1],by_name
   assert by_name["Interrupt QA 2"]["supplies"]==[0,0,2],by_name
   assert by_name["Interrupt QA 1"]["advancement"][0]==30
   print("PASS: two real isolated clients, secure existing hero login, batch crafting and two-consent trade.")

  assert not error,error
  print("PASS: exact reconstructed 3159 Linux pack opened existing v17 fixture, completed supervised checkpoint and verified local TLS WebSocket upgrade; initial ledger unchanged before authenticated clients.")
 finally:
  stop.set();p.terminate()
  try:p.wait(timeout=4)
  except subprocess.TimeoutExpired:p.kill();p.wait()
  print("Isolated native log:",log)
  print(log.read_text()[-1000:])
