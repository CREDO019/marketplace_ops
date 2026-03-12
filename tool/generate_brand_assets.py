from __future__ import annotations

import re
import math
import random
from pathlib import Path
from typing import Iterable

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
BRAND_DIR = ROOT / 'assets' / 'branding'
ANDROID_DIR = ROOT / 'android' / 'app' / 'src' / 'main' / 'res'
IOS_DIR = ROOT / 'ios' / 'Runner' / 'Assets.xcassets' / 'AppIcon.appiconset'
MACOS_DIR = ROOT / 'macos' / 'Runner' / 'Assets.xcassets' / 'AppIcon.appiconset'
WEB_DIR = ROOT / 'web'
WINDOWS_ICON = ROOT / 'windows' / 'runner' / 'resources' / 'app_icon.ico'
SOURCE_ICON_CANDIDATES = (
    BRAND_DIR / 'source_icon.png',
    BRAND_DIR / 'source_icon.jpg',
    BRAND_DIR / 'source_icon.jpeg',
    BRAND_DIR / 'project_icon.png',
    BRAND_DIR / 'project_icon.jpg',
    BRAND_DIR / 'project_icon.jpeg',
)

COLOR_MINT = (16, 185, 129)
COLOR_BLUE = (37, 99, 235)
COLOR_NAVY = (15, 23, 42)
COLOR_SLATE = (30, 41, 59)
COLOR_WHITE = (255, 255, 255)
COLOR_AMBER = (251, 191, 36)


class OrganicNoise:
    """İnsan el hissini veren organik gürültü üreteci"""

    def __init__(self, seed: int = 42):
        random.seed(seed)
        self.permutation = list(range(256))
        random.shuffle(self.permutation)
        self.permutation += self.permutation

    def interpolate(self, a: float, b: float, t: float) -> float:
        """Yumuşak easing fonksiyonu"""
        t = t * t * (3 - 2 * t)
        return a * (1 - t) + b * t

    def perlin(self, x: float, y: float) -> float:
        """Basit perlin gürültü - doğal varyasyonlar için"""
        xi = int(x) % 256
        yi = int(y) % 256
        xf = x - int(x)
        yf = y - int(y)

        n00 = random.random() * 2 - 1
        n10 = random.random() * 2 - 1
        n01 = random.random() * 2 - 1
        n11 = random.random() * 2 - 1

        u = self.interpolate(n00, n10, xf)
        v = self.interpolate(n01, n11, xf)
        return self.interpolate(u, v, yf)

    def jitter(self, value: float, amount: float = 0.15) -> float:
        """Değerlere doğal varyasyon ekle"""
        return value + (random.random() - 0.5) * amount * value


def mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def make_gradient(size: int) -> Image.Image:
    """İyileştirilmiş gradyan - daha canlı ve doğal"""
    image = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    pixels = image.load()
    noise = OrganicNoise()

    for y in range(size):
        for x in range(size):
            # Daha karmaşık gradyan hesaplaması
            diagonal_t = (x + y) / (2 * max(1, size - 1))
            vertical_t = y / max(1, size - 1)

            # Organik varyasyon ekle
            organic_var = noise.perlin(x / 100, y / 100) * 0.08
            diagonal_t = max(0, min(1, diagonal_t + organic_var))

            color = mix(COLOR_MINT, COLOR_BLUE, diagonal_t)
            color = mix(color, COLOR_NAVY, vertical_t * 0.34)
            pixels[x, y] = (*color, 255)

    # Hafif blur - doğal görünüm
    image = image.filter(ImageFilter.GaussianBlur(0.5))
    return image


def add_soft_light(base: Image.Image, box: tuple[int, int, int, int],
                   color: tuple[int, int, int], alpha: int, blur: int,
                   organic: bool = True) -> Image.Image:
    """Yumuşak ışık - organik varyasyonla"""
    overlay = Image.new('RGBA', base.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)

    if organic:
        # Mükemmel elips yerine hafif asimetrik şekil
        noise = OrganicNoise()
        x0, y0, x1, y1 = box

        # Kenarları hafif bozundur
        jitter_amount = (x1 - x0) * 0.03
        x0 += random.randint(-int(jitter_amount), int(jitter_amount))
        y0 += random.randint(-int(jitter_amount), int(jitter_amount))
        x1 += random.randint(-int(jitter_amount), int(jitter_amount))
        y1 += random.randint(-int(jitter_amount), int(jitter_amount))

        draw.ellipse((x0, y0, x1, y1), fill=(*color, alpha))
    else:
        draw.ellipse(box, fill=(*color, alpha))

    overlay = overlay.filter(ImageFilter.GaussianBlur(blur))
    return Image.alpha_composite(base, overlay)


def draw_organic_circle(draw: ImageDraw.ImageDraw, center: tuple[int, int],
                       radius: int, outline: tuple[int, int, int, int],
                       width: int, segments: int = 64) -> None:
    """Organik daire - el çizimi hissi ile"""
    noise = OrganicNoise()
    points = []

    for i in range(segments + 1):
        angle = (i / segments) * 2 * math.pi

        # Yarıçapa doğal varyasyon ekle
        radius_var = radius * (1 + noise.perlin(i * 0.5, 0) * 0.04)

        x = center[0] + radius_var * math.cos(angle)
        y = center[1] + radius_var * math.sin(angle)
        points.append((x, y))

    draw.line(points, fill=outline, width=width, joint='curve')


def draw_organic_bar(draw: ImageDraw.ImageDraw, x0: float, y0: float,
                    x1: float, y1: float, radius: int,
                    fill: tuple[int, int, int, int]) -> None:
    """Organik bar - el çizimi hissi ile"""
    noise = OrganicNoise()

    # Küçük sapmalı pozisyon
    jitter = (x1 - x0) * 0.02
    x0 += random.uniform(-jitter, jitter)
    x1 += random.uniform(-jitter, jitter)
    y0 += random.uniform(-jitter, jitter)
    y1 += random.uniform(-jitter, jitter)

    draw.rounded_rectangle(
        (int(x0), int(y0), int(x1), int(y1)),
        radius=radius,
        fill=fill,
    )


def draw_brand_mark(size: int = 1024) -> Image.Image:
    """İyileştirilmiş logo - insan eli hissini veren organik detaylar"""
    canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    noise = OrganicNoise()

    # ========== GÖLGE ==========
    shadow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow)
    margin = int(size * 0.08)

    # Gölgeye hafif asimetriler
    shadow_offset_x = int(size * 0.01)
    shadow_offset_y = int(size * 0.015)

    shadow_draw.rounded_rectangle(
        (margin + shadow_offset_x, margin + int(size * 0.02) + shadow_offset_y,
         size - margin + shadow_offset_x, size - margin + int(size * 0.02) + shadow_offset_y),
        radius=int(size * 0.22),
        fill=(6, 10, 20, 60),  # Hafif ışık
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(size * 0.08)))  # Daha yumuşak blur
    canvas = Image.alpha_composite(canvas, shadow)

    # ========== GRADYAN TILE ==========
    tile = make_gradient(size)

    # Yumuşak ışıklar - organik varyasyonla
    tile = add_soft_light(tile,
                         (int(size * 0.09), int(size * 0.03), int(size * 0.55), int(size * 0.43)),
                         COLOR_WHITE, 72, int(size * 0.06), organic=True)
    tile = add_soft_light(tile,
                         (int(size * 0.42), int(size * 0.50), int(size * 0.94), int(size * 0.96)),
                         COLOR_BLUE, 95, int(size * 0.08), organic=True)
    tile = add_soft_light(tile,
                         (int(size * 0.03), int(size * 0.67), int(size * 0.35), int(size * 0.99)),
                         COLOR_MINT, 65, int(size * 0.08), organic=True)

    # Maske - hafif yuvarlatılmış köşeler
    tile_mask = Image.new('L', (size, size), 0)
    mask_draw = ImageDraw.Draw(tile_mask)
    mask_draw.rounded_rectangle(
        (margin, margin, size - margin, size - margin),
        radius=int(size * 0.22),
        fill=255,
    )
    canvas.paste(tile, (0, 0), tile_mask)

    # ========== KENAR ÇIZGISI ==========
    edge = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    edge_draw = ImageDraw.Draw(edge)

    # Organik kenar - el çizimi hissi
    edge_width = max(2, size // 64)
    edge_color = (255, 255, 255, 65)  # Biraz daha saydam

    # Hafif varyasyonlu kenar
    for i in range(edge_width):
        variance = i * 0.5
        edge_draw.rounded_rectangle(
            (margin - variance, margin - variance, size - margin + variance, size - margin + variance),
            radius=int(size * 0.22),
            outline=edge_color,
            width=1,
        )

    canvas = Image.alpha_composite(canvas, edge)

    # ========== GLYPH GÖLGESI ==========
    glyph_shadow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    glyph_shadow_draw = ImageDraw.Draw(glyph_shadow)

    # Organik daire - el çizimi hissi
    center = (size // 2, size // 2)
    radius = int(size * 0.26)
    draw_organic_circle(glyph_shadow_draw, center, radius,
                       (6, 10, 20, 85), max(3, size // 25))

    glyph_shadow = glyph_shadow.filter(ImageFilter.GaussianBlur(int(size * 0.05)))
    canvas = Image.alpha_composite(canvas, glyph_shadow)

    # ========== MAIN GLYPH ==========
    glyph = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(glyph)

    # Dış halka - organik
    ring_box = (int(size * 0.24), int(size * 0.24), int(size * 0.76), int(size * 0.76))
    ring_width = max(8, size // 22)
    draw_organic_circle(draw, center, radius,
                       (255, 255, 255, 220), ring_width, segments=128)

    # Amber aksan - hafif pertürbasyon
    accent_x = int(size * 0.68) + random.randint(-2, 2)
    accent_y = int(size * 0.18) + random.randint(-2, 2)
    accent_box = (accent_x, accent_y, accent_x + int(size * 0.11), accent_y + int(size * 0.11))

    # Asimetrik daire
    draw.ellipse(accent_box, fill=(*COLOR_AMBER, 245))

    # Accent'e hafif gölge
    accent_shadow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    accent_shadow_draw = ImageDraw.Draw(accent_shadow)
    accent_shadow_draw.ellipse(
        (accent_x - 2, accent_y + int(size * 0.02),
         accent_x + int(size * 0.11) + 2, accent_y + int(size * 0.11) + int(size * 0.02)),
        fill=(6, 10, 20, 30)
    )
    accent_shadow = accent_shadow.filter(ImageFilter.GaussianBlur(int(size * 0.02)))
    glyph = Image.alpha_composite(glyph, accent_shadow)

    bar_width = max(10, size // 18)
    bar_radius = max(8, size // 40)
    bar_color = (255, 255, 255, 245)

    # Üç bar - organik
    draw_organic_bar(draw, size * 0.33, size * 0.35, size * 0.39, size * 0.67, bar_radius, bar_color)
    draw_organic_bar(draw, size * 0.47, size * 0.43, size * 0.53, size * 0.67, bar_radius, bar_color)
    draw_organic_bar(draw, size * 0.61, size * 0.35, size * 0.67, size * 0.67, bar_radius, bar_color)

    # Bağlantı hatları - eğrisel ve doğal
    line_color = bar_color
    line_width = int(bar_width * 0.8)

    # İlk çizgi - hafif dalga
    start1 = (int(size * 0.36), int(size * 0.35))
    mid1 = (int(size * 0.50), int(size * 0.51))
    points1 = []
    for i in range(20):
        t = i / 19
        x = start1[0] + (mid1[0] - start1[0]) * t
        y = start1[1] + (mid1[1] - start1[1]) * t
        # Hafif sapma
        x += noise.perlin(i, 0) * 2
        y += noise.perlin(i, 1) * 2
        points1.append((int(x), int(y)))

    draw.line(points1, fill=line_color, width=line_width, joint='curve')

    # İkinci çizgi
    start2 = mid1
    end2 = (int(size * 0.64), int(size * 0.35))
    points2 = []
    for i in range(20):
        t = i / 19
        x = start2[0] + (end2[0] - start2[0]) * t
        y = start2[1] + (end2[1] - start2[1]) * t
        # Hafif sapma
        x += noise.perlin(i + 20, 0) * 2
        y += noise.perlin(i + 20, 1) * 2
        points2.append((int(x), int(y)))

    draw.line(points2, fill=line_color, width=line_width, joint='curve')

    # Alt bar
    draw_organic_bar(draw, size * 0.39, size * 0.71, size * 0.61, size * 0.745, bar_radius, bar_color)

    # Hafif blur - doğal kenar yumuşatması
    glyph = glyph.filter(ImageFilter.GaussianBlur(0.4))
    canvas = Image.alpha_composite(canvas, glyph)

    return canvas


def save_png(image: Image.Image, path: Path, size: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    resized = image.resize((size, size), Image.Resampling.LANCZOS)
    resized.save(path, format='PNG')


def _is_near_white(r: int, g: int, b: int, a: int) -> bool:
    if a < 16:
        return True
    brightness = (r + g + b) / 3
    spread = max(r, g, b) - min(r, g, b)
    return brightness >= 242 and spread <= 18


def _trim_background(image: Image.Image) -> Image.Image:
    rgba = image.convert('RGBA')
    width, height = rgba.size
    pixels = rgba.load()
    mask = Image.new('L', (width, height), 0)
    mask_pixels = mask.load()

    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if not _is_near_white(r, g, b, a):
                mask_pixels[x, y] = 255

    bbox = mask.getbbox()
    if bbox is None:
        return rgba

    row_threshold = max(6, int(width * 0.05))
    col_threshold = max(6, int(height * 0.05))

    rows = []
    for y in range(height):
        count = 0
        for x in range(width):
            if mask_pixels[x, y] > 0:
                count += 1
        if count >= row_threshold:
            rows.append(y)

    cols = []
    for x in range(width):
        count = 0
        for y in range(height):
            if mask_pixels[x, y] > 0:
                count += 1
        if count >= col_threshold:
            cols.append(x)

    if rows and cols:
        bbox = (min(cols), min(rows), max(cols) + 1, max(rows) + 1)

    return rgba.crop(bbox)


def _fit_source_icon(image: Image.Image, size: int = 1024) -> Image.Image:
    trimmed = _trim_background(image)
    source_width, source_height = trimmed.size
    if source_width == 0 or source_height == 0:
        return draw_brand_mark(size)

    canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    inset = int(size * 0.04)
    available = size - (inset * 2)
    scale = min(available / source_width, available / source_height)
    target_width = max(1, int(round(source_width * scale)))
    target_height = max(1, int(round(source_height * scale)))
    resized = trimmed.resize((target_width, target_height), Image.Resampling.LANCZOS)
    offset = ((size - target_width) // 2, (size - target_height) // 2)
    canvas.alpha_composite(resized, dest=offset)
    return canvas


def load_brand_source(size: int = 1024) -> Image.Image:
    for path in SOURCE_ICON_CANDIDATES:
        if not path.exists():
            continue
        with Image.open(path) as image:
            return _fit_source_icon(image, size)
    return draw_brand_mark(size)


def ios_icon_targets() -> Iterable[tuple[Path, int]]:
    pattern = re.compile(r'Icon-App-(\d+(?:\.\d+)?)x\1@(\d)x\.png')
    for path in IOS_DIR.glob('*.png'):
        match = pattern.fullmatch(path.name)
        if not match:
            continue
        base = float(match.group(1))
        scale = int(match.group(2))
        yield path, int(round(base * scale))


def macos_icon_targets() -> Iterable[tuple[Path, int]]:
    pattern = re.compile(r'app_icon_(\d+)\.png')
    for path in MACOS_DIR.glob('*.png'):
        match = pattern.fullmatch(path.name)
        if match:
            yield path, int(match.group(1))


def android_icon_targets() -> Iterable[tuple[Path, int]]:
    mapping = {
        'mipmap-mdpi': 48,
        'mipmap-hdpi': 72,
        'mipmap-xhdpi': 96,
        'mipmap-xxhdpi': 144,
        'mipmap-xxxhdpi': 192,
    }
    for folder, size in mapping.items():
        yield ANDROID_DIR / folder / 'ic_launcher.png', size


def main() -> None:
    base = load_brand_source(1024)
    save_png(base, BRAND_DIR / 'marketplace_ops_mark.png', 1024)
    save_png(base, BRAND_DIR / 'marketplace_ops_mark_512.png', 512)
    save_png(base, WEB_DIR / 'favicon.png', 64)
    save_png(base, WEB_DIR / 'icons' / 'Icon-192.png', 192)
    save_png(base, WEB_DIR / 'icons' / 'Icon-512.png', 512)
    save_png(base, WEB_DIR / 'icons' / 'Icon-maskable-192.png', 192)
    save_png(base, WEB_DIR / 'icons' / 'Icon-maskable-512.png', 512)

    for path, size in ios_icon_targets():
        save_png(base, path, size)

    for path, size in macos_icon_targets():
        save_png(base, path, size)

    for path, size in android_icon_targets():
        save_png(base, path, size)

    WINDOWS_ICON.parent.mkdir(parents=True, exist_ok=True)
    base.resize((256, 256), Image.Resampling.LANCZOS).save(
        WINDOWS_ICON,
        format='ICO',
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )


if __name__ == '__main__':
    main()
