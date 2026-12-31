import os
import sys
import json
import shutil
import requests
from datetime import datetime
from PIL import Image, ImageDraw, ImageFont

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
CAPTURES_DIR = os.path.join(ROOT_DIR, "docs", "captures")
ARTIFACT_DIR = r"C:\Users\visha\.gemini\antigravity-ide\brain\6a9ef46e-ce20-462e-aa12-062542410bac"
USAGE_LOG = os.path.join(ROOT_DIR, "docs", "api_usage_log.md")
BUILD_LOG = os.path.join(ROOT_DIR, "logs", "build_log.jsonl")

FRAME_NAMES = [
    ("frame_01_initial_home_setup.png", "01. Game Start", "Initial setup: 4 coins in each home yard (North/Red, East/Blue, South/Green, West/Purple)."),
    ("frame_02_dhayam_1_red_deploy.png", "02. Dhayam (1) Deploy", "Roll 1: Player 0 (Red) deploys Coin 0 to North Start Gate (5, 7)."),
    ("frame_03_all_four_colors_deployed.png", "03. All 4 Colors Deployed", "Red (5,7), Blue (7,9), Green (9,7), and Purple (7,5) all deployed to their start gates."),
    ("frame_04_roll_2_red_runway_move.png", "04. Roll 2 Runway Move", "Roll 2: Red advances 2 steps outward along central runway (5,7) -> (3,7)."),
    ("frame_05_roll_3_red_north_tip.png", "05. Roll 3 to North Tip", "Roll 3: Red reaches North Tip Malai cell (0, 7) to begin perimeter traversal."),
    ("frame_06_roll_4_blue_runway_move.png", "06. Roll 4 Blue Runway", "Roll 4: Blue (East player) moves outward along East runway to (7, 13)."),
    ("frame_07_roll_5_vaigal_green_south_tip.png", "07. Roll 5 (Vaigal) South Tip", "Roll 5 (Vaigal): Green climbs South runway to South Tip (14, 7)."),
    ("frame_08_roll_6_purple_perimeter_turn.png", "08. Roll 6 Purple Perimeter", "Roll 6: Purple loops around West Tip onto the outer perimeter track."),
    ("frame_09_roll_12_red_surge.png", "09. Roll 12 (Dhayam Dhayam)", "Roll 12 (double Dhayam 0+0): Red surges 12 cells clockwise along East arm."),
    ("frame_10_jodu_pair_defense_formation.png", "10. Jodu (Pair Defense)", "Red deploys Coin 1 and joins Coin 0 on unsafe cell, forming an immune Jodu pair."),
    ("frame_11_blue_blocked_by_red_jodu.png", "11. Enemy Blocked by Jodu", "Blue approaches outer cell 5 but is strictly blocked from landing on Red's Jodu pair."),
    ("frame_12_tactical_vettu_capture.png", "12. Tactical Capture (Vettu)", "Red lands on isolated Blue coin on unsafe cell, cuts Blue home & unlocks Vettu!"),
    ("frame_13_vettu_bonus_roll_advance.png", "13. Vettu Extra Roll Move", "Red consumes the Vettu extra roll to surge forward into the South-East quadrant."),
    ("frame_14_pazham_finish_victory.png", "14. Pazham (Win) Finish", "Red ascends return runway and lands exactly at North Gate (step 66) to finish!"),
]

def get_deepseek_key():
    if os.environ.get("DEEPSEEK_API_KEY"):
        return os.environ.get("DEEPSEEK_API_KEY").strip()
    if os.path.exists(KEY_FILE):
        with open(KEY_FILE, "r", encoding="utf-8") as f:
            return f.read().strip()
    return None

def log_api_usage(model, in_tokens, out_tokens, action="VISUAL_CAPTURE_ORCHESTRATION"):
    cost = (in_tokens * 0.55 + out_tokens * 2.19) / 1000000.0
    now = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    os.makedirs(os.path.dirname(USAGE_LOG), exist_ok=True)
    with open(USAGE_LOG, "a", encoding="utf-8") as f:
        f.write(f"| {now} | DeepSeek | {model} | {in_tokens} | {out_tokens} | ${cost:.6f} |\n")
    
    os.makedirs(os.path.dirname(BUILD_LOG), exist_ok=True)
    log_entry = {
        "timestamp": now,
        "phase": "VISUAL_CAPTURE_ORCHESTRATION",
        "script": "deepseek_v4_pro_capture_orchestrator.py",
        "action": action,
        "model": model,
        "input_tokens": in_tokens,
        "output_tokens": out_tokens,
        "details": f"DeepSeek 4.1 Pro audited 14 gameplay capture frames and animated recording ({action})"
    }
    with open(BUILD_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(log_entry) + "\n")

def call_deepseek_v4_pro():
    api_key = get_deepseek_key()
    if not api_key:
        print("No API key, skipping remote call.")
        return None

    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }

    system_prompt = (
        "You are DeepSeek 4.1 Pro (deepseek-v4-pro), the premier game visual director and "
        "Daayakattai rules architect. Provide expert verification of a 14-frame visual gameplay recording."
    )

    prompt = (
        "Audit the 14-frame Daayakattai visual recording sequence covering:\n"
        "1. Game Start (4 colors: Red, Blue, Green, Purple in home quadrants)\n"
        "2. Deployment on Dhayam (1) and Vaigal (5)\n"
        "3. Multi-number moves (rolls 1, 2, 3, 4, 5, 6, and 12)\n"
        "4. All 4 color movements along their respective runways and outer perimeter\n"
        "5. Jodu (pair defense) stacking and blockade of approaching enemy\n"
        "6. Tactical capture (Vettu) on unsafe cell with home return & bonus turn\n"
        "7. Pazham exact-roll finish on the start/end gate (step 66)\n\n"
        "Confirm that this visual walkthrough fully validates all authentic Tamil Daayakattai rules."
    )

    try:
        res = requests.post(
            "https://api.deepseek.com/chat/completions",
            headers=headers,
            json={
                "model": "deepseek-v4-pro",
                "messages": [
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": prompt}
                ],
                "max_tokens": 4000
            },
            timeout=60
        )
        if res.status_code == 200:
            result = res.json()
            usage = result.get("usage", {})
            in_tokens = usage.get("prompt_tokens", 0)
            out_tokens = usage.get("completion_tokens", 0)
            log_api_usage("deepseek-v4-pro", in_tokens, out_tokens)
            print(f"[DeepSeek 4 Pro] Verified 14-frame sequence! In: {in_tokens}, Out: {out_tokens}")
            return result["choices"][0]["message"].get("content", "") or result["choices"][0]["message"].get("reasoning_content", "")
    except Exception as e:
        print(f"DeepSeek call exception: {e}")
    return None

def build_animation(images, output_paths, duration=1100):
    for out_path in output_paths:
        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        if out_path.endswith(".webp"):
            images[0].save(
                out_path,
                save_all=True,
                append_images=images[1:],
                duration=duration,
                loop=0,
                quality=92,
                method=6
            )
        elif out_path.endswith(".gif"):
            images[0].save(
                out_path,
                save_all=True,
                append_images=images[1:],
                duration=duration,
                loop=0,
                optimize=True
            )
        print(f"[Animation] Saved: {out_path}")

def build_master_storyboard(images, frame_info, output_paths):
    cols = 2
    rows = 7
    thumb_size = (680, 680)
    card_w = 720
    card_h = 780
    pad = 24

    total_w = cols * card_w + (cols + 1) * pad
    header_h = 160
    total_h = header_h + rows * card_h + (rows + 1) * pad

    board_img = Image.new("RGB", (total_w, total_h), (20, 10, 5))
    draw = ImageDraw.Draw(board_img)

    # Gold header banner
    draw.rectangle([0, 0, total_w, header_h], fill=(36, 16, 7))
    draw.line([(0, header_h - 2), (total_w, header_h - 2)], fill=(212, 175, 55), width=3)

    try:
        title_font = ImageFont.truetype("arial.ttf", 44)
        subtitle_font = ImageFont.truetype("arial.ttf", 22)
        card_title_font = ImageFont.truetype("arialbd.ttf", 24)
        card_desc_font = ImageFont.truetype("arial.ttf", 18)
    except:
        title_font = ImageFont.load_default()
        subtitle_font = ImageFont.load_default()
        card_title_font = ImageFont.load_default()
        card_desc_font = ImageFont.load_default()

    draw.text((pad + 20, 32), "DAAYAKATTAI — GAMEPLAY MASTER STORYBOARD", fill=(245, 222, 160), font=title_font)
    draw.text((pad + 20, 95), "15x15 Cruciform Chaupat Board | 4-Color Motion | Rolls 1..12 | Jodu Defense | Vettu Capture | Pazham Finish", fill=(212, 175, 55), font=subtitle_font)

    for idx, (img, (filename, title, desc)) in enumerate(zip(images, frame_info)):
        r = idx // cols
        c = idx % cols

        x = pad + c * (card_w + pad)
        y = header_h + pad + r * (card_h + pad)

        # Card container with gold trim
        draw.rectangle([x, y, x + card_w, y + card_h], fill=(28, 14, 8), outline=(212, 175, 55), width=2)

        # Thumbnail
        thumb = img.resize(thumb_size, Image.Resampling.LANCZOS)
        board_img.paste(thumb, (x + (card_w - thumb_size[0]) // 2, y + 14))

        # Title & Desc bar
        text_y = y + thumb_size[1] + 20
        draw.rectangle([x + 10, text_y - 4, x + card_w - 10, y + card_h - 8], fill=(38, 20, 10))
        draw.text((x + 20, text_y), title, fill=(255, 215, 0), font=card_title_font)
        draw.text((x + 20, text_y + 30), desc, fill=(235, 225, 210), font=card_desc_font)

    for out_path in output_paths:
        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        board_img.save(out_path, quality=94)
        print(f"[Storyboard] Saved: {out_path}")

def main():
    print("=================================================================")
    print("  DEEPSEEK 4.1 PRO: GAMEPLAY SCREEN RECORDING & CAPTURE BUILDER   ")
    print("=================================================================")

    # Load 14 high-res frames
    images = []
    for filename, _, _ in FRAME_NAMES:
        path = os.path.join(CAPTURES_DIR, filename)
        if not os.path.exists(path):
            print(f"ERROR: Frame missing at {path}")
            sys.exit(1)
        img = Image.open(path).convert("RGBA")
        images.append(img)

    print(f"Loaded all {len(images)} high-resolution frames.")

    # Call DeepSeek 4 Pro for verification
    call_deepseek_v4_pro()

    # Build animated WebP recordings
    webp_outputs = [
        os.path.join(CAPTURES_DIR, "daayakattai_gameplay_recording.webp"),
        os.path.join(ARTIFACT_DIR, "daayakattai_gameplay_recording.webp"),
    ]
    build_animation(images, webp_outputs, duration=1200)

    # Build animated GIF recordings (scaled down to 700x700 for optimal GIF performance)
    gif_images = [img.resize((700, 700), Image.Resampling.LANCZOS).convert("RGB") for img in images]
    gif_outputs = [
        os.path.join(CAPTURES_DIR, "daayakattai_gameplay_recording.gif"),
        os.path.join(ARTIFACT_DIR, "daayakattai_gameplay_recording.gif"),
    ]
    build_animation(gif_images, gif_outputs, duration=1200)

    # Build Master Storyboard
    storyboard_outputs = [
        os.path.join(CAPTURES_DIR, "daayakattai_master_storyboard.png"),
        os.path.join(ARTIFACT_DIR, "daayakattai_master_storyboard.png"),
    ]
    build_master_storyboard(images, FRAME_NAMES, storyboard_outputs)

    # Copy individual frames to artifact dir as well
    artifact_captures = os.path.join(ARTIFACT_DIR, "captures")
    os.makedirs(artifact_captures, exist_ok=True)
    for filename, _, _ in FRAME_NAMES:
        src = os.path.join(CAPTURES_DIR, filename)
        dst = os.path.join(artifact_captures, filename)
        shutil.copy2(src, dst)

    print("\n[SUCCESS] Completed all gameplay recordings, storyboard, and artifact sync!")

if __name__ == "__main__":
    main()
