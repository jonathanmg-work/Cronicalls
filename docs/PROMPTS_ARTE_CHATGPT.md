# Prompts de arte para ChatGPT (Crónicas de Albor)

Cómo usar este documento: en ChatGPT (generación de imágenes) pega SIEMPRE primero el **Bloque de estilo**, luego el prompt del asset. Las medidas de abajo son las que el juego espera. Si generas más grande, redúcelo con suavizado (Lanczos/bicúbico), no con "vecino más cercano": el juego usa filtro lineal.

## 0. Reglas de oro (léelas primero)

1. **Consistencia**: genera primero el personaje héroe, y para todo lo demás adjunta esa imagen como referencia ("mantén exactamente el mismo estilo, grosor de contorno y paleta que la imagen adjunta").
2. **Fondo transparente**: ChatGPT no siempre entrega PNG transparente. Pide "fondo de color sólido #00FF00 (verde croma), sin sombras en el fondo" y luego quítalo con remove.bg, Photopea o GIMP ("color a alfa").
3. **Una cosa por imagen**. Las hojas de animación (cuadrículas) las hace mal; es más fiable pedir cada pose por separado y montarlas tú (o pídemelo y yo las monto en la hoja 4x3).
4. **Sombra**: pide los sprites SIN sombra en el suelo; el juego ya las genera.
5. **Tamaños finales del juego** (ya conectados; solo sustituye el archivo con el mismo nombre):

| Archivo | Tamaño | Notas |
|---|---|---|
| assets/sprites/hero.png (y villager, goblin, wraith) | 256x192 | hoja 4 columnas x 3 filas, cuadros de 64x64 |
| assets/sprites/guardian.png | 512x384 | igual, cuadros de 128x128 |
| assets/props/tree_0/1.png | 124x156 | |
| assets/props/bush_0/1/2.png | 88x68 | |
| assets/props/rock_0/1/2.png | 80x60 | |
| assets/props/house.png | 288x252 | |
| assets/props/torch.png | 56x88 | |
| assets/fx/flame.png | 40x56 | |
| assets/sprites/items/*.png | 64x64 | 6 iconos |
| assets/ui/badge.png, heart.png | 96x112 / 64x60 | |
| assets/world/ground.png | 4046x1886 | ver sección 4 |

Filas de las hojas de personaje: fila 1 = mirando hacia abajo (de frente), fila 2 = de espaldas, fila 3 = de perfil mirando a la derecha. Columnas = 4 cuadros de caminar (el cuadro 1 sirve de reposo).

---

## 1. Bloque de estilo (pegar siempre al inicio)

```
Estilo visual: ilustración 2D de videojuego de fantasía medieval, "chibi" (cabeza grande, cuerpo pequeño, proporción 1:2), colores vivos y saturados, contornos oscuros gruesos y limpios de grosor uniforme, sombreado cel-shading suave de 2-3 tonos con luz desde arriba a la izquierda, formas redondeadas y simpáticas, acabado pintado a mano digital estilo juego móvil/indie de aventura con vista cenital inclinada (3/4 top-down, 2.5D). Sin texto, sin marcas de agua, sin sombra en el suelo. Fondo de color sólido #00FF00 para recortar.
Paleta: verdes cálidos, tierra amarilla, azules turquesa, rojos y dorados cálidos; sombras en violeta o azul oscuro (nunca negro puro).
```

---

## 2. Personajes (vista 3/4 top-down, chibi)

### 2.1 Héroe (hazlo primero: es la referencia de todo)
```
[Bloque de estilo] Personaje jugable: joven aventurero chibi, pelo castaño con flequillo, ojos grandes oscuros con brillo, mejillas rosadas, túnica azul con cinturón dorado, bufanda roja, botas marrones, espada corta al cinto. Una sola figura de cuerpo entero, de frente, pose de reposo, centrada, ocupando el 85% del alto de la imagen, fondo #00FF00. 1024x1024.
```
Luego pide, adjuntando esa imagen: "el mismo personaje de espaldas", "el mismo personaje de perfil mirando a la derecha", y para cada vista "con la pierna izquierda adelantada / reposo / pierna derecha adelantada / reposo" (4 poses de caminar). Total: 12 imágenes -> hoja 4x3.

### 2.2 Aldeano (NPC que da la misión)
```
[Bloque de estilo] Aldeano anciano chibi, sombrero de paja con cinta roja, barba y pelo blancos, ropa verde y marrón sencilla, bastón de madera, expresión amable. Cuerpo entero, de frente, reposo, fondo #00FF00.
```
(Con él basta: reposo de frente, espaldas y perfil; el juego solo lo anima en reposo.)

### 2.3 Goblin del bosque (enemigo básico)
```
[Bloque de estilo] Goblin chibi travieso, piel verde brillante, orejas largas puntiagudas, ojos rojos, dos colmillos pequeños, taparrabos marrón de cuero, garrote de madera. Cuerpo entero de frente, pose de ataque amenazante pero simpática, fondo #00FF00.
```
Vistas: frente, espaldas, perfil derecho; 4 poses de caminar cada una.

### 2.4 Espectro de la mazmorra (enemigo fuerte)
```
[Bloque de estilo] Espectro encapuchado chibi flotante, túnica morada con bajo desgarrado y ondulado (sin piernas), capucha profunda con cara negra y dos ojos amarillos brillantes, manos pálidas lavanda asomando por las mangas, aura mágica tenue. Cuerpo entero, de frente, fondo #00FF00.
```

### 2.5 El Guardián (jefe)
```
[Bloque de estilo] Jefe final: Guardián de la mazmorra, golem-caballero chibi imponente (el doble de grande que el héroe), armadura de piedra gris azulada con grietas que brillan en rojo-naranja, casco con dos cuernos de marfil, hombreras enormes, ojos rojos incandescentes, puños de piedra. Cuerpo entero de frente, pose amenazante, fondo #00FF00. 1024x1024.
```
Vistas: frente, espaldas, perfil; 4 poses de caminar pesado.

---

## 3. Props del mundo (vista 3/4 top-down)

Cada uno: "un solo objeto, centrado, fondo #00FF00, base del objeto apoyada en la parte inferior de la imagen, sin sombra".

- **Árbol A (flores)**: `[Bloque] Árbol redondeado frondoso con copa en nubes de hojas verde claro, flores rosas pequeñas, tronco marrón grueso con raíces visibles. Altura total 1.3 veces su ancho.`
- **Árbol B (bosque oscuro)**: `[Bloque] Árbol grande de copa densa verde azulada oscura con reflejos de luz en la parte superior izquierda, tronco marrón.`
- **Arbustos (x3)**: `[Bloque] Arbusto redondeado bajo, masa de hojas verdes con pinceladas oscuras. Variante 1 verde medio; variante 2 verde oscuro; variante 3 con florecitas blancas, amarillas y rosas.`
- **Rocas (x3)**: `[Bloque] Roca irregular gris azulada con cara superior clara, lateral oscuro y musgo verde arriba; variantes: grande, mediana, pequeña.`
- **Casa del pueblo**: `[Bloque] Casita de pueblo de cuento vista de frente en 3/4: base de piedra, paredes de yeso crema con vigas de madera, tejado de tejas rojo-naranja, chimenea de piedra, puerta redonda de madera con picaporte dorado, dos ventanas con luz cálida y maceteros con flores. Ancho 1.15 veces su alto.`
- **Brasero / antorcha**: `[Bloque] Brasero de piedra gris morada sobre pedestal, cuenco superior vacío (sin fuego, el fuego lo añade el juego).`
- **Llama**: `[Bloque] Llama de fuego estilizada de tres capas (naranja, amarillo, blanco), forma de gota, centrada, fondo transparente o negro puro.`

### Iconos de objetos (64x64, uno por imagen, de frente, ligera sombra interna)
`[Bloque] Icono de inventario: ` + uno de: poción de vida (frasco redondo con líquido rojo, corcho) / espada oxidada marrón / espada de acero brillante con empuñadura dorada / hacha doble de cristal morado con mango de madera / cota de cuero marrón con correa y hebilla dorada / par de botas turquesa con alas pequeñas.

---

## 4. Terreno del mundo (lo más importante para el 2.5D)

ChatGPT no puede producir un mapa de 4046x1886 coherente de una vez. La ruta recomendada es **texturas repetibles + decoraciones sueltas**, y yo las ensamblo en el mapa (o las pasas a TileMap).

### 4.1 Texturas repetibles (1024x1024, SIN fondo verde: llenan toda la imagen)
Añade a cada una: "textura perfectamente repetible (seamless tile), vista cenital, sin objetos destacados, sin perspectiva".
- **Hierba del pueblo**: `[Bloque] Hierba luminosa verde amarillenta pintada a mano, manchas más claras y oscuras suaves, pequeñas briznas dibujadas con trazos cortos, algunas florecitas minúsculas.`
- **Hierba del bosque**: `[Bloque] Hierba verde profunda y fresca con manchas oscuras de sombra de hojas, briznas en trazos cortos.`
- **Camino de tierra**: `[Bloque] Tierra amarilla cálida con motas marrones y pequeñas piedrecitas, aspecto pintado.` Y aparte, "el mismo camino con borde": una tira horizontal de camino sobre hierba con **borde discontinuo oscuro** (trazo a rayas) a ambos lados.
- **Losas de mazmorra**: `[Bloque] Suelo de losas de piedra violeta grisácea irregulares, juntas oscuras, grietas finas y algo de musgo.`
- **Suelo del jefe**: `[Bloque] Losas de piedra rojo vino oscuro con grietas.`
- **Agua**: `[Bloque] Agua turquesa de lago, plana, con brillos suaves claros y ondas sutiles; versión "orilla": borde de arena clara con espuma blanca y contorno verde azulado oscuro.`
- **Muro de piedra**: `[Bloque] Muro de ladrillos de piedra gris visto desde arriba en 3/4, parte superior clara, ladrillos escalonados.`

### 4.2 Elementos sueltos (fondo #00FF00)
Plaza adoquinada circular (vista cenital), alfombra roja con bordes dorados (tira horizontal), círculo de runas mágicas anaranjadas brillantes (vista cenital, 1024x1024, sobre fondo negro puro para usarlo con brillo aditivo), flores sueltas (blancas, amarillas, rosas, violetas), nenúfares con flor rosa, pilares/columnas de puerta de piedra.

### 4.3 Mapa completo (opcional, solo como boceto)
`[Bloque] Mapa cenital de un reino de fantasía horizontal 2:1: a la izquierda un pueblo con dos casas y plaza, un camino de tierra serpenteante hacia la derecha atravesando un bosque con un lago, una puerta de piedra, un pasillo de mazmorra y una cámara roja con círculo de runas.` Úsalo solo de referencia para que yo lo reproduzca.

---

## 5. Interfaz

Cada icono: 1:1, fondo #00FF00, contorno grueso.
- **Insignia de nivel**: escudo azul con borde dorado y brillo superior (sin número; lo pone el juego).
- **Corazón**, **bolsa/mochila de cuero**, **pergamino de habilidades**, **engranaje de pausa**, **espada** (ataque), **poción**.
- **Marco de barra de vida**: `[Bloque] Barra horizontal ornamentada con marco dorado y fondo oscuro, extremos redondeados, vacía.`
- **Pantalla de título**: `[Bloque] Ilustración horizontal 16:9 para pantalla de título: el héroe chibi con espada frente a un castillo lejano en una colina, bosque, nubes, luz dorada de atardecer. Deja el tercio superior libre para el logotipo.`
- **Logotipo "Crónicas de Albor"**: `[Bloque] Logotipo del juego con el texto "Crónicas de Albor" en letras gruesas de fantasía color dorado con contorno marrón oscuro y brillo, pequeña espada cruzada detrás.`

## 6. Efectos

- **Nubes (x3)**: `Nube de niebla blanca suave esponjosa, bordes difuminados, sobre fondo negro puro, estilo pintado.`
- **Destello de golpe**: `Destello de impacto amarillo y blanco en forma de estrella irregular con chispas, sobre fondo negro puro.`
- **Tajo de espada**: `Arco de corte de espada blanco con borde amarillo, estilizado, fondo negro puro.`
- **Partículas**: `Esfera de luz suave difuminada` (ya la genera el juego como glow.png).

---

## 7. Orden recomendado

1. Héroe (frente) y aprobar el estilo.  2. Resto de poses del héroe.  3. Goblin, espectro, Guardián, aldeano.  4. Árboles, arbustos, rocas, casa, brasero.  5. Texturas de terreno.  6. Interfaz e iconos.  7. Título y logo.

Cuando tengas imágenes, pásamelas y yo: las recorto, las monto en hojas 4x3, las ajusto al tamaño del juego, genero el terreno final y las conecto.
