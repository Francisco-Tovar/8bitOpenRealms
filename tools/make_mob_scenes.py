"""Writes the scenes of the rolly polly and the bat from their pictures.  python tools/make_mob_scenes.py"""
def scene(name, script, pics, anims, radius, bar, sprite_y):
    ids = {p: "t%d" % i for i, p in enumerate(pics)}
    out = ["[gd_scene format=3]\n", '[ext_resource type="Script" path="res://src/Enemies/%s.gd" id="script"]' % script]
    out += ['[ext_resource type="Texture2D" path="res://src/Assets/monsters/%s.png" id="%s"]' % (p, i) for p, i in ids.items()]
    out.append('\n[sub_resource type="CircleShape2D" id="shape"]\nradius = %.1f\n' % radius)
    rows = []
    for anim, (speed, frames) in anims.items():
        cells = ", ".join('{\n"duration": 1.0,\n"texture": ExtResource("%s")\n}' % ids[f] for f in frames)
        rows.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.1f\n}' % (cells, anim, speed))
    out.append('[sub_resource type="SpriteFrames" id="frames"]\nanimations = [%s]\n' % ", ".join(rows))
    out.append('''[node name="%s" type="CharacterBody2D" groups=["enemies"]]
collision_layer = 4
collision_mask = %d
motion_mode = 1
script = ExtResource("script")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("shape")

[node name="AnimatedSprite2D" type="AnimatedSprite2D" parent="."]
position = Vector2(0, %d)
sprite_frames = SubResource("frames")
animation = &"walk_down"
autoplay = "walk_down"

[node name="HPBar" type="ProgressBar" parent="."]
offset_left = -8.0
offset_top = %.1f
offset_right = 8.0
offset_bottom = %.1f
value = 100.0
show_percentage = false
''' % (script, 1 if name == "bat" else 7, sprite_y, bar, bar + 4))
    open("src/Enemies/%s.tscn" % script, "w", encoding="utf8", newline="\n").write("\n".join(out))

V = ("down", "left", "right", "up")
r = lambda n: "rolly/" + n
pics = [r("%s_%d" % (v, i)) for v in V for i in range(3)] + [r("roll_%d" % i) for i in range(4)] + [r("dazed_0"), r("dazed_1")]
anims = {"walk_" + v: (8, [r(v + "_0"), r(v + "_1"), r(v + "_2"), r(v + "_1")]) for v in V}
anims["roll"] = (26, [r("roll_%d" % i) for i in range(4)])
anims["roll_back"] = (26, [r("roll_%d" % i) for i in (3, 2, 1, 0)])
anims["dazed"] = (11, [r("dazed_0"), r("dazed_1")])
scene("rolly", "RollyPolly", pics, anims, 7, -18, -2)
b = lambda n: "bat/" + n
scene("bat", "Bat", [b("%s_%d" % (v, i)) for v in V for i in range(4)], {"walk_" + v: (13, [b("%s_%d" % (v, i)) for i in range(4)]) for v in V}, 6, -32, -11)
