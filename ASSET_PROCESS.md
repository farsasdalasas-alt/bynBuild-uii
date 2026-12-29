# إعادة البناء
1. `python3 tools/build_human.py` (يحتاج numpy وPillow وscipy) ← human.glb، ويطبع L1 وL2 وANKLE وGUARD التي يجب نسخها إلى main.gd.
2. `python3 tools/make_icons.py` ← الأيقونات.
3. صور المحرك: `godot --rendering-driver opengl3 --resolution 700x1000 -s res://tools/shots.gd -- <مجلد> face|views|motion`
4. صور اللعبة: `godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 -s res://tools/game_shots.gd -- <مجلد>`

human.glb.import يضبط remove_immutable_tracks=false لأن طبقة الهبوط تعدّل العظام كل إطار.

# الخزانة ومحرر الشخصيات
- كل قطعة (Body, Feet, Eyes, Lashes, Hair, Shirt, Shorts) شبكة مستقلة على هيكل واحد من 52 عظمة.
- `character.gd`: إظهار وإخفاء القطع، إلباس قطعة جديدة، وأشكال الجسم heavier وslimmer وmuscular.
- قطعة ملابس جديدة: أضف clip_part في build_human.py فترث الأوزان وأشكال الجسم.
