import os
import json
import math
from PIL import Image, ImageDraw, ImageFont

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
TELEMETRY_FILE = os.path.join(ROOT_DIR, "docs", "simulation_movement_telemetry.json")
OUTPUT_IMAGE = os.path.join(ROOT_DIR, "docs", "daayakattai_movement_trajectories.png")
STORYBOARD_IMAGE = os.path.join(ROOT_DIR, "docs", "daayakattai_movement_storyboard.png")
CONVERSATION_ARTIFACTS = r"C:\Users\visha\.gemini\antigravity-ide\brain\8b46cea3-b48b-4406-9455-625c977a3189"

with open(TELEMETRY_FILE, "r", encoding="utf-8") as f:
    telemetry = json.load(f)

# Colors
WOOD_BG = (42, 21, 10)
WOOD_GRAIN = (28, 12, 5)
CELL_MAPLE = (245, 234, 205)
CELL_BORDER = (42, 21, 8)
GOLD = (217, 168, 67)
BRASS = (212, 175, 55)
WHITE = (255, 255, 255)
BLACK = (0, 0, 0)
SAFE_RED = (214, 46, 46)
SAFE_PURPLE = (123, 44, 191)
SAFE_GREEN = (46, 158, 79)
SAFE_ORANGE = (232, 93, 4)
TEAM_BLUE = (46, 111, 214)

TRAJ_DEPLOY = (255, 193, 7)       # Amber gold
TRAJ_OUTER = (0, 229, 255)        # Electric cyan
TRAJ_CAPTURE = (255, 45, 85)      # Vivid crimson
TRAJ_INNER = (190, 80, 255)       # Purple
TRAJ_FINISH = (50, 255, 126)      # Neon green

def is_unused_corner(r, c):
    if r <= 5 and c <= 5 and not (r == 5 and c == 5): return True
    if r <= 5 and c >= 9 and not (r == 5 and c == 9): return True
    if r >= 9 and c <= 5 and not (r == 9 and c == 5): return True
    if r >= 9 and c >= 9 and not (r == 9 and c == 9): return True
    return False

def is_safe_cross(r, c):
    if (r == 0 and c == 7) or (r == 7 and c == 0) or (r == 7 and c == 14) or (r == 14 and c == 7): return True
    if (r == 5 and c == 7) or (r == 7 and c == 5) or (r == 7 and c == 9) or (r == 9 and c == 7): return True
    if (r == 5 and c == 5) or (r == 5 and c == 9) or (r == 9 and c == 5) or (r == 9 and c == 9): return True
    return False

def get_cell_color(r, c):
    if (r == 0 and c == 7) or (r == 5 and c == 7): return SAFE_RED
    if (r == 7 and c == 0) or (r == 7 and c == 5): return SAFE_PURPLE
    if (r == 7 and c == 9) or (r == 7 and c == 14): return SAFE_GREEN
    if (r == 14 and c == 7) or (r == 9 and c == 7): return SAFE_ORANGE
    if (r == 5 and c == 5): return SAFE_RED
    if (r == 5 and c == 9): return SAFE_GREEN
    if (r == 9 and c == 5): return SAFE_PURPLE
    if (r == 9 and c == 9): return SAFE_ORANGE
    return None

def render_main_board_with_trajectories():
    IMG_SIZE = 1600
    BOARD_MARGIN = 60
    GRID_SIZE = 15
    board_dim = IMG_SIZE - 2 * BOARD_MARGIN
    cell_size = board_dim / GRID_SIZE

    img = Image.new("RGB", (IMG_SIZE, IMG_SIZE), WOOD_BG)
    draw = ImageDraw.Draw(img)

    # Wood grain simulation
    for y in range(0, IMG_SIZE, 6):
        draw.line([(0, y), (IMG_SIZE, y)], fill=WOOD_GRAIN, width=2)

    # Outer border gold inlays
    draw.rectangle([BOARD_MARGIN - 15, BOARD_MARGIN - 15, IMG_SIZE - BOARD_MARGIN + 15, IMG_SIZE - BOARD_MARGIN + 15], outline=GOLD, width=4)
    draw.rectangle([BOARD_MARGIN - 5, BOARD_MARGIN - 5, IMG_SIZE - BOARD_MARGIN + 5, IMG_SIZE - BOARD_MARGIN + 5], outline=BRASS, width=2)

    # 4 Player Yards in corners
    yard_dim = cell_size * 4.2
    # Player 0: North / Top-Left
    p0_yard = [BOARD_MARGIN + cell_size * 0.4, BOARD_MARGIN + cell_size * 0.4, BOARD_MARGIN + cell_size * 0.4 + yard_dim, BOARD_MARGIN + cell_size * 0.4 + yard_dim]
    draw.rounded_rectangle(p0_yard, radius=int(cell_size * 0.5), fill=(60, 20, 20), outline=GOLD, width=3)
    # Player 1: East / Top-Right
    p1_yard = [IMG_SIZE - BOARD_MARGIN - cell_size * 0.4 - yard_dim, BOARD_MARGIN + cell_size * 0.4, IMG_SIZE - BOARD_MARGIN - cell_size * 0.4, BOARD_MARGIN + cell_size * 0.4 + yard_dim]
    draw.rounded_rectangle(p1_yard, radius=int(cell_size * 0.5), fill=(20, 40, 70), outline=BRASS, width=2)
    # Player 2: South / Bottom-Right
    p2_yard = [IMG_SIZE - BOARD_MARGIN - cell_size * 0.4 - yard_dim, IMG_SIZE - BOARD_MARGIN - cell_size * 0.4 - yard_dim, IMG_SIZE - BOARD_MARGIN - cell_size * 0.4, IMG_SIZE - BOARD_MARGIN - cell_size * 0.4]
    draw.rounded_rectangle(p2_yard, radius=int(cell_size * 0.5), fill=(20, 60, 30), outline=BRASS, width=2)
    # Player 3: West / Bottom-Left
    p3_yard = [BOARD_MARGIN + cell_size * 0.4, IMG_SIZE - BOARD_MARGIN - cell_size * 0.4 - yard_dim, BOARD_MARGIN + cell_size * 0.4 + yard_dim, IMG_SIZE - BOARD_MARGIN - cell_size * 0.4]
    draw.rounded_rectangle(p3_yard, radius=int(cell_size * 0.5), fill=(70, 35, 10), outline=BRASS, width=2)

    # Active Turn glow around Player 0 yard
    draw.rounded_rectangle([p0_yard[0] - 6, p0_yard[1] - 6, p0_yard[2] + 6, p0_yard[3] + 6], radius=int(cell_size * 0.5) + 6, outline=GOLD, width=5)

    def get_cell_center(r, c):
        return (
            BOARD_MARGIN + (c + 0.5) * cell_size,
            BOARD_MARGIN + (r + 0.5) * cell_size,
        )

    # Draw Grid Cells
    for r in range(GRID_SIZE):
        for c in range(GRID_SIZE):
            if is_unused_corner(r, c):
                continue
            if 6 <= r <= 8 and 6 <= c <= 8:
                continue

            x0 = BOARD_MARGIN + c * cell_size + 1
            y0 = BOARD_MARGIN + r * cell_size + 1
            x1 = BOARD_MARGIN + (c + 1) * cell_size - 1
            y1 = BOARD_MARGIN + (r + 1) * cell_size - 1

            cell_fill = get_cell_color(r, c)
            if cell_fill is not None:
                draw.rectangle([x0, y0, x1, y1], fill=cell_fill, outline=CELL_BORDER, width=2)
                # Cross marking (Malai)
                draw.line([(x0, y0), (x1, y1)], fill=(0, 0, 0), width=3)
                draw.line([(x1, y0), (x0, y1)], fill=(0, 0, 0), width=3)
            else:
                draw.rectangle([x0, y0, x1, y1], fill=CELL_MAPLE, outline=CELL_BORDER, width=2)

    # Center Home Square (6..8, 6..8)
    cx0 = BOARD_MARGIN + 6 * cell_size + 1
    cy0 = BOARD_MARGIN + 6 * cell_size + 1
    cx1 = BOARD_MARGIN + 9 * cell_size - 1
    cy1 = BOARD_MARGIN + 9 * cell_size - 1
    draw.rectangle([cx0, cy0, cx1, cy1], fill=(245, 230, 190), outline=GOLD, width=4)
    # 4 Quadrants in center square
    draw.line([(cx0, (cy0 + cy1) / 2), (cx1, (cy0 + cy1) / 2)], fill=CELL_BORDER, width=2)
    draw.line([((cx0 + cx1) / 2, cy0), ((cx0 + cx1) / 2, cy1)], fill=CELL_BORDER, width=2)
    # Center sunburst / diamond
    center_pt = ((cx0 + cx1) / 2, (cy0 + cy1) / 2)
    r_dia = cell_size * 0.9
    draw.polygon([
        (center_pt[0], center_pt[1] - r_dia),
        (center_pt[0] + r_dia, center_pt[1]),
        (center_pt[0], center_pt[1] + r_dia),
        (center_pt[0] - r_dia, center_pt[1]),
    ], fill=GOLD, outline=(120, 80, 20), width=2)

    # Home marbles in Player 0 yard
    p0_home_coords = [
        (p0_yard[0] + cell_size * 1.3, p0_yard[1] + cell_size * 1.3),
        (p0_yard[0] + cell_size * 2.8, p0_yard[1] + cell_size * 1.3),
        (p0_yard[0] + cell_size * 1.3, p0_yard[1] + cell_size * 2.8),
        (p0_yard[0] + cell_size * 2.8, p0_yard[1] + cell_size * 2.8),
    ]
    for pt in p0_home_coords:
        draw.ellipse([pt[0] - 18, pt[1] - 18, pt[0] + 18, pt[1] + 18], fill=SAFE_RED, outline=GOLD, width=2)

    # Opponent home marbles in Player 1 yard
    p1_home_coords = [
        (p1_yard[0] + cell_size * 1.3, p1_yard[1] + cell_size * 1.3),
        (p1_yard[0] + cell_size * 2.8, p1_yard[1] + cell_size * 1.3),
        (p1_yard[0] + cell_size * 1.3, p1_yard[1] + cell_size * 2.8),
        (p1_yard[0] + cell_size * 2.8, p1_yard[1] + cell_size * 2.8),
    ]
    for pt in p1_home_coords:
        draw.ellipse([pt[0] - 18, pt[1] - 18, pt[0] + 18, pt[1] + 18], fill=TEAM_BLUE, outline=BRASS, width=2)

    # =========================================================================
    # DRAW MOVEMENT TRAJECTORIES WITH ARROWS & HOP ARCS
    # =========================================================================

    def draw_curved_trajectory(pts, color, width=5, dash=False):
        for i in range(len(pts) - 1):
            p_start = pts[i]
            p_end = pts[i + 1]
            # Draw segment with circle waypoints
            draw.line([p_start, p_end], fill=color, width=width)
            draw.ellipse([p_start[0] - 7, p_start[1] - 7, p_start[0] + 7, p_start[1] + 7], fill=color, outline=BLACK, width=2)
        # End cap arrow / disc
        p_last = pts[-1]
        draw.ellipse([p_last[0] - 12, p_last[1] - 12, p_last[0] + 12, p_last[1] + 12], fill=WHITE, outline=color, width=4)

    def draw_parabolic_arc(start, end, color, apex_offset=40, width=5):
        # Generate 20 points along quadratic curve
        pts = []
        for i in range(21):
            t = i / 20.0
            x = (1 - t) * start[0] + t * end[0]
            # Parabolic lift perpendicular to vector
            dx = end[0] - start[0]
            dy = end[1] - start[1]
            dist = math.hypot(dx, dy)
            if dist == 0: dist = 1
            # Normal vector
            nx = -dy / dist
            ny = dx / dist
            lift = 4 * apex_offset * t * (1 - t)
            pts.append((x + nx * lift, y + ny * lift))
        for i in range(len(pts) - 1):
            draw.line([pts[i], pts[i + 1]], fill=color, width=width)
        # Arrowhead at end
        draw.ellipse([end[0] - 10, end[1] - 10, end[0] + 10, end[1] + 10], fill=color, outline=WHITE, width=2)

    # 1. DEPLOY TRAJECTORY (P0 Home Yard -> North Gate (5, 7))
    deploy_start = p0_home_coords[0]
    deploy_gate = get_cell_center(5, 7)
    draw_parabolic_arc(deploy_start, deploy_gate, TRAJ_DEPLOY, apex_offset=-60, width=6)
    # Starting gate target ring
    draw.ellipse([deploy_gate[0] - 28, deploy_gate[1] - 28, deploy_gate[0] + 28, deploy_gate[1] + 28], outline=TRAJ_DEPLOY, width=4)

    # 2. OUTER TRACK MOVEMENT (Hop along 4 cells: (5, 7) -> (5, 8) -> (5, 9) -> (6, 9) -> (7, 9))
    outer_pts = [
        get_cell_center(5, 7),
        get_cell_center(5, 8),
        get_cell_center(5, 9),
        get_cell_center(6, 9),
        get_cell_center(7, 9),
    ]
    draw_curved_trajectory(outer_pts, TRAJ_OUTER, width=6)

    # 3. CAPTURE (VETTU) TRAJECTORY ((4, 14) -> (6, 14))
    vettu_start = get_cell_center(4, 14)
    vettu_target = get_cell_center(6, 14)
    draw_parabolic_arc(vettu_start, vettu_target, TRAJ_CAPTURE, apex_offset=45, width=6)
    # Crosshair capture star on (6, 14)
    draw.ellipse([vettu_target[0] - 32, vettu_target[1] - 32, vettu_target[0] + 32, vettu_target[1] + 32], outline=TRAJ_CAPTURE, width=4)
    draw.line([(vettu_target[0] - 40, vettu_target[1]), (vettu_target[0] + 40, vettu_target[1])], fill=TRAJ_CAPTURE, width=3)
    draw.line([(vettu_target[0], vettu_target[1] - 40), (vettu_target[0], vettu_target[1] + 40)], fill=TRAJ_CAPTURE, width=3)
    # Dashed return line sending captured piece to Player 1 yard
    draw.line([vettu_target, p1_home_coords[0]], fill=(255, 100, 100), width=3)

    # 4. INNER TRACK ENTRY ((5, 7) -> (6, 7) -> (7, 7))
    inner_pts = [
        get_cell_center(5, 7),
        get_cell_center(6, 7),
        get_cell_center(7, 7),
    ]
    draw_curved_trajectory(inner_pts, TRAJ_INNER, width=7)

    # 5. PAZHAM CENTER FINISH (Victory Starburst at (7, 7))
    pazham_center = get_cell_center(7, 7)
    for angle_deg in range(0, 360, 45):
        rad = math.radians(angle_deg)
        x_out = pazham_center[0] + math.cos(rad) * 45
        y_out = pazham_center[1] + math.sin(rad) * 45
        draw.line([pazham_center, (x_out, y_out)], fill=TRAJ_FINISH, width=4)
    draw.ellipse([pazham_center[0] - 18, pazham_center[1] - 18, pazham_center[0] + 18, pazham_center[1] + 18], fill=TRAJ_FINISH, outline=WHITE, width=3)

    # =========================================================================
    # LEGEND & TELEMETRY ANNOTATION PANEL (BOTTOM)
    # =========================================================================
    panel_rect = [BOARD_MARGIN, IMG_SIZE - BOARD_MARGIN - 130, IMG_SIZE - BOARD_MARGIN, IMG_SIZE - BOARD_MARGIN - 10]
    draw.rounded_rectangle(panel_rect, radius=12, fill=(20, 10, 5), outline=GOLD, width=3)

    # Legend items
    legend_x = BOARD_MARGIN + 30
    legend_y = IMG_SIZE - BOARD_MARGIN - 110

    def draw_legend_item(x, y, color, title, desc):
        draw.ellipse([x - 12, y - 12, x + 12, y + 12], fill=color, outline=WHITE, width=2)
        # Fallback basic bitmap text
        draw.text((x + 22, y - 18), title, fill=GOLD)
        draw.text((x + 22, y + 2), desc, fill=WHITE)

    draw_legend_item(legend_x, legend_y + 15, TRAJ_DEPLOY, "1. DEPLOY (Roll 1 & 5)", "Home Yard -> Gate (5, 7)")
    draw_legend_item(legend_x + 360, legend_y + 15, TRAJ_OUTER, "2. OUTER HOP RUN", "(5, 7) -> (7, 9) Corner Traversal")
    draw_legend_item(legend_x + 750, legend_y + 15, TRAJ_CAPTURE, "3. VETTU (Capture)", "Cell (6, 14) -> Cut Opponent Home")
    draw_legend_item(legend_x + 1150, legend_y + 15, TRAJ_INNER, "4. INNER & PAZHAM", "Inner Channel -> Home (7, 7)")

    # Title header banner (Top)
    title_rect = [BOARD_MARGIN, 10, IMG_SIZE - BOARD_MARGIN, 55]
    draw.rounded_rectangle(title_rect, radius=8, fill=(25, 12, 6), outline=GOLD, width=2)
    draw.text((BOARD_MARGIN + 20, 20), "DAAYAKATTAI MOVEMENT & TRAJECTORY SIMULATION • 15x15 CRUCIFORM BOARD", fill=GOLD)

    img.save(OUTPUT_IMAGE, "PNG")
    print(f"Saved main movement trajectory image to: {OUTPUT_IMAGE}")

    # Copy to artifacts directory
    artifact_copy = os.path.join(CONVERSATION_ARTIFACTS, "daayakattai_movement_trajectories.png")
    img.save(artifact_copy, "PNG")
    print(f"Copied to artifact path: {artifact_copy}")

render_main_board_with_trajectories()

def render_storyboard():
    W = 1600
    H = 480
    img = Image.new("RGB", (W, H), (25, 12, 6))
    draw = ImageDraw.Draw(img)

    panels = [
        ("Step 1: Deployment (1 & 5)", "Pawn exits home base yard\nand hops into starting gate\ncell (5, 7) on roll 1 (Dhayam)\nor roll 5 (Vaigal).", TRAJ_DEPLOY),
        ("Step 2: Cruciform Track Hop", "Pawn follows exact\ncell-by-cell coordinate\nsequence through arm corners\nwith 3D parabolic elevation.", TRAJ_OUTER),
        ("Step 3: Vettu (Capture)", "Landing on opponent on\nnon-malai cell sends piece home,\nunlocks player.hasVettu=true,\nand awards extra roll.", TRAJ_CAPTURE),
        ("Step 4: Pazham (Center Finish)", "With vettu unlocked, pawn\nenters inner arm channel and\nsteps into sacred center (7, 7)\ntransitioning to finished!", TRAJ_FINISH),
    ]

    panel_w = (W - 50) / 4
    for i, (title, desc, color) in enumerate(panels):
        px0 = 10 + i * (panel_w + 10)
        py0 = 15
        px1 = px0 + panel_w
        py1 = H - 15

        draw.rounded_rectangle([px0, py0, px1, py1], radius=12, fill=(40, 20, 10), outline=color, width=3)
        draw.ellipse([px0 + 20, py0 + 25, px0 + 44, py0 + 49], fill=color, outline=WHITE, width=2)
        draw.text((px0 + 55, py0 + 25), title, fill=GOLD)
        draw.text((px0 + 20, py0 + 70), desc, fill=WHITE)

        # Draw miniature board coordinate diagram inside each panel
        diag_rect = [px0 + 20, py0 + 170, px1 - 20, py1 - 20]
        draw.rounded_rectangle(diag_rect, radius=8, fill=(15, 8, 4), outline=GOLD, width=1)
        # Center marker in diagram
        dcx = (diag_rect[0] + diag_rect[2]) / 2
        dcy = (diag_rect[1] + diag_rect[3]) / 2
        if i == 0:
            # Home -> Gate arc
            draw.ellipse([diag_rect[0] + 25, dcy - 12, diag_rect[0] + 49, dcy + 12], fill=SAFE_RED, outline=WHITE, width=1)
            draw.line([(diag_rect[0] + 49, dcy), (diag_rect[2] - 35, dcy)], fill=color, width=4)
            draw.ellipse([diag_rect[2] - 35, dcy - 12, diag_rect[2] - 11, dcy + 12], fill=color, outline=WHITE, width=2)
        elif i == 1:
            # L-shaped corner hop
            draw.line([(diag_rect[0] + 30, dcy + 30), (dcx, dcy + 30), (dcx, dcy - 30), (diag_rect[2] - 30, dcy - 30)], fill=color, width=4)
        elif i == 2:
            # Strike crosshair
            draw.ellipse([dcx - 25, dcy - 25, dcx + 25, dcy + 25], outline=color, width=3)
            draw.line([(dcx - 35, dcy), (dcx + 35, dcy)], fill=color, width=3)
            draw.line([(dcx, dcy - 35), (dcx, dcy + 35)], fill=color, width=3)
        elif i == 3:
            # Pazham starburst
            draw.ellipse([dcx - 22, dcy - 22, dcx + 22, dcy + 22], fill=color, outline=WHITE, width=2)

    img.save(STORYBOARD_IMAGE, "PNG")
    print(f"Saved movement storyboard image to: {STORYBOARD_IMAGE}")

    # Copy to artifacts directory
    artifact_copy = os.path.join(CONVERSATION_ARTIFACTS, "daayakattai_movement_storyboard.png")
    img.save(artifact_copy, "PNG")
    print(f"Copied to artifact path: {artifact_copy}")

render_storyboard()
print("All movement simulation images generated successfully.")
