import subprocess,time,re
def pid(): return subprocess.check_output(["pgrep","-x","WindowServer"]).split()[0].decode()
def cpu(p):
    t=subprocess.check_output(["ps","-o","cputime=","-p",p]).decode().strip();m,s=t.split(":");return int(m)*60+float(s)
def gpu():
    o=subprocess.run("ioreg -r -d 1 -c IOAccelerator -l | grep '\"PerformanceStatistics\" =' | grep -o '\"Device Utilization %\"=[0-9]*'",shell=True,capture_output=True,text=True).stdout
    m=re.search(r"=(\d+)",o);return int(m.group(1)) if m else 0
def ks(code,mods=""):
    m=f" using {{{mods}}}" if mods else ""
    subprocess.run(["osascript","-e",f'tell application "System Events" to key code {code}{m}'],capture_output=True)
def meas(nome,abrir,fechar,dur=1.3):
    p=pid();res=[]
    for _ in range(3):
        time.sleep(1.5);c0=cpu(p);t0=time.time();abrir();g=[]
        while time.time()-t0<dur: g.append(gpu());time.sleep(0.08)
        d=time.time()-t0;res.append(((cpu(p)-c0)/d*100,max(g)))
        fechar();time.sleep(1.2)
    print("%-28s WS CPU %s%%  GPU max %s%%"%(nome," / ".join("%.0f"%r[0] for r in res)," / ".join(str(r[1]) for r in res)))
meas("Mission Control (ctrl+up)",lambda:ks(126,"control down"),lambda:ks(53))
meas("Expose do app (ctrl+down)",lambda:ks(125,"control down"),lambda:ks(53))
meas("Spotlight (cmd+espaco)",lambda:ks(49,"command down"),lambda:ks(53))
meas("Mostrar mesa (F11)",lambda:ks(103),lambda:ks(103))
meas("Launchpad (F4)",lambda:ks(160),lambda:ks(53))
meas("Mesa seguinte (ctrl+seta)",lambda:ks(124,"control down"),lambda:ks(123,"control down"))
