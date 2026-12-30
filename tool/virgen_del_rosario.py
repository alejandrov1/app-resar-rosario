"""Dibuja la Virgen del rosario: la imagen de Inicio y el ícono de la app. Cada pieza es SVG hecho desde cero, con
contornos y sombras de caricatura; Chrome lo convierte en imagen.

    python tool/virgen_del_rosario.py
    dart run flutter_launcher_icons

Necesita Google Chrome y Pillow. Tarda unos 10 segundos.
"""
import bisect
import math
import subprocess
import tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
ANCHO, ALTO = 310, 216
TINTA_ORO = '#6B3A05'

# Colores de las cuentas chicas y del esmalte de la cruz.
CLARO = dict(tinta='#0B1F5C', base='#2F6BF0', sombra='#163A9E', luz='#8FB8FF', brillo='#FFF', rebote='#7FB0FF')
OSCURO = dict(tinta='#0A1A4A', base='#7DB2FF', sombra='#3D74DB', luz='#CFE3FF', brillo='#FFF', rebote='#DCEBFF')
PERLA = dict(tinta='#2A2A66', base='#EEF0FF', sombra='#A9B0E6', luz='#FFF', brillo='#FFF', rebote='#FFF')
DECENAS = 'g'.join(['c' * 10] * 5)


def usa(i, x, y, e=1.0, g=0.0, extra=''):
    return f'<use href="#{i}" transform="translate({x:.2f},{y:.2f}) rotate({g:.1f}) scale({e})" {extra}/>'


def rosa(nombre, tinta, luz, medio, sombra):
    s = [f'<g id="{nombre}" stroke="{tinta}" stroke-width=".085" stroke-linejoin="round">']
    for vuelta, (n, d, r, giro, color) in enumerate(((5, .56, .5, -90, sombra), (5, .38, .43, -54, medio), (4, .22, .34, -80, luz))):
        for i in range(n):
            a = math.radians(giro + 360 / n * i)
            x, y = d * math.cos(a), d * math.sin(a)
            s.append(f'<circle cx="{x:.3f}" cy="{y:.3f}" r="{r}" fill="{color}"/>')
            # Orilla iluminada de cada pétalo.
            g = math.degrees(a)
            s.append(f'<path d="M{r * .78 * math.cos(-.75):.3f},{r * .78 * math.sin(-.75):.3f} A{r * .78:.3f},{r * .78:.3f} 0 0 1 '
                     f'{r * .78 * math.cos(.75):.3f},{r * .78 * math.sin(.75):.3f}" transform="translate({x:.3f},{y:.3f}) rotate({g:.1f})" '
                     f'fill="none" stroke="{luz if vuelta < 2 else "#FFF"}" stroke-width=".07" stroke-linecap="round" opacity=".8"/>')
    s.append(f'<circle r=".3" fill="{medio}"/><path d="M-.02,.02 C.1,-.08 .16,.1 0,.14 C-.2,.16 -.2,-.14 0,-.18 C.26,-.2 .28,.16 .1,.24" '
             f'fill="none" stroke-linecap="round"/></g>')
    return ''.join(s)


def defs(p):
    return f'''<defs>
<linearGradient id="oro" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="#FFF0A8"/>
<stop offset=".38" stop-color="#FBC02D"/><stop offset=".75" stop-color="#E8930C"/><stop offset="1" stop-color="#B8650A"/></linearGradient>
<linearGradient id="oro2" x1="0" y1="1" x2=".4" y2="0"><stop offset="0" stop-color="#FFE68A"/>
<stop offset=".6" stop-color="#EFA31A"/><stop offset="1" stop-color="#B8650A"/></linearGradient>
<radialGradient id="esmalte" cx=".5" cy=".38" r=".75"><stop offset="0" stop-color="#5B8DEF"/>
<stop offset=".55" stop-color="#2450C4"/><stop offset="1" stop-color="#152C7A"/></radialGradient>
<linearGradient id="esmalteCruz" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4F8DF7"/>
<stop offset="1" stop-color="#16348F"/></linearGradient>
<linearGradient id="hoja" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8BD46E"/>
<stop offset="1" stop-color="#2E8B47"/></linearGradient>
<radialGradient id="gema" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#FFC2D1"/>
<stop offset=".45" stop-color="#E11D48"/><stop offset="1" stop-color="#7F0F2B"/></radialGradient>
<g id="chica"><circle r="1.06" fill="{p['tinta']}"/><circle r=".86" fill="{p['sombra']}"/>
<ellipse cx="-.1" cy="-.13" rx=".73" ry=".71" fill="{p['base']}"/>
<ellipse cx="-.24" cy="-.3" rx=".46" ry=".42" fill="{p['luz']}" opacity=".65"/>
<path d="M.1,.7 A.71,.71 0 0 0 .69,.13" fill="none" stroke="{p['rebote']}" stroke-width=".11" stroke-linecap="round"/>
<ellipse cx="-.34" cy="-.42" rx=".26" ry=".17" transform="rotate(-38 -.34 -.42)" fill="{p['brillo']}"/>
<circle cx=".06" cy="-.62" r=".08" fill="{p['brillo']}"/></g>
<g id="grande"><circle r="1.05" fill="{TINTA_ORO}"/><circle r=".9" fill="url(#oro)"/>
{"".join(f'<path d="M0,-.12 C-.3,-.3 -.26,-.62 0,-.74 C.26,-.62 .3,-.3 0,-.12Z" transform="rotate({g})" fill="url(#oro2)" stroke="{TINTA_ORO}" stroke-width=".06" stroke-linejoin="round"/><path d="M0,-.28 V-.52" transform="rotate({g})" stroke="{TINTA_ORO}" stroke-width=".05" stroke-linecap="round"/><circle cx="0" cy="-.72" r=".07" transform="rotate({g + 30})" fill="#FFF3B8" stroke="{TINTA_ORO}" stroke-width=".035"/>' for g in range(0, 360, 60))}
<circle r=".2" fill="#FFF3B8" stroke="{TINTA_ORO}" stroke-width=".06"/><circle r=".08" fill="#E11D48"/>
<path d="M.15,.78 A.8,.8 0 0 0 .77,.2" fill="none" stroke="#FFE58A" stroke-width=".08" stroke-linecap="round"/>
<ellipse cx="-.36" cy="-.5" rx=".25" ry=".15" transform="rotate(-38 -.36 -.5)" fill="#FFF"/></g>
<g id="aro"><ellipse rx=".95" ry="2.25" fill="{TINTA_ORO}"/><ellipse rx=".6" ry="1.85" fill="url(#oro)"/>
<ellipse cx="-.1" cy="-.8" rx=".2" ry=".5" fill="#FFF8D0"/></g>
<g id="eslabon"><ellipse rx="1.75" ry="1.05" fill="none" stroke="{TINTA_ORO}" stroke-width="1.05"/>
<ellipse rx="1.75" ry="1.05" fill="none" stroke="#F8BC2C" stroke-width=".5"/></g>
<g id="destello"><path d="M0,-1 Q.1,-.1 1,0 Q.1,.1 0,1 Q-.1,.1 -1,0 Q-.1,-.1 0,-1Z"/></g>
{rosa('rosa', '#7A1236', '#F9A8C0', '#EC5C88', '#C22A5C')}{rosa('rosablanca', '#7A3A56', '#FFFFFF', '#FCDDE6', '#F0A9C0')}
<g id="hojita"><path d="M0,0 C.25,-.55 .95,-.6 1.7,0 C.95,.5 .3,.5 0,0Z" fill="url(#hoja)" stroke="#14532D" stroke-width=".11" stroke-linejoin="round"/>
<path d="M.1,0 H1.45 M.5,0 L.75,-.26 M.85,0 L1.1,-.22 M.5,0 L.75,.23 M.85,0 L1.1,.19" stroke="#14532D" stroke-width=".06" fill="none" stroke-linecap="round"/></g>
</defs>'''


class Curva:
    def __init__(self, inicio, *tramos):
        self.p = [inicio]
        for a, b, c in tramos:
            o = self.p[-1]
            for k in range(1, 401):
                t = k / 400
                u = 1 - t
                self.p.append(tuple(u**3 * o[i] + 3 * u * u * t * a[i] + 3 * u * t * t * b[i] + t**3 * c[i] for i in (0, 1)))
        self.s = [0]
        for q, r in zip(self.p, self.p[1:]):
            self.s.append(self.s[-1] + math.dist(q, r))
        self.largo = self.s[-1]

    def en(self, d):
        k = min(max(bisect.bisect(self.s, d), 1), len(self.p) - 1)
        a, b = self.p[k - 1], self.p[k]
        t = (d - self.s[k - 1]) / (self.s[k] - self.s[k - 1])
        return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))


def destellos(lista, color):
    return ''.join(usa('destello', x, y, e, 0, f'fill="{color}"') for x, y, e in lista)


def reparte(c, tipos, ini, fin, radios, aro=1.0, grande='grande', gira=True, pegados=False):
    s, hueco = [], (c.largo - ini - fin - sum(2 * radios[t] for t in tipos)) / (len(tipos) + 1)
    d, cuentas = ini, []
    for t in tipos:
        x, y, g = c.en(d + hueco / 2)
        if not pegados:
            s.append(usa('aro', x, y, aro, g))
        d += hueco + radios[t]
        x, y, g = c.en(d)
        if t == 'g' and grande == 'rosa':
            for a in (g + 55, g + 125, g - 55, g - 125):
                cuentas.insert(0, usa('hojita', x, y, 10.5, a))
        cuentas.append(usa('chica' if t == 'c' else grande, x, y, radios[t] * (1.45 if t == 'g' and grande == 'rosa' else 1), g + 90 if t == 'g' and gira else 0))
        if pegados:
            for lado in (-1, 1):
                x, y, g = c.en(d + lado * (radios[t] + .7))
                s.append(usa('aro', x, y, aro, g))
        d += radios[t]
    x, y, g = c.en(d + hueco / 2)
    return ''.join(s) + ('' if pegados else usa('aro', x, y, aro, g)) + ''.join(cuentas)


def cadena(c, ini=0):
    s, d = '', ini
    while d < c.largo - 1:
        x, y, g = c.en(d)
        s += usa('eslabon', x, y, 1, g)
        d += 2.9
    return s


def ovalo(cx, cy, rx, ry, desde):
    """Vuelta completa que empieza en el ángulo [desde] (90 abajo, -90 arriba)."""
    k = .5522847
    p = []
    for i in range(4):
        a, b = (math.radians(desde + 90 * j) for j in (i, i + 1))
        f = lambda t, u=0, sg=1: (cx + rx * (math.cos(t) - sg * u * math.sin(t)), cy + ry * (math.sin(t) + sg * u * math.cos(t)))
        p.append((f(a, k), f(b, k, -1), f(b)))
    a = math.radians(desde)
    return Curva((cx + rx * math.cos(a), cy + ry * math.sin(a)), *p)


def cruz():
    """Cruz de 52 × 78 con la argolla en (0, 0)."""
    cy = 30
    def brazo(largo, giro):
        flor = ''.join(f'<circle cx="{x}" cy="{y}" r="4"/>' for x, y in ((-5, -largo + 3.5), (5, -largo + 3.5), (0, -largo - 1)))
        return (f'<g transform="translate(0,{cy}) rotate({giro})"><path d="M-3.6,0 L-5.6,{-largo + 4} L5.6,{-largo + 4} L3.6,0Z"/>{flor}</g>')
    def brazos():
        return brazo(19, 0) + brazo(20, 90) + brazo(20, -90) + brazo(43, 180)
    def dentro(largo, giro):
        cuentas = ''.join(f'<circle cx="{x}" cy="{y}" r="1.75" fill="#FFF7D6" stroke="{TINTA_ORO}" stroke-width=".5"/>'
                          for x, y in ((-5, -largo + 3.5), (5, -largo + 3.5), (0, -largo - 1)))
        voluta = ''
        y = 9.5
        while y < largo - 7:
            voluta += (f'<path d="M0,{-y + 1.6} C-2.6,{-y} -2.3,{-y - 3} -.6,{-y - 2.3} M0,{-y + 1.6} C2.6,{-y} 2.3,{-y - 3} .6,{-y - 2.3}" '
                       'fill="none" stroke="#FFE07A" stroke-width=".65" stroke-linecap="round"/>'
                       f'<circle cx="0" cy="{-y - 3.7}" r=".5" fill="#FFF3B8"/>')
            y += 5.6
        return (f'<g transform="translate(0,{cy}) rotate({giro})"><path d="M-2,-5 L-3.5,{-largo + 5.5} L3.5,{-largo + 5.5} L2,-5Z" '
                f'fill="url(#esmalteCruz)" stroke="{TINTA_ORO}" stroke-width=".6" stroke-linejoin="round"/>{voluta}{cuentas}</g>')
    rayos = ''.join(f'<path d="M-1.2,-7 L0,{-15 if i % 2 else -12} L1.2,-7Z" transform="translate(0,{cy}) rotate({a})"/>'
                    for i, a in enumerate((28, 45, 62, 118, 135, 152, 208, 225, 242, 298, 315, 332)))
    adentro = dentro(19, 0) + dentro(20, 90) + dentro(20, -90) + dentro(43, 180)
    perlas = ''.join(f'<circle cx="{5.6 * math.cos(math.radians(a)):.2f}" cy="{cy + 5.6 * math.sin(math.radians(a)):.2f}" r=".85" fill="#FFF7D6" stroke="{TINTA_ORO}" stroke-width=".35"/>'
                     for a in range(0, 360, 36))
    return f'''<g fill="url(#oro)" stroke="{TINTA_ORO}" stroke-width=".9" stroke-linejoin="round">{rayos}</g>
<circle cy="2.6" r="2.7" fill="none" stroke="{TINTA_ORO}" stroke-width="2.2"/><circle cy="2.6" r="2.7" fill="none" stroke="#FBC02D" stroke-width="1.1"/>
<g fill="{TINTA_ORO}" stroke="{TINTA_ORO}" stroke-width="2.4" stroke-linejoin="round">{brazos()}</g>
<g fill="url(#oro)">{brazos()}</g>{adentro}
<circle cy="{cy}" r="7.6" fill="{TINTA_ORO}"/><circle cy="{cy}" r="6.8" fill="url(#oro2)"/>{perlas}
<circle cy="{cy}" r="4" fill="{TINTA_ORO}"/><circle cy="{cy}" r="3.4" fill="url(#gema)"/>
<path d="M-2.4,{cy - .6} L-1,{cy - 2.4} L1,{cy - 2.4} L2.4,{cy - .6} L0,{cy + 2.8}Z M-2.4,{cy - .6} H2.4" fill="none" stroke="#FFC2D1" stroke-width=".35" opacity=".8"/>
<ellipse cx="-1.3" cy="{cy - 1.6}" rx=".9" ry=".55" fill="#FFF" transform="rotate(-30 -1.3 {cy - 1.6})"/>'''


def cabeza():
    return '''<path d="M0,-9.6 C-3.6,-9.6 -4,-6.6 -3.7,-4 C-3.4,-1.2 -2.2,1.2 0,1.2 C2.2,1.2 3.4,-1.2 3.7,-4 C4,-6.6 3.6,-9.6 0,-9.6Z" fill="#FFF" stroke="#0F2466" stroke-width=".45"/>
<path d="M0,-8 C-2.4,-8 -2.7,-6 -2.5,-4.2 C-2.3,-2 -1.2,-.4 0,-.4 C1.2,-.4 2.3,-2 2.5,-4.2 C2.7,-6 2.4,-8 0,-8Z" fill="#F8CBA6"/>
<path d="M0,-8 C-2.4,-8 -2.7,-6 -2.5,-5 C-1.4,-5.6 -.4,-6.6 0,-7.4 C.4,-6.6 1.4,-5.6 2.5,-5 C2.7,-6 2.4,-8 0,-8Z" fill="#7A4A2A"/>
<path d="M-1.6,-3.7 Q-1,-3.2 -.5,-3.7 M.5,-3.7 Q1,-3.2 1.6,-3.7 M-.5,-1.8 Q0,-1.4 .5,-1.8" fill="none" stroke="#5B2A14" stroke-width=".3" stroke-linecap="round"/>
<circle cx="-1.5" cy="-2.5" r=".45" fill="#F08A8A" opacity=".7"/><circle cx="1.5" cy="-2.5" r=".45" fill="#F08A8A" opacity=".7"/>'''


def virgen():
    """La Virgen de medio cuerpo en oración, dentro de un óvalo de 15 × 20."""
    rayos = ''.join(f'<path d="M-.5,-9 L0,-21 L.5,-9Z" transform="translate(0,-4) rotate({a})"/>' for a in range(0, 360, 15))
    estrellas = ''.join(f'<circle cx="{8.1 * math.sin(math.radians(a)):.2f}" cy="{-5.5 - 8.1 * math.cos(math.radians(a)):.2f}" r=".62" fill="#FFF7D6"/>' for a in range(-100, 101, 25))
    return f'''<g fill="#FFD54A" opacity=".85">{rayos}</g>
<circle cy="-5.5" r="6.6" fill="#FFE58A" stroke="#C9760A" stroke-width=".6"/>{estrellas}
<path d="M0,-11.6 C-4.6,-11.6 -5.6,-7.6 -5.4,-4 C-5.3,-.6 -8.6,1.6 -10.6,6 C-12,9.5 -12.4,14 -12.4,21 H12.4 C12.4,14 12,9.5 10.6,6 C8.6,1.6 5.3,-.6 5.4,-4 C5.6,-7.6 4.6,-11.6 0,-11.6Z"
 fill="#3B82F6" stroke="#0F2466" stroke-width=".8" stroke-linejoin="round"/>
<path d="M-5.2,-3.5 C-5.1,0 -8,2.4 -9.6,6.4 C-10.7,9.6 -11.2,14 -11.2,21 H-6 C-6.6,14 -5.6,7 -3.4,2.2Z" fill="#1D4ED8" opacity=".75"/>
<path d="M-3.3,-2.4 C-3.4,1.5 -5.2,8 -4.6,21 H4.6 C5.2,8 3.4,1.5 3.3,-2.4Z" fill="#FFF" stroke="#0F2466" stroke-width=".5"/>
<path d="M-2.2,12 L-2.6,20 M0,12 V20 M2.2,12 L2.6,20" stroke="#B9C6EE" stroke-width=".6"/>
{cabeza()}
<path d="M-5.6,10.5 C-3.6,10.6 -1.6,9 -1,6.6 L0,3.4 L1,6.6 C1.6,9 3.6,10.6 5.6,10.5 L4.6,13 C2.6,13.2 .8,12.4 0,11.2 C-.8,12.4 -2.6,13.2 -4.6,13Z" fill="#3B82F6" stroke="#0F2466" stroke-width=".5" stroke-linejoin="round"/>
<path d="M0,2.8 C-1.2,4.6 -1.7,7 -1.5,9.4 L0,10.4 L1.5,9.4 C1.7,7 1.2,4.6 0,2.8Z M0,3.4 V10" fill="#F8CBA6" stroke="#7A3E1D" stroke-width=".35"/>'''


def virgen_entera():
    """De pie sobre una nube; 120 de alto, centrada en (0, 0)."""
    n = 32
    rayos = ''.join(f'<path d="M-2.6,0 Q{-3 if i % 2 else 3},-40 0,{-80 if i % 2 else -68} Q{3 if i % 2 else 5},-40 2.6,0Z" transform="scale(.72,1) rotate({360 / n * i})"/>' for i in range(n))
    estrellas = ''.join(usa('destello', 19 * math.sin(math.radians(a)), -43 - 19 * math.cos(math.radians(a)), 3.1, 0, f'fill="#FFF3B8" stroke="{TINTA_ORO}" stroke-width=".18"')
                        for a in range(-125, 126, 25))
    def lado(s):
        return f'''<g transform="scale({s},1)">
<path d="M-7.5,-35 C-9,-24 -15,-10 -16,8 C-17,28 -20,46 -24,61" fill="none" stroke="{TINTA_ORO}" stroke-width="2.6" stroke-linecap="round"/>
<path d="M-7.5,-35 C-9,-24 -15,-10 -16,8 C-17,28 -20,46 -24,61" fill="none" stroke="#FBC02D" stroke-width="1.5" stroke-linecap="round"/>
<path d="M-24,-8 C-17,0 -9,-3 -2.6,-11 L-1.5,-3 C-6,8 -17,12 -27,8Z" fill="#3B82F6" stroke="#0F2466" stroke-width="1" stroke-linejoin="round"/>
<path d="M-2.8,-11 L-1.4,-3.2" stroke="#FBC02D" stroke-width="1.6" stroke-linecap="round"/>
<path d="M-24,2 C-17,6 -9,4 -5,-1" fill="none" stroke="#1D4ED8" stroke-width="1"/></g>'''
    mantos = ''.join(usa('destello', x, y, 2.1, 0, 'fill="#FFE58A"') for x, y in ((-24, 20), (-29, 40), (-22, 34), (-27, 52), (24, 20), (29, 40), (22, 34), (27, 52), (-20, -18), (20, -18), (-9, -50), (9, -50)))
    nube = ((-34, 62, 9), (-22, 58, 10), (-8, 62, 11), (8, 62, 11), (22, 58, 10), (34, 62, 9), (-44, 66, 6), (44, 66, 6))
    return f'''<g fill="#FFD54A" stroke="#E8930C" stroke-width=".5" opacity=".9">{rayos}</g>
<radialGradient id="luzv"><stop offset=".45" stop-color="#FFF6CF"/><stop offset="1" stop-color="#FFF6CF" stop-opacity="0"/></radialGradient><ellipse cy="-2" rx="46" ry="66" fill="url(#luzv)"/>
<circle cy="-43" r="15" fill="#FFE58A" stroke="#C9760A" stroke-width="1.1"/><circle cy="-43" r="12.5" fill="none" stroke="#C9760A" stroke-width=".5" stroke-dasharray="1 1.3"/>{estrellas}
<path d="M0,-58 C-11,-58 -14,-49 -13,-40 C-12,-32 -20,-28 -25,-16 C-31,0 -30,30 -38,58 Q-20,66 0,64 Q20,66 38,58 C30,30 31,0 25,-16 C20,-28 12,-32 13,-40 C14,-49 11,-58 0,-58Z"
 fill="#3B82F6" stroke="#0F2466" stroke-width="1.5" stroke-linejoin="round"/>
<path d="M-12,-36 C-12,-28 -19,-24 -23,-14 C-29,2 -28,30 -36,57 L-29,60 C-23,36 -24,10 -18,-6 C-15,-14 -10,-22 -9,-32Z M31,52 C26,30 27,8 22,-10 C27,6 26,34 33,57Z" fill="#1D4ED8" opacity=".75"/>
{mantos}
<path d="M-7,-36 C-8,-24 -15,-8 -15.5,8 C-17,28 -20,46 -23,61 Q0,67 23,61 C20,46 17,28 15.5,8 C15,-8 8,-24 7,-36Z" fill="#FFF" stroke="#0F2466" stroke-width="1"/>
<path d="M-9,16 C-10,34 -13,48 -15,61 M-4,16 C-4.5,34 -6,50 -7,63 M4,16 C4.5,34 6,50 7,63 M9,16 C10,34 13,48 15,61 M0,30 V63" fill="none" stroke="#B9C6EE" stroke-width="1.1" stroke-linecap="round"/>
<path d="M-4,12 L-7,40 L-2,37 L0,14 L2,34 L6,37 L4,12Z" fill="#7DB2FF" stroke="#0F2466" stroke-width=".7" stroke-linejoin="round"/>
<path d="M-14.5,9 Q0,14 14.5,9 L14.6,13.5 Q0,18.5 -14.6,13.5Z" fill="#7DB2FF" stroke="#0F2466" stroke-width=".8"/>
{lado(1)}{lado(-1)}
<g transform="translate(0,-34.5) scale(2.05)">{cabeza()}</g>
<path d="M0,-25 C-2.4,-21 -3.6,-15 -3.2,-8 L0,-5 L3.2,-8 C3.6,-15 2.4,-21 0,-25Z M0,-23.5 V-6" fill="#F8CBA6" stroke="#7A3E1D" stroke-width=".8" stroke-linejoin="round"/>
<g fill="#A9B8E8" stroke="#33448F" stroke-width="2.4">{''.join(f'<circle cx="{x}" cy="{y}" r="{r}"/>' for x, y, r in nube)}</g>
<g fill="#FFF">{''.join(f'<circle cx="{x}" cy="{y - .8}" r="{r - .6}"/>' for x, y, r in nube)}</g>
<path d="M-26,60 q4,-6 9,-2 M-6,65 q5,-7 11,-2 M18,61 q5,-6 9,-1" fill="none" stroke="#A9B8E8" stroke-width="1.2" stroke-linecap="round"/>'''


def corazon_medalla():
    """Medalla en forma de corazón en llamas."""
    c = 'M0,15 C-16,4 -17,-10 -8,-12 C-3,-13 0,-9 0,-6 C0,-9 3,-13 8,-12 C17,-10 16,4 0,15Z'
    rayos = ''.join(f'<path d="M-1.7,-10 L0,{-23 if i % 2 else -19} L1.7,-10Z" transform="rotate({i * 18})"/>' for i in range(20))
    return f'''<g fill="url(#oro)" stroke="{TINTA_ORO}" stroke-width=".9" stroke-linejoin="round">{rayos}</g>
<path d="M0,-6 C-6,-12 -3,-16 -1,-22 C1,-18 3,-19 3,-23 C7,-17 6,-11 0,-6Z" fill="#FB923C" stroke="#7C2D12" stroke-width="1"/><path d="M.4,-8 C-2,-12 0,-14 1,-17 C3.4,-13 3,-10 .4,-8Z" fill="#FFE58A"/>
<path d="{c}" fill="{TINTA_ORO}" stroke="{TINTA_ORO}" stroke-width="5.4" stroke-linejoin="round"/><path d="{c}" fill="#FBC02D" stroke="url(#oro)" stroke-width="3.4" stroke-linejoin="round"/>
<path d="{c}" fill="url(#gema)" stroke="{TINTA_ORO}" stroke-width=".7"/>
<ellipse cx="-7" cy="-6.6" rx="3.2" ry="1.9" transform="rotate(-35 -7 -6.6)" fill="#FFF" opacity=".9"/>
<path d="M0,-6 C0,-9 3,-13 8,-12 C15,-10.5 15,1 5,10" fill="none" stroke="#7F0F2B" stroke-width="1.6" stroke-linecap="round" opacity=".35"/>
<path d="M-2.6,0 H2.6 M0,-3 V6" stroke="{TINTA_ORO}" stroke-width="3" stroke-linecap="round"/><path d="M-2.6,0 H2.6 M0,-3 V6" stroke="#FFE58A" stroke-width="1.6" stroke-linecap="round"/>'''


def colgante(x0, y0):
    """El tramo final: sale de la medalla hacia la derecha, sube y deja colgar la cruz."""
    c = Curva((x0, y0), ((x0 + 42, y0 + 34), (232, 204), (242, 152)), ((250, 116), (238, 64), (260, 58)), ((274, 54), (282, 62), (282, 74)))
    return cadena(c, 14) + reparte(c, 'gcccg', 40, 8, dict(c=5.2, g=7.4), 1, pegados=True) + f'<g transform="translate(282,72)">{cruz()}</g>'


def ilustracion(brillo):
    """La Virgen rodeada por el rosario: la imagen de Inicio, de 310 × 216."""
    c = ovalo(116, 97, 104, 84, 90)
    s = f'<g transform="translate(116,94) scale(1.06)">{virgen_entera()}</g>'
    s += colgante(120, 184) + reparte(c, DECENAS, 17, 17, dict(c=4.35, g=7))
    for x, y, e, g in ((84, 188, 10, 190), (90, 196, 10, 140), (146, 190, 10, -12), (142, 197, 10, 45)):
        s += usa('hojita', x, y, e, g)
    s += usa('rosa', 90, 186, 10) + usa('rosa', 142, 187, 10, 30) + f'<g transform="translate(116,184)">{corazon_medalla()}</g>'
    return s + destellos(((240, 34, 5), (226, 18, 3), (12, 24, 4), (22, 176, 4.4), (10, 186, 2.6), (303, 178, 4), (262, 170, 3)), brillo)


def fondo(c1, c2, c3):
    rayos = ''.join(f'<path d="M-3.4,0 L-9,-160 L9,-160 L3.4,0Z" transform="rotate({a})"/>' for a in range(0, 360, 20))
    return f'''<radialGradient id="f" cx=".5" cy=".45" r=".75"><stop offset="0" stop-color="{c1}"/><stop offset=".55" stop-color="{c2}"/><stop offset="1" stop-color="{c3}"/></radialGradient>
<rect width="200" height="200" fill="url(#f)"/><g transform="translate(100,96)" fill="#FFF" opacity=".08">{rayos}</g>'''


def anillo(R, n, cada, rc, rg, salta=()):
    s = ''
    ang = lambda i: math.radians(-90 + 360 / n * i)
    for i in range(n):
        a = ang(i + .5)
        s += usa('aro', R * math.cos(a), R * math.sin(a), 2.4, math.degrees(a) + 90)
    for i in range(n):
        if i not in salta:
            g = i % cada == 0
            s += usa('grande' if g else 'chica', R * math.cos(ang(i)), R * math.sin(ang(i)), rg if g else rc)
    return s


def icono():
    """La Virgen dentro de un círculo de perlas, sin fondo, centrada en (0, 0) y de unos 180 de lado."""
    s = f'<circle r="62" fill="#FFF1B8" stroke="{TINTA_ORO}" stroke-width="2"/><clipPath id="r"><circle r="61"/></clipPath><g clip-path="url(#r)"><circle r="61" fill="url(#esmalte)"/><g transform="translate(0,-3) scale(3.35)">{virgen()}</g></g>'
    s += anillo(70, 20, 5, 9.3, 12.6, (10,))
    for x, y, e, g in ((-20, 70, 12, 165), (-16, 80, 11, 140), (20, 70, 12, 15), (16, 80, 11, 40)):
        s += usa('hojita', x, y, e, g)
    return s + usa('rosablanca', -18, 69, 11.5) + usa('rosablanca', 18, 69, 11.5) + usa('rosa', 0, 71, 16.5)


def silueta():
    """El ícono en un solo color, para los íconos con tema de Android 13: lo oscuro de la máscara queda transparente."""
    cuentas = ''.join(f'<circle cx="{70 * math.sin(math.pi * i / 10):.2f}" cy="{-70 * math.cos(math.pi * i / 10):.2f}" r="{12.6 if i % 5 == 0 else 8.6}"/>'
                      for i in range(20) if i not in (9, 10, 11))
    petalos = ''.join(f'<circle cx="{9 * math.sin(math.radians(g)):.2f}" cy="{71 - 9 * math.cos(math.radians(g)):.2f}" r="8.6"/>' for g in range(0, 360, 72))
    return f'''<mask id="s"><g fill="#FFF">{cuentas}</g><clipPath id="r"><circle r="54"/></clipPath><g clip-path="url(#r)"><g transform="translate(0,-3) scale(3.35)">
<circle cy="-5.5" r="8.6" fill="none" stroke="#FFF" stroke-width="1.1"/>
<path d="M0,-11.6 C-4.6,-11.6 -5.6,-7.6 -5.4,-4 C-5.3,-.6 -8.6,1.6 -10.6,6 C-12,9.5 -12.4,14 -12.4,21 H12.4 C12.4,14 12,9.5 10.6,6 C8.6,1.6 5.3,-.6 5.4,-4 C5.6,-7.6 4.6,-11.6 0,-11.6Z" fill="#FFF" stroke="#000" stroke-width="1"/>
<path d="M0,-9 C-3,-9 -3.4,-6.4 -3.1,-4 C-2.8,-1.4 -1.6,.4 0,.4 C1.6,.4 2.8,-1.4 3.1,-4 C3.4,-6.4 3,-9 0,-9Z" fill="#000"/>
<path d="M0,-7.6 C-2,-7.6 -2.3,-6 -2.1,-4.2 C-1.9,-2.2 -1,-.9 0,-.9 C1,-.9 1.9,-2.2 2.1,-4.2 C2.3,-6 2,-7.6 0,-7.6Z" fill="#FFF"/>
<path d="M-4.2,1.6 C-6.2,7 -6.6,14 -6,21 M4.2,1.6 C6.2,7 6.6,14 6,21" fill="none" stroke="#000" stroke-width="1"/>
<path d="M0,2.6 C-1.5,4.8 -2.2,7.4 -1.9,10 L0,11.4 L1.9,10 C2.2,7.4 1.5,4.8 0,2.6Z" fill="#FFF" stroke="#000" stroke-width="1"/></g></g>
<g fill="#000" stroke="#000" stroke-width="7">{petalos}</g><g fill="#FFF">{petalos}<circle cy="71" r="7"/></g>
<path d="M-1,71 C2,68 5,73 0,75 C-7,76 -7,65 0,64 C9,63 10,76 3,80" fill="none" stroke="#000" stroke-width="2.4" stroke-linecap="round"/></mask>
<rect x="-100" y="-100" width="200" height="200" fill="#FFF" mask="url(#s)"/>'''


def a_png(carpeta, nombre, cuerpo, ancho, alto, px, paleta):
    """Lanza Chrome para convertir el dibujo; quien llama espera a que termine."""
    altopx = round(px * alto / ancho)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{altopx}" viewBox="0 0 {ancho} {alto}">{defs(paleta)}{cuerpo}</svg>'
    html = carpeta / f'{nombre}.html'
    html.write_text(f'<!doctype html><style>*{{margin:0}}svg{{display:block}}</style>{svg}', encoding='utf-8')
    perfil = carpeta / f'perfil-{nombre}'
    return subprocess.Popen([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run', f'--user-data-dir={perfil.resolve()}',
                             '--force-device-scale-factor=1', '--default-background-color=00000000', f'--window-size={px},{altopx}',
                             f'--screenshot={(carpeta / (nombre + ".png")).resolve()}', html.resolve().as_uri()],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def main():
    from PIL import Image

    def lienzo(dibujo, escala):
        # Las rosas sobresalen por abajo: se sube un poco para que quede centrado.
        return f'<g transform="translate(100,100) scale({escala}) translate(0,-5.5)">{dibujo}</g>'

    fondo_azul = fondo('#7FB4FF', '#2F62D9', '#14277A')
    # Android solo garantiza visible el círculo central de 66 de cada 108: ahí cabe todo el frente.
    piezas = {
        'claro': (ilustracion('#F0A51E'), ANCHO, ALTO, 1500, CLARO),
        'oscuro': (ilustracion('#FFE9A3'), ANCHO, ALTO, 1500, OSCURO),
        'completo': (fondo_azul + lienzo(icono(), 1), 200, 200, 1024, PERLA),
        'frente': (lienzo(icono(), .655), 200, 200, 1024, PERLA),
        'monocromo': (lienzo(silueta(), .68), 200, 200, 1024, PERLA),
        'fondo': (fondo_azul, 200, 200, 1024, PERLA),
    }
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as carpeta:
        carpeta = Path(carpeta)
        for proceso in [a_png(carpeta, nombre, *pieza) for nombre, pieza in piezas.items()]:
            proceso.wait(60)
        imagenes = {nombre: Image.open(carpeta / f'{nombre}.png').convert('RGBA') for nombre in piezas}
    (RAIZ / 'assets/images').mkdir(exist_ok=True)
    for tema in ('claro', 'oscuro'):
        imagenes[tema].save(RAIZ / f'assets/images/virgen-{tema}.webp', quality=88, method=6)
    for capa in ('frente', 'monocromo'):
        imagenes[capa].save(RAIZ / f'tool/icono/{capa}.png', optimize=True)
    imagenes['fondo'].convert('RGB').save(RAIZ / 'tool/icono/fondo.png', optimize=True)
    completo = imagenes['completo'].convert('RGB')
    for ruta, lado in (('tool/icono/completo.png', 1024), ('android/app/src/main/ic_launcher-playstore.png', 512),
                       ('assets/icons/icono-rosario.png', 192)):
        completo.resize((lado, lado), Image.LANCZOS).save(RAIZ / ruta, optimize=True)


if __name__ == '__main__':
    main()
