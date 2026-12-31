"""Exercise real web identity persistence and plain-text copy, without sending messages."""
import json, time
from pathlib import Path
from urllib.parse import urlparse, parse_qs
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
CAPTURES = ROOT / 'docs/captures'
CAPTURES.mkdir(parents=True, exist_ok=True)
BASE = 'http://localhost:8765/'

class GameBrowser:
    def __init__(self, context):
        self.page = context.new_page()
        self.page.add_init_script("if (window.speechSynthesis) { window.speechSynthesis.speak = () => {}; window.speechSynthesis.cancel = () => {}; }")
        self.cdp = context.new_cdp_session(self.page)
        self.errors = []
        self.page.on('pageerror', lambda error: self.errors.append(str(error)))
    def open(self, url):
        self.page.goto(url, wait_until='domcontentloaded')
        self.page.wait_for_function("!document.getElementById('startup') && !!document.querySelector('flt-view,flt-glass-pane')", timeout=25000)
        self.page.evaluate("""() => { function find(root) { const p=root.querySelector('flt-semantics-placeholder');
          if(p){p.click(); return true;} for(const el of root.querySelectorAll('*'))
          if(el.shadowRoot && find(el.shadowRoot)) return true; return false; } return find(document); }""")
        self.page.wait_for_timeout(400)
    def nodes(self):
        return [n for n in self.cdp.send('Accessibility.getFullAXTree')['nodes'] if not n.get('ignored')]
    def find(self, text, role=None):
        found = [n for n in self.nodes() if text in n.get('name', {}).get('value', '')
                 and (role is None or n.get('role', {}).get('value') == role)]
        return min(found, key=lambda n: len(n['name']['value'])) if found else None
    def wait(self, text, role=None):
        end=time.monotonic()+12
        while time.monotonic() < end:
            node=self.find(text, role)
            if node: return node
            self.page.wait_for_timeout(100)
        raise AssertionError('Missing '+text+'; visible names: '+str([n.get('name',{}).get('value') for n in self.nodes()]))
    def click_node(self, node):
        backend=node['backendDOMNodeId']
        self.cdp.send('DOM.scrollIntoViewIfNeeded', {'backendNodeId': backend})
        q=self.cdp.send('DOM.getBoxModel', {'backendNodeId': backend})['model']['content']
        x=sum(q[::2])/4; y=sum(q[1::2])/4
        self.cdp.send('Input.dispatchMouseEvent', {'type':'mousePressed','x':x,'y':y,'button':'left','clickCount':1})
        self.cdp.send('Input.dispatchMouseEvent', {'type':'mouseReleased','x':x,'y':y,'button':'left','clickCount':1})
        self.page.wait_for_timeout(350)
    def click(self, text): self.click_node(self.wait(text))
    def type_name(self, name):
        nodes=[n for n in self.nodes() if n.get('role',{}).get('value') == 'textbox']
        assert nodes, 'Name textbox missing'
        self.click_node(nodes[0])
        self.cdp.send('Input.insertText', {'text':name})
        self.page.wait_for_timeout(200)

def main():
    with sync_playwright() as p:
        browser=p.chromium.launch(channel='chrome', headless=True, args=['--mute-audio'])
        host_context=browser.new_context(viewport={'width':1280,'height':900}, permissions=['clipboard-read','clipboard-write'])
        host=GameBrowser(host_context)
        host.open(BASE)
        host.click('குடும்பத்துடன் / Online')
        host.click('Prepare family invitations')
        host.click('Add player')
        host.type_name('Grandpa')
        host.click('சேர் / Add')
        host.click('Copy link')
        personal=host.page.evaluate('navigator.clipboard.readText()')
        details=parse_qs(urlparse(urlparse(personal).fragment).query)
        assert details['name'] == ['Grandpa'] and details['player'][0].startswith('player_'), personal
        host.page.screenshot(path=str(CAPTURES / 'identity_host_invitations.png'))
        print('Host created and copied a plain personal URL:', json.dumps({'has_room':bool(details['room']), 'has_player_id':bool(details['player']), 'name':details['name'][0]}), flush=True)

        named_context=browser.new_context(viewport={'width':412,'height':915})
        guest=GameBrowser(named_context)
        guest.open(personal)
        guest.wait('வணக்கம், Grandpa!')
        assert not any(n.get('role',{}).get('value')=='textbox' for n in guest.nodes())
        guest.page.screenshot(path=str(CAPTURES / 'identity_named_invitation.png'))
        guest.open(BASE+'#/join?room=DAYRETURN&player=other_seat&name=DifferentName')
        guest.wait('வணக்கம், Grandpa!')
        print('Named invitation imported automatically; another invitation preserved the existing identity.', flush=True)
        guest.click('Game menu')
        guest.page.evaluate("window.location.hash = '/join?room=DAYWARM'")
        guest.wait('வணக்கம், Grandpa!')
        print('An invitation while the app was already open was handled.', flush=True)

        unnamed_context=browser.new_context(viewport={'width':412,'height':915})
        first=GameBrowser(unnamed_context)
        general=BASE+'#/join?room=DAYFIRST'
        first.open(general)
        first.wait('What is your name?')
        first.type_name('Grandma')
        first.click('தொடரலாம் / Continue')
        first.wait('வணக்கம், Grandma!')
        first.open(general)
        first.wait('வணக்கம், Grandma!')
        assert not any(n.get('role',{}).get('value')=='textbox' for n in first.nodes())
        first.page.screenshot(path=str(CAPTURES / 'identity_remembered_player.png'))
        print('General invitation asked for a name once; reload remembered it.', flush=True)
        errors=host.errors+guest.errors+first.errors
        print('Runtime errors:', json.dumps(errors), flush=True)
        assert not errors
        browser.close()


if __name__ == '__main__':
    main()
