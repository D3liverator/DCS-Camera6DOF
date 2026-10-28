import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
from playwright.sync_api import sync_playwright
import sys
base=TESTS
for f,lab in ((HTML,'Puente'),):
    with sync_playwright() as p:
        b=p.chromium.launch(); pg=b.new_page(); errs=[]
        pg.on('pageerror',lambda e:errs.append(str(e))); pg.goto('file://'+f)
        lua0=pg.evaluate("()=>__c6.toLua(__c6.state)")
        ok1="bridge = 'auto'" in lua0
        pg.evaluate("()=>{__c6.state.bridge='file'}")
        lua1=pg.evaluate("()=>__c6.toLua(__c6.state)")
        back=pg.evaluate("(t)=>__c6.mergeConfig(__c6.parseLua(t)).bridge",lua1)
        bad=pg.evaluate("()=>__c6.mergeConfig({bridge:'x'}).bridge")
        has=pg.evaluate("()=>document.body.innerText.toLowerCase().includes('hook')")
        pg.evaluate("()=>{__c6.state.udp_port=47700; __c6.state.bridge='udp'}")
        l2=pg.evaluate("()=>__c6.toLua(__c6.state)"); st=pg.evaluate("(t)=>{const c=__c6.mergeConfig(__c6.parseLua(t)); return [c.bridge,c.udp_port]}",l2)
        clamp=pg.evaluate("()=>[__c6.mergeConfig({udp_port:80}).udp_port,__c6.mergeConfig({udp_port:'x'}).udp_port,__c6.mergeConfig({udp_port:99999}).udp_port,__c6.mergeConfig({bridge:'udp'}).bridge]")
        print(f.split('/')[-1],ok1,"bridge = 'file'" in lua1,back,bad,"udp_port = 47700" in l2,st,clamp,errs)
