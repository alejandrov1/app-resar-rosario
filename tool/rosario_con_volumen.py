"""Dibuja el rosario de Inicio y el ícono de la app, con volumen.

    python tool/rosario_con_volumen.py            escribe las imágenes de la app
    python tool/rosario_con_volumen.py --boceto   solo la lámina de .superpowers/evidencias/rosario-nuevo/

Cada pieza (cuenta, eslabón, cruz, medalla) es un relieve al que se le calcula la luz. Todo sale de fórmulas: no calca ni
incluye ninguna foto. Necesita numpy y Pillow.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parent.parent
LUZ = np.array([-.5, -.65, .78])
LUZ /= np.linalg.norm(LUZ)
MEDIA = LUZ + np.array([0, 0, 1])
MEDIA /= np.linalg.norm(MEDIA)


def color(hexa):
    return np.array([int(hexa[i:i + 2], 16) for i in (0, 2, 4)]) / 255


# sombra, medio, brillo, dureza del brillo, fuerza del brillo, luz que rebota desde abajo
MATERIALES = {
    'azul': (color('0A1C5C'), color('2C5FD6'), color('CFE0FF'), 70, 1.0, .55),
    'madera': (color('2B1108'), color('7E4220'), color('FFD9A8'), 22, .35, .25),
    'perla': (color('8A8099'), color('F6EFF3'), color('FFFFFF'), 50, .6, .30),
    'oro': (color('5A3206'), color('E0A22B'), color('FFF4C2'), 22, .95, .45),
    'plata': (color('5B5F70'), color('DDE0E8'), color('FFFFFF'), 26, .7, .35),
}


class Lienzo:
    """Color ya multiplicado por su opacidad, para juntar piezas y sombras sin orillas sucias."""

    def __init__(self, ancho, alto):
        self.ancho, self.alto = ancho, alto
        self.rgb = np.zeros((alto, ancho, 3))
        self.alfa = np.zeros((alto, ancho))

    def recuadro(self, x0, y0, x1, y1):
        """El pedazo del lienzo donde cae una pieza: solo ahí se calcula."""
        x0, y0 = max(0, int(x0)), max(0, int(y0))
        x1, y1 = min(self.ancho, int(x1) + 1), min(self.alto, int(y1) + 1)
        x, y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        return (slice(y0, y1), slice(x0, x1)), x, y

    def sombra(self, zona, cubierta, radio, fuerza=.38):
        mancha = Image.fromarray((cubierta * 255).astype('u1')).filter(ImageFilter.GaussianBlur(radio))
        baja, corre = int(radio * .9), int(radio * .6)
        mancha = np.pad(np.asarray(mancha) / 255, ((baja, 0), (corre, 0)))[:mancha.height, :mancha.width] * fuerza
        self.rgb[zona] *= (1 - mancha)[..., None]
        self.alfa[zona] += mancha * (1 - self.alfa[zona])

    def pieza(self, zona, altura, cubierta, material):
        gy, gx = np.gradient(altura)
        normal = np.dstack([-gx, -gy, np.ones_like(altura)])
        normal /= np.linalg.norm(normal, axis=2, keepdims=True)
        oscuro, medio, luz, dureza, fuerza, rebote = MATERIALES[material]
        directa = np.clip(normal @ LUZ, 0, 1)[..., None]
        brillo = np.clip(normal @ MEDIA, 0, 1)[..., None] ** dureza
        abajo = np.clip(normal @ np.array([.62, .68, .1]), 0, 1)[..., None] ** 2
        tono = oscuro + (medio - oscuro) * directa * 1.12 + luz * brillo * fuerza + medio * abajo * rebote
        if material == 'perla':  # el nácar cambia de rosa a azul según hacia dónde mira
            giro = normal[..., 0:1]
            tono += np.clip(giro, 0, 1) * np.array([-.05, -.01, .06]) + np.clip(-giro, 0, 1) * np.array([.05, -.02, 0])
        if material in ('oro', 'plata'):  # el metal refleja una franja oscura, el horizonte
            horizonte = np.exp(-((normal[..., 1:2] - .32) / .16) ** 2)
            tono *= 1 - .24 * horizonte
        tapa = cubierta[..., None]
        self.rgb[zona] = self.rgb[zona] * (1 - tapa) + np.clip(tono, 0, 1) * tapa
        self.alfa[zona] = self.alfa[zona] * (1 - cubierta) + cubierta

    def imagen(self, ancho, alto):
        # Se reduce con el color multiplicado y se divide al final: así la orilla no se oscurece.
        capas = [*np.moveaxis(self.rgb, 2, 0), self.alfa]
        chicas = [
            np.asarray(Image.fromarray(c.astype('f4')).resize((ancho, alto), Image.Resampling.BOX)) for c in capas
        ]
        alfa = np.clip(chicas[3], 0, 1)
        rgb = np.dstack(chicas[:3]) / np.maximum(alfa, 1e-4)[..., None]
        return Image.fromarray((np.dstack([np.clip(rgb, 0, 1), alfa]) * 255 + .5).astype('u1'))


def cuenta(l, centro, radio, material, angulo=0., largo=1.):
    m = radio * 2
    zona, x, y = l.recuadro(centro[0] - m, centro[1] - m, centro[0] + m, centro[1] + m)
    x, y = x - centro[0], y - centro[1]
    u = (x * np.cos(angulo) + y * np.sin(angulo)) / (radio * largo)
    v = (-x * np.sin(angulo) + y * np.cos(angulo)) / radio
    q = np.hypot(u, v)
    z = np.sqrt(np.clip(1 - q * q, 0, 1))
    altura = z * radio
    if material == 'oro':  # gajos labrados a lo largo, como en las cuentas de metal
        altura += np.cos(np.arctan2(v, z + 1e-6) * 9) * radio * .035 * np.clip(1 - np.abs(u) ** 3, 0, 1)
    if material == 'madera':
        altura += np.sin(v * 9 + np.sin(u * 3) * 1.5) * radio * .01
    cubierta = np.clip((1 - q) * radio, 0, 1)
    l.sombra(zona, cubierta, radio * .35)
    l.pieza(zona, altura, cubierta, material)
    if material == 'oro':
        return
    # Casquillos dorados por donde entra la cadena.
    for lado in (-1, 1):
        punta = (centro[0] + np.cos(angulo) * radio * largo * lado, centro[1] + np.sin(angulo) * radio * largo * lado)
        argolla(l, punta, radio * .2, radio * .17, angulo + np.pi / 2, 1.5)


def argolla(l, centro, radio, grueso, angulo=0., largo=1.):
    m = (radio * largo + grueso) * 1.5
    zona, x, y = l.recuadro(centro[0] - m, centro[1] - m, centro[0] + m, centro[1] + m)
    x, y = x - centro[0], y - centro[1]
    u = (x * np.cos(angulo) + y * np.sin(angulo)) / largo
    v = -x * np.sin(angulo) + y * np.cos(angulo)
    d = np.abs(np.hypot(u, v) - radio)
    l.pieza(zona, np.sqrt(np.clip(grueso ** 2 - d * d, 0, None)), np.clip(grueso - d + .5, 0, 1), 'oro')


def segmento(x, y, a, b, ra, rb):
    """Distancia a una barra redonda de [a] a [b] cuyo grueso cambia de [ra] a [rb], y su grueso en cada punto."""
    a, b = np.array(a), np.array(b)
    d = b - a
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / max(d @ d, 1e-9), 0, 1)
    return np.hypot(x - a[0] - d[0] * t, y - a[1] - d[1] * t), ra + (rb - ra) * t


def placa(l, zona, distancia, bisel, material):
    t = np.clip(-distancia / bisel, 0, 1)
    l.pieza(zona, np.sqrt(1 - (1 - t) ** 2) * bisel * .8, np.clip(.5 - distancia, 0, 1), material)


def figura(l, zona, x, y, barras, material, union):
    """Varias barras redondas fundidas en un solo cuerpo."""
    suma = np.zeros_like(x)
    borde = np.full_like(x, 1e9)
    for a, b, ra, rb in barras:
        d, r = segmento(x, y, a, b, ra, rb)
        suma += np.exp(np.sqrt(np.clip(r * r - d * d, 0, None)) / union) - 1
        borde = np.minimum(borde, d - r)
    cubierta = np.clip(.5 - borde, 0, 1)
    l.sombra(zona, cubierta, union * 2.2, .5)
    l.pieza(zona, np.log1p(suma) * union, cubierta, material)


TRAVESANO = -.12


def silueta_de_cruz(u, v, grueso, dentro=0.):
    """Distancia a la orilla de una cruz de alto 1 con puntas de trébol, metida [dentro]."""
    ancho, brazo = .058 * grueso, .285

    def caja(cx, cy, w, h):
        return np.maximum(np.abs(u - cx) - w, np.abs(v - cy) - h)

    s = np.minimum(caja(0, 0, ancho - dentro, .41), caja(0, TRAVESANO, brazo, ancho - dentro))
    for px, py, dx, dy in ((0, -.41, 0, -1), (0, .41, 0, 1), (-brazo, TRAVESANO, -1, 0), (brazo, TRAVESANO, 1, 0)):
        for ex, ey in ((dx * .045, dy * .045), (dy * .05, dx * .05), (-dy * .05, -dx * .05)):
            s = np.minimum(s, np.hypot(u - px - ex * grueso, v - py - ey * grueso) - (.042 * grueso - dentro))
    return s


def crucifijo(l, centro, alto, angulo=0., grueso=1.):
    """Cruz de madera con orilla dorada y puntas de trébol; Cristo en relieve, sin rasgos en la cara."""
    m = alto * .66
    zona, x, y = l.recuadro(centro[0] - m, centro[1] - m, centro[0] + m, centro[1] + m)
    x, y = x - centro[0], y - centro[1]
    u = (x * np.cos(angulo) + y * np.sin(angulo)) / alto
    v = (-x * np.sin(angulo) + y * np.cos(angulo)) / alto
    fuera = silueta_de_cruz(u, v, grueso) * alto
    l.sombra(zona, np.clip(.5 - fuera, 0, 1), alto * .03)
    placa(l, zona, fuera, alto * .02, 'oro')
    dentro = silueta_de_cruz(u, v, grueso, .02) * alto
    veta = np.sin(u * 210 + np.sin(v * 16) * 2.2) * alto * .0006
    t = np.clip(-dentro / (alto * .01), 0, 1)
    l.pieza(zona, np.sqrt(1 - (1 - t) ** 2) * alto * .004 + veta, np.clip(.5 - dentro, 0, 1), 'madera')

    # Resplandor detrás de la cabeza y letrero.
    d = np.abs(np.hypot(u, v - TRAVESANO) - .088) * alto
    g = alto * .008
    l.pieza(zona, np.sqrt(np.clip(g * g - d * d, 0, None)), np.clip(g - d + .5, 0, 1), 'oro')
    placa(l, zona, np.maximum(np.abs(u) - .043, np.abs(v + .305) - .021) * alto, alto * .009, 'plata')

    cuerpo = [
        ((-.255, -.165), (-.150, -.128), .012, .016), ((-.150, -.128), (-.048, -.088), .016, .022),
        ((.255, -.165), (.150, -.128), .012, .016), ((.150, -.128), (.048, -.088), .016, .022),
        ((-.264, -.170), (-.252, -.164), .015, .014), ((.264, -.170), (.252, -.164), .015, .014),
        ((-.030, -.078), (-.014, .010), .029, .022), ((.030, -.078), (.018, .010), .029, .022),
        ((.002, .010), (.004, .060), .034, .037),
        ((.010, -.095), (.018, -.125), .017, .017),
    ]
    piernas = [
        ((-.016, .090), (.006, .185), .026, .020), ((.022, .090), (.032, .185), .026, .020),
        ((.006, .185), (.004, .290), .019, .012), ((.032, .185), (.012, .290), .019, .012),
        ((.004, .290), (.007, .322), .014, .012),
    ]
    pano = [((-.030, .052), (.034, .056), .021, .023), ((-.020, .078), (.024, .086), .024, .024),
            ((.040, .055), (.052, .118), .014, .008)]
    cabeza = [((.020, -.168), (.030, -.142), .036, .029)]
    pelo = [((-.006, -.176), (-.010, -.118), .016, .010), ((.004, -.196), (.040, -.194), .018, .016),
            ((.054, -.176), (.054, -.128), .012, .009)]
    corona = [((-.012, -.186), (.018, -.180), .006, .006), ((.018, -.180), (.053, -.187), .006, .006)]
    for barras, material in ((piernas, 'plata'), (cuerpo, 'plata'), (pano, 'oro'), (cabeza, 'plata'),
                             (pelo, 'madera'), (corona, 'oro')):
        figura(l, zona, u * alto, v * alto,
               [(np.array(a) * alto, np.array(b) * alto, ra * alto, rb * alto) for a, b, ra, rb in barras],
               material, alto * .004)


def medalla(l, centro, radio):
    m = radio * 2
    zona, x, y = l.recuadro(centro[0] - m, centro[1] - m, centro[0] + m, centro[1] + m)
    x, y = (x - centro[0]) / radio, (y - centro[1]) / radio
    ovalo = (np.hypot(x / .82, y) - 1) * radio * .9
    l.sombra(zona, np.clip(.5 - ovalo, 0, 1), radio * .2)
    placa(l, zona, ovalo, radio * .16, 'oro')
    giro = np.arctan2(y, x / .82)
    perlado = np.hypot((np.hypot(x / .82, y) - .84) * 1.1, np.sin(giro * 14) * .07) - .055
    placa(l, zona, perlado * radio, radio * .05, 'oro')
    placa(l, zona, (np.hypot(x / .82, y) - .7) * radio * .9, radio * .07, 'azul')
    # La M de María con la cruz encima.
    trazos = [((-.31, .44), (-.25, -.06)), ((-.25, -.06), (0, .34)), ((0, .34), (.25, -.06)), ((.25, -.06), (.31, .44)),
              ((0, -.58), (0, -.14)), ((-.15, -.42), (.15, -.42))]
    figura(l, zona, x * radio, y * radio,
           [(np.array(a) * radio, np.array(b) * radio, radio * .06, radio * .06) for a, b in trazos], 'oro',
           radio * .015)


def curva(*tramos, puntos=600):
    t = np.linspace(0, 1, puntos)[:, None]
    partes = []
    for tramo in tramos:
        a, b, c, d = (np.array(p, float) for p in tramo)
        partes.append((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d)
    return np.vstack(partes)


def ensartar(l, camino, piezas, inicio, fin, eslabon, huecos=None):
    """Reparte las cuentas a lo largo de [camino] y llena de eslabones lo que queda entre ellas.

    [piezas]: (radio, material). [huecos]: cuánto le toca a cada espacio; sin él, todos iguales."""
    pasos = np.hypot(*np.diff(camino, axis=0).T)
    avance = np.r_[0, np.cumsum(pasos)]
    huecos = np.array(huecos or [1.] * (len(piezas) + 1))
    libre = avance[-1] - inicio - fin - 2 * sum(r for r, _ in piezas)
    assert libre > 0, 'las cuentas no caben'
    huecos = huecos / huecos.sum() * libre

    def punto(s):
        i = np.clip(np.searchsorted(avance, s), 3, len(camino) - 4)
        d = camino[i + 3] - camino[i - 3]
        return np.array([np.interp(s, avance, camino[:, 0]), np.interp(s, avance, camino[:, 1])]), np.arctan2(d[1], d[0])

    x = inicio
    lugares = []
    for i, hueco in enumerate(huecos):
        n = max(1, round(hueco / (eslabon * 3)))
        for k in range(n):
            c, a = punto(x + hueco * (k + .5) / n)
            largo = hueco / n / 2 + eslabon * .45
            argolla(l, c, eslabon * .62, eslabon * .3, a, max(1, (largo - eslabon * .3) / (eslabon * .62)))
        x += hueco
        if i < len(piezas):
            lugares.append((*punto(x + piezas[i][0]), *piezas[i]))
            x += 2 * piezas[i][0]
    for c, a, r, material in lugares:
        cuenta(l, c, r, material, a)


def rosario_de_inicio(material, ancho=1500, muestras=2):
    """El rosario completo, en un diseño de 300 × 210: 53 cuentas chicas y 6 grandes."""
    e = ancho / 300 * muestras
    l = Lienzo(int(300 * e), int(210 * e))

    def p(*puntos):
        return [(x * e, y * e) for x, y in puntos]

    centro_medalla = (150, 189)
    vuelta = curva(p(centro_medalla, (62, 189), (12, 152), (12, 100)), p((12, 100), (12, 46), (68, 12), (150, 12)),
                   p((150, 12), (232, 12), (288, 46), (288, 100)), p((288, 100), (288, 152), (238, 189), centro_medalla))
    chica, grande = (5.4 * e, material), (7.4 * e, 'oro')
    ensartar(l, vuelta, [c for i in range(5) for c in ([grande] if i else []) + [chica] * 10], 11 * e, 11 * e, 1.5 * e)

    # La cruz se inclina y su argolla recibe el final de la cadena.
    alto, angulo, centro = 122, -.26, np.array([176, 103])
    arriba = centro + np.array([np.sin(-angulo) * -1, -np.cos(angulo)]) * alto * .525
    caida = curva(p(centro_medalla, (138, 158), (74, 158), (62, 112)),
                  p((62, 112), (52, 68), (100, 24), tuple(arriba)))
    ensartar(l, caida, [grande, chica, chica, chica, grande], 15 * e, 2 * e, 1.5 * e, huecos=[2, 2.4, 1, 1, 2.4, 2.4])
    argolla(l, arriba * e, 3.2 * e, 1.1 * e)
    crucifijo(l, centro * e, alto * e, angulo)
    medalla(l, np.array(centro_medalla) * e, 15 * e)
    return l.imagen(ancho, int(ancho * .7))


AZUL_CLARO, AZUL_OSCURO = color('2F55CF'), color('0A1645')


def fondo_del_icono(lado):
    x, y = np.meshgrid((np.arange(lado) + .5) / lado, (np.arange(lado) + .5) / lado)
    d = np.clip(np.hypot(x - .42, y - .36) / .85, 0, 1)[..., None] ** .9
    rgb = AZUL_CLARO * (1 - d) + AZUL_OSCURO * d
    return Image.fromarray((rgb * 255 + .5).astype('u1'))


def rosario_del_icono(lado, radio, material='perla', muestras=2):
    """La cruz dentro de una vuelta de 20 cuentas. [radio]: lo que ocupa desde el centro, sin la sombra, de 0 a .5."""
    n = lado * muestras
    r = n * radio
    grande, chica = r * .145, r * .112
    vuelta = r - grande
    l = Lienzo(n, n)
    angulos = 2 * np.pi * np.arange(20) / 20 - np.pi / 2
    for a in angulos + np.pi / 20:
        argolla(l, (n / 2 + vuelta * np.cos(a), n / 2 + vuelta * np.sin(a)), r * .022, r * .014, a + np.pi / 2, 1.8)
    for i, a in enumerate(angulos):
        cuenta(l, (n / 2 + vuelta * np.cos(a), n / 2 + vuelta * np.sin(a)), grande if i % 5 == 0 else chica,
               'oro' if i % 5 == 0 else material, a + np.pi / 2)
    crucifijo(l, (n / 2, n / 2), r * 1.2, 0, 1.25)
    return l.imagen(lado, lado)


def icono_completo(lado=1024, material='perla'):
    fondo = fondo_del_icono(lado).convert('RGBA')
    fondo.alpha_composite(rosario_del_icono(lado, .42, material))
    return fondo.convert('RGB')


def capa_de_enfrente(lado=1024):
    """El dibujo solo. Nada, ni la sombra, sale del círculo que Android siempre deja ver (66 de 108)."""
    dibujo = np.asarray(rosario_del_icono(lado, .29)).copy()
    x, y = np.meshgrid(np.arange(lado) + .5 - lado / 2, np.arange(lado) + .5 - lado / 2)
    dibujo[..., 3] = (dibujo[..., 3] * np.clip((.303 - np.hypot(x, y) / lado) / .012, 0, 1)).astype('u1')
    dibujo[dibujo[..., 3] == 0] = 0
    return Image.fromarray(dibujo)


def monocromo(lado=1024, radio=.29):
    """La silueta plana y blanca, para los íconos con tema de Android."""
    x, y = np.meshgrid(np.arange(lado) + .5 - lado / 2, np.arange(lado) + .5 - lado / 2)
    r = lado * radio
    grande = r * .15
    orilla = silueta_de_cruz(x / (r * 1.2), y / (r * 1.2), 1.25) * r * 1.2
    for i in range(20):
        a = 2 * np.pi * i / 20 - np.pi / 2
        centro = (r - grande) * np.cos(a), (r - grande) * np.sin(a)
        orilla = np.minimum(orilla, np.hypot(x - centro[0], y - centro[1]) - (grande if i % 5 == 0 else r * .108))
    capa = np.full((lado, lado, 4), 255, 'u1')
    capa[..., 3] = np.clip(.5 - orilla, 0, 1) * 255
    capa[capa[..., 3] == 0] = 0
    return Image.fromarray(capa)


def imagenes_de_la_app():
    with ProcessPoolExecutor(4) as grupo:
        perla, azul = (grupo.submit(rosario_de_inicio, material) for material in ('perla', 'azul'))
        completo, frente = grupo.submit(icono_completo), grupo.submit(capa_de_enfrente)
        perla, azul, completo, frente = perla.result(), azul.result(), completo.result(), frente.result()
    (RAIZ / 'assets/images').mkdir(exist_ok=True)
    perla.save(RAIZ / 'assets/images/rosario-oscuro.webp', quality=90, method=6)
    azul.save(RAIZ / 'assets/images/rosario-claro.webp', quality=90, method=6)
    completo.save(RAIZ / 'tool/icono/completo.png', optimize=True)
    frente.save(RAIZ / 'tool/icono/frente.png', optimize=True)
    monocromo().save(RAIZ / 'tool/icono/monocromo.png', optimize=True)
    fondo_del_icono(1024).save(RAIZ / 'tool/icono/fondo.png', optimize=True)
    for ruta, lado in (('android/app/src/main/ic_launcher-playstore.png', 512), ('assets/icons/icono-rosario.png', 192)):
        completo.resize((lado, lado), Image.Resampling.LANCZOS).save(RAIZ / ruta, optimize=True)


def lamina(destino):
    destino.mkdir(parents=True, exist_ok=True)
    hoja = Image.new('RGB', (1720, 1180), (118, 118, 118))
    with ProcessPoolExecutor(4) as grupo:
        inicios = [grupo.submit(rosario_de_inicio, material) for material in ('perla', 'azul')]
        completo, frente = grupo.submit(icono_completo), grupo.submit(capa_de_enfrente)
        inicios, icono, frente = [t.result() for t in inicios], completo.result(), frente.result()
    for i, (material, fondo) in enumerate((('perla', (14, 25, 60)), ('azul', (228, 236, 252)))):
        dibujo = inicios[i]
        dibujo.save(destino / f'arte-inicio-{material}.png')
        caja = Image.new('RGBA', (1140, 580), (*fondo, 255))
        caja.alpha_composite(dibujo.resize((800, 560), Image.Resampling.LANCZOS), (10, 10))
        caja.alpha_composite(dibujo.resize((312, 218), Image.Resampling.LANCZOS), (820, 180))
        hoja.paste(caja.convert('RGB'), (0, i * 590))
    icono.save(destino / 'arte-icono.png')
    for fila, forma in enumerate(('cuadro', 'circulo')):
        mascara = Image.new('L', (1024, 1024))
        trazo = ImageDraw.Draw(mascara)
        if forma == 'cuadro':
            trazo.rounded_rectangle((0, 0, 1023, 1023), 230, fill=255)
        else:
            trazo.ellipse((0, 0, 1023, 1023), fill=255)
        vista = icono.convert('RGBA')
        if forma == 'circulo':  # así lo arma Android: la capa de enfrente y el fondo, y enseña el centro (72 de 108)
            vista = fondo_del_icono(1024).convert('RGBA')
            vista.alpha_composite(frente)
            vista = vista.crop((171, 171, 853, 853)).resize((1024, 1024), Image.Resampling.LANCZOS)
        vista.putalpha(mascara)
        for lado, x, y in ((400, 1160, 10), (96, 1580, 20), (72, 1592, 140), (48, 1604, 236)):
            chico = vista.resize((lado, lado), Image.Resampling.LANCZOS)
            hoja.paste(chico, (x, fila * 590 + y), chico)
    tema = Image.new('RGBA', (150, 150), (205, 220, 255, 255))
    silueta = monocromo().crop((171, 171, 853, 853)).resize((150, 150), Image.Resampling.LANCZOS)
    tema.paste((28, 52, 120, 255), (0, 0), silueta.getchannel('A'))
    hoja.paste(tema.convert('RGB'), (1180, 425))
    hoja.save(destino / 'arte.png')


if __name__ == '__main__':
    if '--boceto' in sys.argv[1:]:
        lamina(RAIZ / '.superpowers/evidencias/rosario-nuevo')
    else:
        imagenes_de_la_app()
