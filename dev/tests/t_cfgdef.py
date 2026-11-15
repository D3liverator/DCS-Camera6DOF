import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.basename(os.path.dirname(os.path.abspath(__file__))) == 'configurador' else os.path.dirname(os.path.abspath(__file__))); from c6dpaths import *
import sys; sys.argv=['x']
exec(open('t_nodefaults.py').read().split("R=[]")[0])
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page()
    pg.goto(HTMLURL_EN)
    gen=pg.evaluate("()=>__c6.toLua(__c6.mergeConfig({}))")
    ld=pg.evaluate("(t)=>JSON.stringify(__c6.mergeConfig(__c6.parseLua(t)))", shipped)
    dj=pg.evaluate("()=>JSON.stringify(__c6.mergeConfig({}))")
    b.close()
a,e1,_=load(new,gen); b2,e2,_=load(new,shipped)
print('PASS' if a==b2 and not e1 else 'FAIL','configurador (por defecto) = Camera6DOF.lua del paquete', '' if a==b2 else (a,b2))
print('PASS' if ld==dj else 'FAIL','el configurador abre el Camera6DOF.lua del paquete sin cambios', '' if ld==dj else (ld,dj))
