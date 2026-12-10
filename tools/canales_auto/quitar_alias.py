import re
t = open('crear_canales.py', encoding='utf-8').read()
t2 = re.sub(r"ALIAS = \{.*?\n\}\n", "ALIAS = {}\n", t, count=1, flags=re.S)
assert t2 != t, "no encontré ALIAS"
open('crear_canales.py', 'w', encoding='utf-8').write(t2)
print('ok')
