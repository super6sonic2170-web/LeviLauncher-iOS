#!/usr/bin/env python3
"""
LeviLauncher iOS App Icon Generator

Generates app icon with LeviLauncher logo + tiny Minecraft grass block badge at bottom-right.
Uses the reference Android assets as source.
"""

import os
import sys
from PIL import Image, ImageDraw

# iOS App Icon sizes (in pixels)
ICON_SIZES = [
    (20, "iPhone Notification"),
    (29, "iPhone Settings"),
    (40, "iPhone Spotlight"),
    (58, "iPhone Settings @2x"),
    (60, "iPhone App @2x"),
    (76, "iPad App"),
    (80, "iPhone Spotlight @2x"),
    (87, "iPhone Settings @3x"),
    (120, "iPhone App @3x"),
    (152, "iPad App @2x"),
    (167, "iPad Pro App @2x"),
    (180, "iPhone App @3x (large)"),
    (1024, "App Store"),
]

# Mipmap sizes for legacy support
MIPMAP_SIZES = [
    (48, "mipmap-mdpi"),
    (72, "mipmap-hdpi"),
    (96, "mipmap-xhdpi"),
    (144, "mipmap-xxhdpi"),
    (192, "mipmap-xxxhdpi"),
]

# Colors
LEVI_GREEN = (0x22, 0xC5, 0x5E, 255)      # #22C55E
LEVI_GREEN_DARK = (0x16, 0xA3, 0x4A, 255) # #16A34A
LEVI_BG = (0x14, 0x16, 0x19, 255)         # #141619
LEVI_ELEVATED = (0x1E, 0x21, 0x26, 255)   # #1E2126
DIRT_BROWN = (0x8B, 0x5E, 0x3C, 255)      # Dirt color
GRASS_GREEN = (0x22, 0xC5, 0x5E, 255)     # Grass color


def load_reference_logo():
    """Load the LeviLauncher logo from reference Android assets."""
    logo_paths = [
        "Reference/LeviLauncherAndroid/app/src/main/res/drawable-xxxhdpi/ic_leaf_logo.png",
        "Reference/LeviLauncherAndroid/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png",
    ]
    for path in logo_paths:
        if os.path.exists(path):
            print(f"Loading reference logo from: {path}")
            return Image.open(path).convert("RGBA")
    print("WARNING: No reference logo found, generating placeholder")
    return None


def create_grass_block_badge(size):
    """Create a tiny Minecraft grass block badge."""
    badge_size = max(int(size * 0.35), 16)  # ~35% of icon size, minimum 16px
    img = Image.new("RGBA", (badge_size, badge_size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Block dimensions
    block_w = badge_size
    block_h = badge_size
    top_h = max(int(block_h * 0.4), 2)  # Grass top ~40%

    # Draw dirt base (bottom 60%)
    dirt_rect = [0, top_h, block_w, block_h]
    draw.rectangle(dirt_rect, fill=DIRT_BROWN)

    # Draw grass top
    grass_rect = [0, 0, block_w, top_h]
    draw.rectangle(grass_rect, fill=GRASS_GREEN)

    # Add subtle highlight on top edge
    highlight_rect = [0, 0, block_w, max(1, int(top_h * 0.15))]
    draw.rectangle(highlight_rect, fill=(255, 255, 255, 50))

    # Add subtle side shading (right edge slightly darker)
    shade_rect = [block_w - 2, top_h, block_w, block_h]
    draw.rectangle(shade_rect, fill=(0, 0, 0, 80))

    # Add border
    draw.rectangle([0, 0, block_w - 1, block_h - 1], outline=(0, 0, 0, 100), width=1)

    return img


def create_placeholder_logo(size):
    """Create a placeholder LeviLauncher logo (leaf-like shape)."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Center and radius
    cx, cy = size // 2, size // 2
    radius = int(size * 0.42)

    # Draw leaf shape (two overlapping circles)
    # Main leaf body
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius],
                 fill=LEVI_GREEN)
    # Secondary lobe
    draw.ellipse([cx - radius // 2, cy - radius * 1.3, cx + radius // 2, cy - radius * 0.3],
                 fill=LEVI_GREEN)
    # Stem
    stem_w = max(2, int(size * 0.06))
    draw.rectangle([cx - stem_w // 2, cy + radius // 2, cx + stem_w // 2, cy + radius * 1.2],
                   fill=DIRT_BROWN)

    return img


def generate_icon(base_logo, size, output_path):
    """Generate a single icon size with logo + grass block badge."""
    # Create base icon background
    img = Image.new("RGBA", (size, size), LEVI_BG)
    draw = ImageDraw.Draw(img)

    # Add subtle gradient/glow at center
    for i in range(size // 2, 0, -1):
        alpha = int(30 * (1 - i / (size // 2)))
        draw.ellipse([size//2 - i, size//2 - i, size//2 + i, size//2 + i],
                     fill=(*LEVI_GREEN[:3], alpha))

    # Paste logo (centered, scaled to ~70% of icon)
    logo_size = int(size * 0.7)
    if base_logo:
        logo = base_logo.resize((logo_size, logo_size), Image.Resampling.LANCZOS)
    else:
        logo = create_placeholder_logo(logo_size)

    logo_x = (size - logo_size) // 2
    logo_y = (size - logo_size) // 2
    img.paste(logo, (logo_x, logo_y), logo)

    # Add grass block badge at bottom-right
    badge = create_grass_block_badge(size)
    badge_x = size - badge.width - int(size * 0.04)  # 4% margin from right
    badge_y = size - badge.height - int(size * 0.04)  # 4% margin from bottom
    img.paste(badge, (badge_x, badge_y), badge)

    # Save
    img.save(output_path, "PNG")
    print(f"Generated: {output_path} ({size}x{size})")


def generate_all_icons():
    """Generate all required icon sizes."""
    # Load reference logo
    base_logo = load_reference_logo()

    # Create output directories
    os.makedirs("build/Payload/LeviLauncher.app/AppIcon.appiconset", exist_ok=True)
    os.makedirs("build/Payload/LeviLauncher.app/Assets.xcassets/AppIcon.appiconset", exist_ok=True)

    # Generate iOS App Icons
    for size, desc in ICON_SIZES:
        output_path = f"build/Payload/LeviLauncher.app/Assets.xcassets/AppIcon.appiconset/Icon-{size}.png"
        generate_icon(base_logo, size, output_path)

    # Generate mipmap icons (Android legacy, but good to have)
    for size, folder in MIPMAP_SIZES:
        os.makedirs(f"build/Payload/LeviLauncher.app/Assets.xcassets/{folder}.appiconset", exist_ok=True)
        output_path = f"build/Payload/LeviLauncher.app/Assets.xcassets/{folder}.appiconset/ic_launcher.png"
        generate_icon(base_logo, size, output_path)

    # Generate Contents.json for iOS AppIcon
    contents_json = {
        "images": [],
        "info": {
            "author": "xcode",
            "version": 1
        }
    }

    for size, _ in ICON_SIZES:
        if size == 1024:
            # App Store icon (1x)
            contents_json["images"].append({
                "size": f"{size}x{size}",
                "idiom": "ios-marketing",
                "filename": f"Icon-{size}.png",
                "scale": "1x"
            })
        elif size in [20, 29, 40, 60, 76, 80]:
            # 1x variants
            contents_json["images"].append({
                "size": f"{size}x{size}",
                "idiom": "iphone" if size != 76 else "ipad",
                "filename": f"Icon-{size}.png",
                "scale": "1x"
            })
        if size in [20, 29, 40, 58, 60, 80, 87, 120, 180]:
            # 2x/3x variants for iPhone
            scale = "2x" if size in [40, 58, 60, 80, 120] else "3x"
            base_size = size // (2 if scale == "2x" else 3)
            contents_json["images"].append({
                "size": f"{base_size}x{base_size}",
                "idiom": "iphone",
                "filename": f"Icon-{size}.png",
                "scale": scale
            })
        if size in [76, 152, 167]:
            # iPad variants
            scale = "2x" if size in [152, 167] else "1x"
            base_size = size // (2 if scale == "2x" else 1)
            contents_json["images"].append({
                "size": f"{base_size}x{base_size}",
                "idiom": "ipad",
                "filename": f"Icon-{size}.png",
                "scale": scale
            })

    # Write Contents.json
    import json
    with open("build/Payload/LeviLauncher.app/Assets.xcassets/AppIcon.appiconset/Contents.json", "w") as f:
        json.dump(contents_json, f, indent=2)

    print("Generated Contents.json for AppIcon.appiconset")

    # Also copy to AppIcon.appiconset in root
    import shutil
    shutil.copytree(
        "build/Payload/LeviLauncher.app/Assets.xcassets/AppIcon.appiconset",
        "build/Payload/LeviLauncher.app/AppIcon.appiconset",
        dirs_exist_ok=True
    )

    print("\nAll icons generated successfully!")


if __name__ == "__main__":
    generate_all_icons()