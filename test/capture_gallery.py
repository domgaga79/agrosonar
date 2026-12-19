"""Real Flutter web build using an intercepted synthetic API; no external API calls."""
import base64
import os
from pathlib import Path
from urllib.parse import urlsplit
from playwright.sync_api import sync_playwright, TimeoutError as PlaywrightTimeout

assert os.getenv("GITHUB_ACTIONS") == "true"
base="http://127.0.0.1:8932"
out=Path("gallery-output")
out.mkdir(exist_ok=True)
offers=[
    dict(id="demo-banana",produto="[DEMO] Banana",organizacao="Cooperativa demonstrativa",municipio="Bom Jesus da Lapa/BA",quantidade=250,unidade="kg",precoCentavos=267,permiteRetirada=True,permiteEntrega=True),
    dict(id="demo-manga",produto="[DEMO] Manga",organizacao="Fazenda fictícia",municipio="Serra do Ramalho/BA",quantidade=180,unidade="kg",precoCentavos=420,permiteRetirada=True,permiteEntrega=True),
    dict(id="demo-mandioca",produto="[DEMO] Mandioca",organizacao="Produtor fictício",municipio="Bom Jesus da Lapa/BA",quantidade=120,unidade="kg",precoCentavos=320,permiteRetirada=True,permiteEntrega=True),
]
with sync_playwright() as p:
    browser=p.chromium.launch(args=["--enable-unsafe-swiftshader"])
    ctx=browser.new_context(viewport={"width": 1280,"height": 1000}, locale="pt-BR", service_workers="block",
                            geolocation={"latitude":-13.25,"longitude":-43.42}, permissions=["geolocation"])
    ctx.add_init_script("localStorage.setItem('flutter.agrosonar.access_token', JSON.stringify('sessao-ficticia-ci'));")
    unexpected=[]
    def route(r):
        u=urlsplit(r.request.url)
        if u.hostname == "127.0.0.1":
            r.continue_()
        elif u.hostname == "api.example.invalid":
            headers={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization,content-type","Access-Control-Allow-Methods":"GET,POST,OPTIONS"}
            if r.request.method == "OPTIONS":
                r.fulfill(status=204,headers=headers); return
            if r.request.method != "GET":
                unexpected.append(r.request.method+" "+u.path); r.fulfill(status=403,headers=headers); return
            data={
              "/api/v1/auth/me":{"nome":"Comprador demonstração","email":"comprador@example.test"},
              "/api/v1/organizacoes":[],
              "/api/v1/ofertas":offers,
              "/api/v1/pedidos":[{"id":"pedido-demo","produto":"Banana","organizacao":"Cooperativa demonstrativa","comprador":"Comprador demonstração","quantidade":8,"unidade":"kg","modalidade":"entrega","municipio":"Bom Jesus da Lapa/BA","mercadoriaCentavos":2136,"freteCentavos":800,"totalCentavos":2936,"aceito":False}],
            }.get(u.path)
            if u.path.endswith("/cotacao"):
                data={"disponivel":True,"mercadoriaCentavos":2136,"freteCentavos":800,"totalCentavos":2936}
            if data is None:
                unexpected.append(u.path); r.fulfill(status=404,headers=headers); return
            r.fulfill(json=data,headers=headers)
        elif (u.hostname == "fonts.gstatic.com" and u.path.startswith("/s/") and r.request.method == "GET"):
            # Flutter CanvasKit fetches default Roboto/fallback font assets from this CDN.
            # Allow only public font files; the synthetic API remains isolated.
            print("FONT_ASSET", u.hostname + u.path, flush=True)
            r.continue_()
        else:
            print("BLOCKED_RESOURCE", u.hostname, u.path, flush=True)
            r.abort()
    ctx.route("**/*", route)
    page=ctx.new_page()
    page.goto(base, wait_until="load")
    # Flutter exposes semantics only after activation.
    page.locator("flt-semantics-placeholder").wait_for(state="attached",timeout=60000)
    # The accessibility placeholder is intentionally outside the viewport on Flutter Web.
    page.locator("flt-semantics-placeholder").dispatch_event("click")
    def wait(label):
        loc=page.get_by_text(label,exact=False).or_(page.get_by_label(label,exact=False)).first
        loc.wait_for(timeout=30000)
        return loc
    def click(label):
        loc=page.get_by_role("button",name=label,exact=True)
        if loc.count()==0:
            loc=page.get_by_role("radio",name=label,exact=True).or_(page.get_by_role("checkbox",name=label,exact=True)).or_(page.get_by_role("tab",name=label,exact=True))
        if loc.count()==0:
            loc=page.get_by_text(label,exact=True).first
            action=loc.locator("xpath=ancestor-or-self::flt-semantics[@flt-tappable][1]")
            if action.count(): loc=action
        loc.first.wait_for(state="attached",timeout=20000)
        # Activate the Flutter semantics node directly: overlapping canvas semantics
        # layers can intercept physical pointer hit-testing in headless Chromium.
        print("SEMANTIC_ACTION", label, loc.first.evaluate("(e) => e.outerHTML.slice(0,300)"), flush=True)
        loc.first.dispatch_event("click", {"detail": 0, "bubbles": True}, timeout=20000)
        page.wait_for_timeout(700)
    def shot(name):
        page.wait_for_timeout(600)
        page.screenshot(path=str(out/(name+".jpg")),type="jpeg",quality=78,animations="disabled")
    wait("Encontre ofertas perto de você")
    click("Usar minha localização")
    wait("ofertas em até")
    shot("sonar")
    click("Lista")
    try:
        page.get_by_role("button",name="Ver oferta",exact=True).first.wait_for(state="attached",timeout=8000)
    except PlaywrightTimeout:
        # A physical click is a fallback for segmented controls without a semantic action.
        page.get_by_text("Lista",exact=True).first.click(force=True,timeout=10000)
        page.get_by_role("button",name="Ver oferta",exact=True).first.wait_for(state="attached",timeout=20000)
    wait("Banana")
    shot("ofertas")
    click("Ver oferta")
    wait("Detalhes da oferta")
    shot("detalhe")
    click("Cotar entrega ou retirada")
    wait("Cotação")
    shot("cotacao")
    assert not unexpected, unexpected
    browser.close()
# Temporary transport of screenshots captured only with fake data.
for file in sorted(out.glob("*.jpg")):
    b=base64.b64encode(file.read_bytes()).decode()
    for i in range(0,len(b),3000):
        print(f"SCREENSHOT {file.name} {i//3000}: {b[i:i+3000]}")
    print(f"SCREENSHOT_END {file.name} {len(b)}")
