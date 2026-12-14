Crónicas de Albor - versión 2.5D real (mundo 3D + sprites 2D)
1. Descomprime esta carpeta.
2. Abre Godot 4.x -> Importar -> elige project.godot.
3. F5 para jugar. (La primera vez Godot importa las imágenes: tarda unos segundos.)
Controles: WASD mover, J / clic izq. atacar, Q / clic der. especial, R poción,
E hablar, I inventario, K habilidades, Esc pausa, F6 guardar, F7 cargar, F9 borrar partida.

Cómo funciona el 2.5D:
- El mundo es una escena 3D (Node3D): suelo, muros de piedra con volumen, agua, luces y sombras.
- Cámara en perspectiva inclinada (core/cam_rig.gd). Sus valores se cambian en core/w.gd:
  PITCH (inclinación), FOV, DIST (distancia), STRETCH (estiramiento de sprites).
- Personajes, enemigos, árboles, casas y objetos siguen siendo dibujos 2D (Sprite3D) que miran a
  la cámara y se mantienen verticales (core/sheet_anim.gd, world/prop25d.gd).
- Las antorchas son luces 3D reales; la zona cambia la luz ambiente y el sol (world/atmosphere.gd).
- Los números del juego (velocidad, alcance...) siguen en "píxeles de diseño"; core/w.gd los
  convierte a metros (1 px = 1/32 m). Las partidas guardadas antiguas siguen funcionando.
- Efectos visuales (Opciones): sombras, post-proceso (desenfoque tilt-shift, bloom, color, viñeta).
Arte: tools/make_art.py (Python + Pillow + numpy + scipy) regenera todo.
Prompts para generar el arte final con ChatGPT: docs/PROMPTS_ARTE_CHATGPT.md

Fase 9 - contenido de la demo:
- Segunda misión "Espectros de la mazmorra" (quests/quest_data.gd): la da la Capitana Brisa, junto a la puerta
  de la mazmorra, y solo se abre al terminar la misión del aldeano. Pide 4 espectros; premia con cota de cuero,
  3 pociones, XP y 1 punto de habilidad.
- Los enemigos tienen un "kind" (goblin / wraith / guardian) para que las misiones cuenten tipos concretos.
- Para añadir más misiones y NPC: una entrada nueva en QuestData.QUESTS (con su "dialogo") y un Npc nuevo en
  _spawn_npcs() de world/overworld.gd.

Interfaz "Arcano" (estilo de fantasía con marcos dorados y paneles azul verdoso):
- Todo el aspecto sale de ui/arcane_theme.tres (tema del proyecto) + el arte de assets/ui/.
- Para cambiar colores/formas: edita ui/ui_theme.gd o tools/art/art_ui.py y regenera:
    python3 tools/art/art_ui.py
    godot --headless --path . -s tools/make_theme.gd
- Menú principal con llamas azules y estrellas, pausa/opciones/inventario/habilidades con título en cresta
  dorada, HUD con medallón de nivel y barras enmarcadas, diálogos con panel ornamentado.
- La fuente de los títulos (assets/fonts/title.ttf) es DejaVu Serif Bold; puedes cambiarla por otra.

Iluminación y animaciones (mejoras):
- Ciclo de día y noche en el pueblo y el bosque (world/atmosphere.gd): amanecer, mediodía, atardecer y noche
  con luz y sol que se mueven. Dura 7 minutos (DAY_LENGTH). De noche se enciende la linterna del jugador
  y salen luciérnagas. La mazmorra y la cámara del jefe mantienen su luz fija.
- Niebla por zona (más densa en la mazmorra), sombras de nubes que cruzan el suelo y sombras suaves bajo
  árboles, casas, rocas y antorchas. Las antorchas tienen halo y llama más viva.
- Destellos de luz al golpear, al recibir daño, al morir un enemigo y al subir de nivel (con anillo de energía).
- Animaciones: tajo en media luna, estocada al atacar, aplastamiento al recibir un golpe, polvo al caminar,
  enemigos que se desvanecen al morir, NPC que se giran hacia ti y "E" que flota, objetos con halo pulsante
  y cámara que se adelanta hacia donde caminas.
- Arte nuevo: assets/fx/slash.png y ring.png (tools/art/art_fx.py).


=== MULTIJUGADOR COOPERATIVO (hasta 4 jugadores) ===
Menú principal > "Multijugador".
- Anfitrión: "Crear sala". Se muestra su IP y el puerto UDP 7777 arriba a la derecha.
- Invitados: escriben la IP del anfitrión y pulsan "Unirse a la sala".
- En la misma red (Wi-Fi/LAN) basta con la IP local. Por Internet: reenvía el puerto UDP 7777 en el router,
  o usa una VPN de juegos (Radmin VPN, ZeroTier, Hamachi) y pon la IP de esa VPN.
- Cada jugador conserva su propio personaje, inventario, misiones y partida guardada.
- Los enemigos y el jefe los simula el anfitrión; todos ven lo mismo, todos ganan XP/misión por cada baja
  y cada uno recibe su propio botín.
- Si caes, reapareces en el pueblo a los 3 s. Si el anfitrión sale, los invitados vuelven al menú.
- El mundo no se pausa en línea: abrir inventario/menús solo te bloquea a ti.
- No funciona en exportación Web (ENet usa UDP). Código: core/net.gd (autoload "Net"), ui/net_hud.gd.


=== EDITOR DE SPRITES (app complementaria) ===
Carpeta: tools/sprite_studio/
- Windows: doble clic en Abrir_Editor_de_Sprites.bat  (necesita Python 3 instalado)
- Linux/Mac: ./abrir_editor_de_sprites.sh
Se abre en tu navegador. Elige un sprite, arrastra tu imagen y pulsa "Guardar en el juego".
- Ajusta solo la imagen al tamaño exacto que usa el juego (el tamaño del PNG define cuánto se ve en pantalla).
- Hojas de personajes: 4 columnas x 3 filas (abajo, arriba, lado). Incluye vista de animación y plantilla con guías.
- Opciones: mantener proporción / estirar / recortar, pixel-art nítido o suavizado, quitar fondo de color.
- Arrastra varias imágenes con nombre de sprite (hero.png, goblin.png...) para reemplazarlas de golpe.
- Cada cambio guarda copia en tools/sprite_studio/backups/ y puedes restaurar cualquier versión (o el original).
- Después, vuelve a Godot (reimporta solo) y pulsa F5.
