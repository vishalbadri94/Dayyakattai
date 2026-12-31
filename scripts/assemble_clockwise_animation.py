import os
import glob
from PIL import Image

ARTIFACT_DIR = r"C:\Users\visha\.gemini\antigravity-ide\brain\07b6271f-ce57-4c14-b74f-84bd98ec7eb3"

def main():
    frame_files = [
        os.path.join(ARTIFACT_DIR, "clockwise_step_00_initial_yard.png"),
        os.path.join(ARTIFACT_DIR, "clockwise_step_01_deploy_gate.png"),
        os.path.join(ARTIFACT_DIR, "clockwise_step_02_north_tip.png"),
        os.path.join(ARTIFACT_DIR, "clockwise_step_03_east_tip.png"),
        os.path.join(ARTIFACT_DIR, "clockwise_step_04_south_tip.png"),
        os.path.join(ARTIFACT_DIR, "clockwise_step_05_west_tip.png"),
        os.path.join(ARTIFACT_DIR, "clockwise_step_06_home_entrance.png"),
        os.path.join(ARTIFACT_DIR, "clockwise_step_07_pazham_finish.png"),
    ]

    images = []
    for f in frame_files:
        if os.path.exists(f):
            img = Image.open(f).convert("RGBA")
            # Resize for optimal display and fast loading
            img = img.resize((700, 700), Image.Resampling.LANCZOS)
            images.append(img)
        else:
            print(f"Warning: frame not found {f}")

    if not images:
        print("No images found to assemble!")
        return

    # Save animated WebP
    webp_path = os.path.join(ARTIFACT_DIR, "clockwise_movement_demo.webp")
    images[0].save(
        webp_path,
        save_all=True,
        append_images=images[1:],
        duration=900,
        loop=0,
        quality=90
    )
    print(f"Successfully saved animated WebP to: {webp_path}")

    # Save animated GIF
    gif_path = os.path.join(ARTIFACT_DIR, "clockwise_movement_demo.gif")
    images[0].save(
        gif_path,
        save_all=True,
        append_images=images[1:],
        duration=900,
        loop=0
    )
    print(f"Successfully saved animated GIF to: {gif_path}")

if __name__ == "__main__":
    main()
