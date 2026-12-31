import os
import sys
import re
from openai import OpenAI

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
TARGET_WIDGET = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "widgets", "dice_animation_widget.dart")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

prompt = """
You are the world's master Flutter engineer and custom painter artist.
We need to create the ultimate, photorealistic, physics-based traditional South Indian Daayakattai Dice Sticks widget ("தாயக்கட்டை").

In South India (Tamil Nadu), Daayakattai is played NOT with modern cube dice, but with a pair of 2 long solid brass cuboidal rods (rods/sticks).
Look at the physical properties of real-life Daayakattai brass dice rods:
1. Physical Form & Proportions:
   - A pair of 2 long, solid rectangular brass rods.
   - Proportions: Elongated cuboid (e.g. width ~32px, length ~130px, depth ~28px).
   - Pyramidal or beveled end-caps (chamfered bevels at the tips).
   - Solid cast brass with rich metallic gradient:
     - Specular highlight rim: Color(0xFFFFF7D6)
     - Polished radiant brass: Color(0xFFF5CD54)
     - Deep warm brass body: Color(0xFFB8860B)
     - Burnished antique shadow: Color(0xFF6E4D06)
   - 3D Chamfered Edge Bevels: A distinct lighter highlight edge and darker inner bevel along the long edges.
   - When rotated in 3D perspective, the side facet of the brass cuboid becomes visible with realistic darker shading (Color(0xFF5A3C04) to Color(0xFF8A6210)), providing convincing 3D stereoscopic depth!

2. Authentic Drilled / Engraved Pips (Circular Hollows):
   - Traditional Daayakattai has 4 long faces:
     - Face 0: Blank face (smooth polished brass surface, or subtle concentric ring engraved in the center).
     - Face 1: 1 single circular engraved hollow centered on the rod.
     - Face 2: 2 circular engraved hollows evenly spaced along the rod's length.
     - Face 3: 3 circular engraved hollows evenly spaced along the rod's length.
   - Each pip is rendered as a physically recessed hole:
     - Outer gold specular rim ring: Color(0xFFFFEFA0)
     - Dark deep deboss inner shadow: Color(0xFF1E0C04)
     - Traditional dark carmine / ruby enamel cavity fill: Color(0xFF4A1008)
     - Crisp bottom-right reflection so the pip looks carved into solid brass!

3. Tumbling & Rolling Physics ("like real life"):
   - When clicked / rolling (`isRolling: true`):
     - An 850ms - 950ms realistic physics simulation using an AnimationController with a spring/bounce curve.
     - Bouncing elevation: The rods leap off the table, bounce 3 times with physical damping (decaying amplitude).
     - Dynamic 3D Tumbling Rotation:
       - Fast rolling spin along the longitudinal axis (simulating the rod rolling across its faces: face 0 -> 1 -> 2 -> 3 -> 0...).
       - Tumbling pitch & yaw: Rod 1 wobbles and tilts at a slight angle (e.g. -12° to +15°), Rod 2 rolls with a slightly offset trajectory (+10° to -14°), bouncing naturally without overlapping unnaturally.
       - Dynamic Contact Shadows: Realistic blurred drop shadow beneath each rod that spreads/blurs when airborne, and sharpens/snaps tight when striking the wooden surface on bounces!
     - Deceleration & Settling:
       - The rolling spin slows down realistically as kinetic energy is lost.
       - The rods settle flat with a gentle damped micro-wobble onto their final target faces (`die1` for Rod 1, `die2` for Rod 2).
       - Upon settling, a radiant specular light gleam sweeps across both brass rods!

4. Interactive Click-to-Roll & Accessible UI:
   - The entire widget is interactive! Wrapped in `GestureDetector` / `MouseRegion` with `SystemMouseCursors.click` when rollable.
   - When `canRoll` is true:
     - Subtle ambient breathing / metallic shimmer.
     - Welcoming tooltip / indicator: "🎲 தட்டவும் / Tap to Roll" with golden typography.
   - When rolling:
     - Animated indicator: "உருளுகிறது... / Rolling..." with golden pulse.
   - When settled:
     - Clear, bold Tamil & English outcome badge:
       - 1: '1 - தாயம் (Dhayam) 🌟'
       - 5: '5 - வைகல் (Vaikal) 🌟'
       - 6: '6 - ஆறு (Aaru) 🌟'
       - 12: '12 - பன்னிரண்டு (Pannirendu) 🌟'
       - 2: '2 - இரண்டு (Two)'
       - 3: '3 - மூன்று (Three)'
       - 4: '4 - நான்கு (Four)'
     - Bonus rolls (1, 5, 6, 12) have a shimmering golden border and celebratory star!

5. Constructor API (Must be 100% backward & forward compatible):
   ```dart
   class DiceAnimationWidget extends StatefulWidget {
     final int rollValue;
     final int die1; // 0, 1, 2, 3 (defaults to 0, or auto-derived if rollValue provided)
     final int die2; // 0, 1, 2, 3 (defaults to 0, or auto-derived if rollValue provided)
     final bool isRolling;
     final VoidCallback? onAnimationComplete;
     final VoidCallback? onTap;
     final bool canRoll;

     const DiceAnimationWidget({
       super.key,
       required this.rollValue,
       this.die1 = 0,
       this.die2 = 0,
       required this.isRolling,
       this.onAnimationComplete,
       this.onTap,
       this.canRoll = false,
     });
   ```
   Note: If `die1 == 0 && die2 == 0 && rollValue > 0`, intelligently deduce valid `die1` and `die2` (e.g. for 1 -> 0,1; for 5 -> 2,3; for 6 -> 3,3; for 12 -> 0,0; for 2 -> 1,1; for 3 -> 1,2; for 4 -> 2,2).

Generate the COMPLETE, production-ready, compilable file `dice_animation_widget.dart`.
Output ONLY the dart code enclosed in ```dart ... ```.
Include all imports, classes, painters, math helpers, and widgets. Do NOT use placeholder comments.
"""

print("Connecting to DeepSeek API (deepseek-chat)...")
client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

response = client.chat.completions.create(
    model="deepseek-chat",
    messages=[
        {"role": "system", "content": "You are the world's master Flutter custom painter and animation engineer. Write flawless, production-grade, highly aesthetic Dart code."},
        {"role": "user", "content": prompt}
    ],
    temperature=0.1,
    max_tokens=6500
)

content = response.choices[0].message.content
match = re.search(r"```dart\s*(.*?)\s*```", content, re.DOTALL)
dart_code = match.group(1) if match else content

out_path = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "widgets", "dice_animation_widget.dart")
with open(out_path, "w", encoding="utf-8") as f:
    f.write(dart_code)

print(f"Successfully generated {out_path} ({len(dart_code)} bytes).")
