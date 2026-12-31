"""Full local Chrome game via actual taps; accelerated animations for the long match.
Normal-time animation responsiveness is measured separately, not inferred from fast play.
Serve build/four_player_qa on 127.0.0.1:8766 before running.
"""
import argparse
import json
from pathlib import Path
from playwright.sync_api import sync_playwright
from browser_identity_check import GameBrowser

ROOT=Path(__file__).resolve().parents[1]
CAPTURES=ROOT/'docs/captures'
REPORT=ROOT/'docs/qa/four_player_browser.json'
BASE='http://127.0.0.1:8766/'

def snapshot(game):
    return game.page.evaluate('JSON.parse(window.gameQaSnapshot())')

def click_node(game,node):
    backend=node['backendDOMNodeId']
    game.cdp.send('DOM.scrollIntoViewIfNeeded',{'backendNodeId':backend})
    q=game.cdp.send('DOM.getBoxModel',{'backendNodeId':backend})['model']['content']
    x=sum(q[::2])/4; y=sum(q[1::2])/4
    for kind in ('mousePressed','mouseReleased'):
        game.cdp.send('Input.dispatchMouseEvent',{'type':kind,'x':x,'y':y,'button':'left','clickCount':1})

def tap(game,x,y):
    for kind in ('mousePressed','mouseReleased'):
        game.cdp.send('Input.dispatchMouseEvent',{'type':kind,'x':x,'y':y,'button':'left','clickCount':1})

def main():
    parser=argparse.ArgumentParser()
    modes=parser.add_mutually_exclusive_group()
    modes.add_argument('--only-full',action='store_true')
    modes.add_argument('--only-performance',action='store_true')
    args=parser.parse_args()
    result={'scope':'local four-player browser QA, no multiplayer', 'performance':[], 'full_game':{}}
    with sync_playwright() as p:
        browser=p.chromium.launch(channel='chrome',headless=True,args=['--mute-audio'])
        try:
            if not args.only_performance:
                context=browser.new_context(viewport={'width':1280,'height':915})
                game=GameBrowser(context)
                game.open(BASE+'?fast=1&scenario=hit')
                click_node(game,game.wait('6','button'))
                game.page.wait_for_timeout(60)
                click_node(game,game.wait('Player 2, காய் / piece 1. நகர்த்து / Move','button'))
                game.page.wait_for_timeout(500)
                fixed=snapshot(game)
                assert fixed['pieces'][1][0]=='outer:18' and fixed['pieces'][1][2]=='outer:0',fixed
                game.page.screenshot(path=str(CAPTURES/'four_player_junction_fixed.png'))
                result['junction_input']='Pointer click moved the intended coin from step 12 to 18; the gate coin remained at 0.'
                print('JUNCTION INPUT PASS',flush=True)
                context.close()
            for width in (() if args.only_full else (412,1280)):
                context=browser.new_context(viewport={'width':width,'height':915})
                game=GameBrowser(context)
                game.open(BASE)
                game.page.evaluate("""() => {
                  window.qaFrames=[]; window.qaLongTasks=[];
                  let last=null; function tick(t) { if(last!==null) qaFrames.push(t-last); last=t; requestAnimationFrame(tick); }
                  requestAnimationFrame(tick);
                  new PerformanceObserver(list=>qaLongTasks.push(...list.getEntries().map(e=>e.duration))).observe({type:'longtask',buffered:false});
                }""")
                # Normal-time cold first roll followed by automatic next-player transition.
                before=snapshot(game)
                click_node(game,game.wait('Roll sticks','button'))
                game.page.wait_for_timeout(1550)
                rolled=snapshot(game)
                assert rolled['bank']==[3] and not rolled['needsRoll'], rolled
                game.page.wait_for_timeout(1700)
                after=snapshot(game)
                assert after['player']==1 and after['rollEnabled'],after
                intervals=game.page.evaluate('qaFrames')
                intervals.sort()
                perf={'width':width,'frames':len(intervals),'median_frame_ms':intervals[len(intervals)//2],
                      'p95_frame_ms':intervals[int(len(intervals)*.95)],'max_frame_ms':max(intervals),
                      'frames_over_50ms':sum(t>50 for t in intervals),
                      'long_tasks_ms':game.page.evaluate('qaLongTasks'), 'runtime_errors':game.errors}
                assert not game.errors,game.errors
                perf['phase']='cold first roll'
                result['performance'].append(perf)
                game.page.evaluate('qaFrames.length=0; qaLongTasks.length=0')
                click_node(game,game.wait('Roll sticks','button'))
                game.page.wait_for_timeout(1550)
                warm=snapshot(game)
                assert warm['bank']==[4],warm
                game.page.wait_for_timeout(1700)
                intervals=sorted(game.page.evaluate('qaFrames'))
                warmed={'width':width,'phase':'warm second roll','frames':len(intervals),
                        'median_frame_ms':intervals[len(intervals)//2],
                        'p95_frame_ms':intervals[int(len(intervals)*.95)],'max_frame_ms':max(intervals),
                        'frames_over_50ms':sum(t>50 for t in intervals),
                        'long_tasks_ms':game.page.evaluate('qaLongTasks'),'runtime_errors':game.errors}
                result['performance'].append(warmed)
                print('WARM-TIME',json.dumps(warmed),flush=True)
                game.page.screenshot(path=str(CAPTURES/f'four_player_turn_{width}.png'))
                print('NORMAL-TIME',json.dumps(perf),flush=True)
                context.close()

            if args.only_performance:
                if REPORT.exists():
                    previous=json.loads(REPORT.read_text(encoding='utf-8'))
                    result['full_game']=previous.get('full_game',{})
                    if 'junction_input' in previous: result['junction_input']=previous['junction_input']
                REPORT.parent.mkdir(parents=True,exist_ok=True)
                REPORT.write_text(json.dumps(result,indent=2),encoding='utf-8')
                return
            context=browser.new_context(viewport={'width':1280,'height':915})
            game=GameBrowser(context)
            game.open(BASE+'?fast=1')
            actions=rolls=moves=passes=0
            turns=set()
            game.page.screenshot(path=str(CAPTURES/'four_player_start.png'))
            while actions<4000:
                state=snapshot(game)
                if state['over']: break
                actions+=1
                player=state['player'];turns.add(player)
                assert any(f'Player {player+1}' in text for text in state['banner']),state
                assert not all(value.startswith('finished:') for value in state['pieces'][player]),state
                if state['needsRoll']:
                    assert state['rollEnabled'],state
                    click_node(game,game.wait('Roll sticks','button'))
                    game.page.wait_for_timeout(160)
                    rolls+=1
                elif not state['candidate']:
                    game.page.wait_for_timeout(1700)
                    passes+=1
                else:
                    move=state['candidate']
                    node=next(n for n in game.nodes() if n.get('role',{}).get('value')=='button'
                              and n.get('name',{}).get('value')==str(move['roll']))
                    click_node(game,node)
                    game.page.wait_for_timeout(30)
                    selected=snapshot(game)
                    assert f"{player}-{move['piece']}" in selected['valid'], selected
                    # Re-read geometry after the roll-bank selection rebuild.
                    move=selected['candidate']
                    old_piece=selected['pieces'][player][move['piece']]
                    piece_name=f"Player {player+1}, காய் / piece {move['piece']+1}. நகர்த்து / Move"
                    click_node(game,game.wait(piece_name,'button'))
                    game.page.wait_for_timeout(210)
                    game.page.wait_for_timeout(100)
                    game.page.wait_for_timeout(30)
                    moved=snapshot(game)
                    for _ in range(40):
                        if moved['moving'] is None and moved['pieces'][player][move['piece']]!=old_piece:
                            break
                        game.page.wait_for_timeout(25)
                        moved=snapshot(game)
                    if moved['pieces'][player][move['piece']]==old_piece:
                        game.page.screenshot(path=str(CAPTURES/'four_player_failed_tap.png'))
                        (ROOT/'docs/qa/four_player_failed_tap.json').write_text(json.dumps({'before':selected,'after':moved},indent=2),encoding='utf-8')
                    assert moved['pieces'][player][move['piece']]!=old_piece,(move,moved)
                    assert moved['pieces'][player][move['piece']].endswith(':'+str(move['target'])),(move,moved)
                    moves+=1
                assert not game.errors,game.errors
                if actions%50==0:
                    print('FULL GAME',actions,'actions',rolls,'rolls',moves,'moves',flush=True)
                if actions==400:
                    game.page.screenshot(path=str(CAPTURES/'four_player_midgame.png'))
            final=snapshot(game)
            assert final['over'] and set(final['rankings'])=={0,1,2,3}, final
            assert turns=={0,1,2,3},turns
            game.page.wait_for_timeout(500)
            game.wait('Play Again','button')
            game.page.screenshot(path=str(CAPTURES/'four_player_result.png'))
            result['full_game']={'actions':actions,'rolls':rolls,'moves':moves,'automatic_passes':passes,
                'rankings':final['rankings'],'winner':final['winner'],'runtime_errors':game.errors,
                'timing':'Flutter animations at 20x speed via QA-only harness; real timers and user-control taps; not a performance measurement'}
            print('COMPLETE',json.dumps(result['full_game']),flush=True)
            REPORT.parent.mkdir(parents=True,exist_ok=True)
            REPORT.write_text(json.dumps(result,indent=2),encoding='utf-8')
        finally:
            browser.close()

if __name__=='__main__': main()
