from PIL import Image, ImageDraw

# Create a 32x32 transparent image
img = Image.new('RGBA', (32, 32), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)

# Draw a white crescent arc
# (x0, y0, x1, y1), start_angle, end_angle, fill_color, width
# Angles are in degrees: 0 is at 3 o'clock, 90 is 6 o'clock
draw.arc([4, 4, 28, 28], 150, 330, fill=(255, 255, 255, 255), width=3)
draw.arc([6, 6, 26, 26], 150, 330, fill=(255, 255, 255, 180), width=1)

# Save as PNG
img.save('d:/REPOSITORIO/8bitOpenRealms/src/Assets/vfx_sword_slash.png')
print("Successfully generated clean pixel-art slash PNG.")
