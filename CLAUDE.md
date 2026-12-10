
PS C:\Programacion\GrupoDifusion\delegado_hub> 
PS C:\Programacion\GrupoDifusion\delegado_hub> Limpieza de grupos duplicados en Firestore (colección de grupos de delegado_hub). Usa las mismas credenciales que canales_auto/crear_canales.py. Script nuevo: canales_auto/dedup_grupos.py, con flags --simular (por defecto) y --aplicar.
>> 
>> 1) Backup: vuelca los 242 grupos completos (id + todos los campos) a canales_auto/grupos_backup_dedup_<timestamp>.json. Siempre, antes de cualquier borrado.
>> 
>> 2) Agrupa por telegramChatId (sin canal: no agrupar, tratar aparte). Por cada canal con >1 grupo conserva el de id más bajo (orden alfabético), salvo FEA Psicología Clínica: conserva EOC6LJ2OP0GQoF8W5m27. Antes de borrar, comprueba que todos los grupos del canal tengan mismo nombre y mismos filtros; si no, NO borres ese canal y lístalo como CONFLICTO.
>> 
>> 3) Borra además UpTBrvDjcIrYWGeTH4Lo (TFA), solo si no tiene telegramChatId y existe otro grupo "Técnico/a Función Administrativa".
>> 
>> 4) --simular imprime: conservados, a eliminar, conflictos y recuento final (esperado: 107 grupos, 134 duplicados + TFA eliminados). No escribe nada. --aplicar exige escribir "BORRAR" por teclado y usa batch.
>> 
>> 5) Avisa si telegramChatId de TCAE (-1006064500000) parece inválido (no llamar a Telegram; solo marcar el patrón de ceros finales) y lístalo en el informe sin modificarlo.
>> 
>> 6) En GroupsRepository (Dart): los grupos automáticos pasan a id determinista = slug del nombre normalizado (sin tildes, minúsculas, guiones); crear el mismo grupo hace set con merge y no pisa telegramChatId/inviteLink existentes. Haz lo mismo en crear_canales.py si crea grupos.
>> 
>> No ejecutes --aplicar. Ejecuta --simular y pégame la salida.
En línea: 3 Carácter: 2
+ 1) Backup: vuelca los 242 grupos completos (id + todos los campos) a  
...
+  ~
Token ')' inesperado en la expresión o la instrucción.
En línea: 5 Carácter: 2
+ 2) Agrupa por telegramChatId (sin canal: no agrupar, tratar aparte).  
...
+  ~
Token ')' inesperado en la expresión o la instrucción.
En línea: 7 Carácter: 2
+ 3) Borra además UpTBrvDjcIrYWGeTH4Lo (TFA), solo si no tiene telegram 
...
+  ~
Token ')' inesperado en la expresión o la instrucción.
En línea: 9 Carácter: 2
+ 4) --simular imprime: conservados, a eliminar, conflictos y recuento  
...
+  ~
Token ')' inesperado en la expresión o la instrucción.
En línea: 9 Carácter: 6
+ 4) --simular imprime: conservados, a eliminar, conflictos y recuento  
...
+      ~
Falta una expresión después del operador unario '--'.
En línea: 9 Carácter: 6
+ 4) --simular imprime: conservados, a eliminar, conflictos y recuento  
...
+      ~~~~~~~
Token 'simular' inesperado en la expresión o la instrucción.
En línea: 11 Carácter: 2
+ 5) Avisa si telegramChatId de TCAE (-1006064500000) parece inválido ( 
...
+  ~
Token ')' inesperado en la expresión o la instrucción.
En línea: 11 Carácter: 90
+ ... e TCAE (-1006064500000) parece inválido (no llamar a Telegram; solo 
m ...
+                                                                  ~
Falta el paréntesis de cierre ')' en la expresión.
En línea: 11 Carácter: 130
+ ... no llamar a Telegram; solo marcar el patrón de ceros finales) y 
lísta ...
+                                                                 ~
Token ')' inesperado en la expresión o la instrucción.
En línea: 13 Carácter: 2
+ 6) En GroupsRepository (Dart): los grupos automáticos pasan a id dete 
...
+  ~
Token ')' inesperado en la expresión o la instrucción.
    + CategoryInfo          : ParserError: (:) [], ParentContainsErrorRec 
   ordException
    + FullyQualifiedErrorId : UnexpectedToken
 
PS C:\Programacion\GrupoDifusion\delegado_hub> 