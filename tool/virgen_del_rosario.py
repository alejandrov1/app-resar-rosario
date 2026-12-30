"""Dibuja la Virgen en oración con el rosario en las manos: la imagen de Inicio y el ícono de la app. Cada pieza es SVG hecho desde
cero; Chrome lo convierte en imagen.

    python tool/virgen_del_rosario.py
    dart run flutter_launcher_icons

Necesita Google Chrome y Pillow. Tarda unos 15 segundos.
"""
import math
import subprocess
import tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
ANCHO, ALTO = 400, 510

# Azules de la app; con fondo oscuro, el manto es más claro.
CLARO = dict(manto=('#4F86F2', '#2257DB', '#17318A'), sombra='#0F2266', luz='#A9C6FF',
             halo='#FFE9A8', fuerza=.8, rayo='#D9960F')
OSCURO = dict(manto=('#7EA6FC', '#4473EA', '#2143AE'), sombra='#122A7C', luz='#D3E1FF',
              halo='#6F9BFB', fuerza=.34, rayo='#FFE08A')
PIEL, PIEL_SOMBRA, LINEA = '#F9D9BF', '#D9966F', '#B87352'
ORO, ORO_CLARO = '#E3A126', '#FFE08A'

CARA = ('M172,153C171,129 184,116 200,116C216,116 229,129 228,153C227.500,171 221,186 211,196C206,201.500 203,203 200,203'
        'C197,203 194,201.500 189,196C179,186 172.500,171 172,153Z')
PELO = ('M171.500,164C166,130 182,113 200,113C218,113 234,130 228.500,164C226,145 215,132 200,125C185,132 174,145 171.500,164Z')
VELO = 'M200,103C171,103 159,128 159,160C159,196 170,214 168,244Q200,262 232,244C230,214 241,196 241,160C241,128 229,103 200,103Z'
MANTO = ('M200,82C160,82 144,112 142,152C140,198 126,218 98,238C66,262 46,330 42,510H358C354,330 334,262 302,238'
         'C274,218 260,198 258,152C256,112 240,82 200,82Z')
FORRO = 'M200,96C168,96 153,122 153,158C153,204 164,240 200,320C236,240 247,204 247,158C247,122 232,96 200,96Z'
MANO = ('M188,314C182,298 181,282 184.500,265C187,252 190.500,240 195,232.500C197,229.500 200.500,229.500 201.500,232.500'
        'C203,230 206,230.500 207.500,234C213,247 217,263 218,280C218.500,294 216,304 212,314Z')
MANGAS = (('izquierda', 'M187,282C166,296 136,316 104,336C98,366 104,400 116,520H150C160,390 178,350 199,322Z'),
          ('derecha', 'M213,282C234,296 264,316 296,336C302,366 296,400 284,520H250C240,390 222,350 201,322Z'))


def defs(c):
    m = c['manto']
    parada = lambda *p: ''.join(f'<stop offset="{o}" stop-color="{k}" stop-opacity="{a}"/>' for o, k, a in p)
    return f'''<defs>
<linearGradient id="manto" x1=".1" y1="0" x2=".9" y2="1">{parada((0, m[0], 1), (.5, m[1], 1), (1, m[2], 1))}</linearGradient>
<linearGradient id="tela" x1="0" y1="0" x2=".5" y2="1">{parada((0, '#FFFDF8', 1), (1, '#DDE4F5', 1))}</linearGradient>
<linearGradient id="piel" x1="0" y1="0" x2="1" y2=".7">{parada((0, '#FCE3CD', 1), (.6, PIEL, 1), (1, '#EDB993', 1))}</linearGradient>
<linearGradient id="oro" x1="0" y1="0" x2="1" y2="1">{parada((0, '#FFE9A6', 1), (.5, '#EDB13A', 1), (1, '#C27F0E', 1))}</linearGradient>
<linearGradient id="pelo" x1="0" y1="0" x2="1" y2="1">{parada((0, '#7A5038', 1), (1, '#46291C', 1))}</linearGradient>
<radialGradient id="halo">{parada((0, c['halo'], c['fuerza']), (.55, c['halo'], c['fuerza'] * .55), (1, c['halo'], 0))}</radialGradient>
<radialGradient id="nimbo">{parada((0, '#FFF6D6', 1), (.6, '#FCE7AE', 1), (1, '#F1CC72', 1))}</radialGradient>
<radialGradient id="rubor">{parada((0, '#EE8E80', .5), (1, '#EE8E80', 0))}</radialGradient>
<linearGradient id="desvanece" x1="0" y1="0" x2="0" y2="1">{parada((.76, '#FFF', 1), (.87, '#999', 1), (.94, '#333', 1), (1, '#000', 1))}</linearGradient>
<mask id="abajo"><rect width="400" height="510" fill="url(#desvanece)"/></mask>
<filter id="suave" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="3"/></filter>
<filter id="difuso" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="8"/></filter></defs>'''


def sombra(d, color, opacidad, filtro='suave'):
    return f'<path d="{d}" fill="{color}" opacity="{opacidad}" filter="url(#{filtro})"/>'


def pieza(nombre, d, relleno, dentro=''):
    """Una forma con sus luces y sombras recortadas a su orilla."""
    return f'<clipPath id="{nombre}"><path d="{d}"/></clipPath><path d="{d}" fill="{relleno}"/><g clip-path="url(#{nombre})">{dentro}</g>'


def orla(d, ancho=5.0, puntos=True):
    s = f'<g fill="none" stroke-linecap="round" stroke-linejoin="round"><path d="{d}" stroke="url(#oro)" stroke-width="{ancho}"/>'
    if puntos:
        s += f'<path d="{d}" stroke="#FFF6D6" stroke-width="{ancho * .32}" stroke-dasharray="0 {ancho * 1.5}"/>'
    return s + '</g>'


def cuenta(x, y, r, color, brillo):
    return (f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r}" fill="{color}"/>'
            f'<circle cx="{x - r * .28:.2f}" cy="{y - r * .3:.2f}" r="{r * .36:.2f}" fill="{brillo}"/>')


def aureola(cy, radio, ancho):
    """El nimbo dorado de los santos: un disco de luz con su aro."""
    return (f'<circle cx="200" cy="{cy}" r="{radio}" fill="url(#nimbo)"/>'
            f'<circle cx="200" cy="{cy}" r="{radio}" fill="none" stroke="url(#oro)" stroke-width="{ancho}"/>')


def rayos(c):
    s = f'<g stroke="{c["rayo"]}" stroke-width="1.3" stroke-linecap="round" opacity=".5">'
    for k in range(48):
        a, fin = 2 * math.pi * k / 48, 158 if k % 2 else 143
        s += (f'<path d="M{200 + 124 * math.cos(a):.1f},{160 + 124 * math.sin(a):.1f}'
              f'L{200 + fin * math.cos(a):.1f},{160 + fin * math.sin(a):.1f}"/>')
    return s + '</g>'


def cabeza():
    velo = (sombra('M172,120C164,150 166,190 180,244L170,250L156,170Z', '#8FA3D6', .45)
            + sombra('M228,120C240,150 236,190 222,250L250,240L246,140Z', '#7F95CE', .6)
            + sombra('M184,200Q200,240 218,200L226,232Q200,250 176,232Z', '#8397CC', .55))
    cara = (sombra('M214,112C224,140 220,176 200,206L236,206V112Z', PIEL_SOMBRA, .5)
            + sombra('M168,112H232V134Q216,122 200,122Q184,122 168,134Z', '#8A5236', .5)
            + '<circle cx="183" cy="177" r="11" fill="url(#rubor)"/><circle cx="217" cy="177" r="11" fill="url(#rubor)"/>')
    return f'''<g transform="rotate(6 200 215)">{pieza('velo', VELO, 'url(#tela)', velo)}
<path d="M188,188V224Q200,238 212,224V188Z" fill="#E6AE88"/>{sombra('M187,194Q200,216 213,190V204Q200,224 187,208Z', '#A9623F', .45)}
{pieza('cara', CARA, 'url(#piel)', cara)}<path d="{PELO}" fill="url(#pelo)"/>
<path d="M199,117C186,122 177,133 173.500,150M199,121C189,126 181,134 176,146M201,117C214,122 223,133 226.500,150M201,121C211,126 219,134 224,146" stroke="#A67653" stroke-width=".9" fill="none" opacity=".7"/>
<path d="M178.500,161Q186,153.500 194,162Q187,167.500 178.500,161ZM206,162Q214,153.500 221.500,161Q213,167.500 206,162Z" fill="#DFA17C" opacity=".6"/>
<g fill="none" stroke-linecap="round" stroke="#4A2C1E"><path d="M178,161Q186.500,168.500 194.500,162.500M205.500,162.500Q213.500,168.500 222,161" stroke-width="1.900"/>
<path d="M180,163.500L177.500,165.500M183,165.500L181.500,167.800M220,163.500L222.500,165.500M217,165.500L218.500,167.800"/>
<path d="M178.500,151.500Q186,146.800 194.500,150.500M205.500,150.500Q214,146.800 221.500,151.500" stroke="#6B4530" stroke-width="1.500" opacity=".75"/>
<path d="M196,178.500Q198,180.500 200,180Q202.500,180.800 204.500,178" stroke="{LINEA}" stroke-width="1.300"/></g>
{sombra('M202,156C204,166 206,174 205,179L201,180Z', PIEL_SOMBRA, .55)}<path d="M199.300,158V174" stroke="#FFF" stroke-width="2" stroke-linecap="round" opacity=".35"/>
<path d="M192.500,188.600C195.500,186 198.500,185.800 200,187.200C201.500,185.800 204.500,186 207.500,188.600C203,190.200 197,190.200 192.500,188.600Z" fill="#B9574F"/>
<path d="M194,189.300Q200,195.500 206,189.300Q200,191 194,189.300Z" fill="#DB857A"/>
<path d="M159.500,160C159,128 171,103 200,103C229,103 241,128 240.500,160" fill="none" stroke="#FFF" stroke-width="2"/></g>'''


def manos():
    return f'''<path d="M196,234C189,243 182,262 180,280C179,296 183,306 188,314L200,300Z" fill="#E3AA84"/>
{pieza('mano', MANO, 'url(#piel)', sombra('M206,228C222,250 226,290 212,318L232,318V228Z', PIEL_SOMBRA, .65))}
<path d="M200.500,236C197,248 195,260 194.500,272M204.500,237C205,250 204,262 203,273M208.500,242C211,254 212,264 211.500,275" fill="none" stroke="{LINEA}" stroke-width="1.200" stroke-linecap="round" opacity=".75"/>
<path d="M187,296C188,284 194,276 199,268C202,265 205,268 204,272C202,282 199,290 194,300Z" fill="#FBDCC3" stroke="#C98A66" stroke-width=".9"/>'''


def curva(inicio, *tramos):
    puntos = [inicio]
    for a, b, c in tramos:
        o = puntos[-1]
        for k in range(1, 201):
            t, u = k / 200, 1 - k / 200
            puntos.append(tuple(u ** 3 * o[i] + 3 * u * u * t * a[i] + 3 * u * t * t * b[i] + t ** 3 * c[i] for i in (0, 1)))
    return puntos


def crucifijo(x, y):
    """Cruz de madera con orilla dorada, el letrero y la figura de Cristo; (x, y) es la punta de arriba."""
    return f'''<g transform="translate({x},{y + 19})" stroke-linecap="round" stroke-linejoin="round" fill="none">
<path d="M0,-17V37M-18,0H18" stroke="url(#oro)" stroke-width="8.400"/><path d="M0,-16.500V36.500M-17.500,0H17.500" stroke="#6B4226" stroke-width="5"/>
<path d="M-3,-12.500H3" stroke="#FFF3DC" stroke-width="2.600"/>
<g stroke="#FFF3DC"><path d="M-15.500,-1.500Q-7,1 0,4.500Q7,1 15.500,-1.500" stroke-width="2.500"/><path d="M0,5V14" stroke-width="5"/><path d="M-.5,17C1.500,21 1.200,24 .2,31" stroke-width="3.600"/></g>
<path d="M-3,14.500Q0,16.500 3,14.500L2.600,19Q0,20.500 -2.600,19Z" fill="#DCE4F7" stroke="#A9B8DE" stroke-width=".5"/>
<circle cx="-1" cy="-.8" r="3.100" fill="#FFF3DC"/><path d="M-4.200,-1.200Q-3.500,-4.600 -.6,-4.400Q2.200,-4.200 2.300,-1" stroke="#5B3A29" stroke-width="1.500"/></g>'''


def rosario():
    """Un rosario completo que cae de las manos: cinco decenas unidas por la medalla y, de ella, el colgante: padrenuestro,
    tres avemarías, padrenuestro y crucifijo."""
    izquierda = curva((200, 398), ((158, 398), (124, 388), (126, 354)), ((128, 324), (172, 306), (184, 291)), ((190, 287), (195, 286), (200, 286)))
    lazo = izquierda + [(400 - x, y) for x, y in izquierda[::-1][1:]]
    largos = [0.0]
    for a, b in zip(lazo, lazo[1:]):
        largos.append(largos[-1] + math.dist(a, b))
    fila = 'G'.join(['c' * 10] * 5)
    pesos = [1.35 if t == 'G' else 1 for t in fila]
    borde = 1.1  # Lo que ocupa media medalla.
    linea = ' '.join(f'{x:.1f},{y:.1f}' for x, y in lazo[::8] + [lazo[-1]])
    s = f'<g fill="none" stroke="{ORO}" stroke-width="1.200"><polyline points="{linea}"/><path d="M200,398V448"/></g>'
    avance, j = borde, 0
    for t, p in zip(fila, pesos):
        d = (avance + p / 2) / (sum(pesos) + 2 * borde) * largos[-1]
        avance += p
        while largos[j + 1] < d:
            j += 1
        s += cuenta(*lazo[j], 4.6, ORO, ORO_CLARO) if t == 'G' else cuenta(*lazo[j], 3.1, '#EEF3FF', '#FFF')
    for y, r in ((410.5, 4.6), (419, 3.1), (426, 3.1), (433, 3.1), (441.5, 4.6)):
        s += cuenta(200, y, r, ORO, ORO_CLARO) if r > 4 else cuenta(200, y, r, '#EEF3FF', '#FFF')
    s += ('<ellipse cx="200" cy="398" rx="6" ry="7.400" fill="url(#oro)" stroke="#C27F0E" stroke-width=".8"/>'
          '<path d="M197,401.500V395.500L200,399L203,395.500V401.500" fill="none" stroke="#7A4A05" stroke-width="1.100" stroke-linecap="round" stroke-linejoin="round"/>')
    return s + crucifijo(200, 447)


def ilustracion(c):
    """La imagen de Inicio."""
    osc, luz = c['sombra'], c['luz']
    pliegues = (sombra('M150,110C140,170 150,220 104,270C80,300 70,360 68,520H96C98,360 116,310 144,280C160,250 150,170 160,104Z', luz, .55)
                + sombra('M236,90C262,130 246,200 286,248C312,282 330,350 334,520H380V200L262,90Z', osc, .55, 'difuso')
                + sombra('M126,262C106,310 100,360 102,520H118C118,360 126,306 146,270Z', osc, .5)
                + sombra('M276,262C296,310 302,360 300,520H282C282,360 274,306 254,270Z', osc, .6)
                + sombra('M262,250C284,300 290,350 290,520H300C300,340 290,290 268,246Z', luz, .45)
                + sombra('M150,350H250V520H150Z', osc, .45, 'difuso'))
    en_manga = {
        'izquierda': sombra('M196,296C170,320 146,350 132,520H170L210,320Z', osc, .55)
        + sombra('M190,284C164,302 134,320 112,340C108,360 110,380 114,400C124,360 156,322 192,300Z', luz, .5),
        'derecha': sombra('M204,296C230,320 254,350 268,520H230L190,320Z', osc, .65)
        + sombra('M210,284C236,302 266,320 288,340C286,350 288,360 286,372C270,342 240,316 208,298Z', luz, .28),
    }
    mangas = ''.join(pieza(lado, d, c['manto'][k], en_manga[lado]) for k, (lado, d) in enumerate(MANGAS))
    return f'''<circle cx="200" cy="160" r="160" fill="url(#halo)"/>{rayos(c)}{aureola(160, 114, 4)}
<g mask="url(#abajo)">{pieza('capa', MANTO, 'url(#manto)', pliegues)}<path d="{FORRO}" fill="{osc}"/>
<path d="M172,226C176,262 188,292 200,312C212,292 224,262 228,226Z" fill="url(#tela)"/>
<path d="M182,246Q190,280 200,304M216,246Q210,276 200,304" stroke="#A9B8DE" stroke-width="1.800" fill="none"/>{cabeza()}
{orla('M200,94C166,94 151,122 151,158C151,204 163,244 188,290M200,94C234,94 249,122 249,158C249,204 237,244 212,290')}
{mangas}{orla('M185,285Q187,306 197,320', 4)}{orla('M215,285Q213,306 203,320', 4)}{manos()}
{pieza('puño', 'M179,299Q200,315 221,299L226,326Q200,346 174,326Z', c['manto'][1], sombra('M172,318Q200,338 228,318V350H172Z', osc, .5))}{orla('M179,299Q200,315 221,299', 4)}</g>{rosario()}
<path transform="translate(200,88) scale(5)" d="M0,-1Q.14,-.14 1,0Q.14,.14 0,1Q-.14,.14 -1,0Q-.14,-.14 0,-1Z" fill="#FFE9A6"/>'''


# El busto del ícono, en el mismo espacio que la imagen de Inicio.
BUSTO = ('M200,80C158,80 141,112 140,152C139,196 126,216 96,234C62,256 40,300 32,480H368C360,300 338,256 304,234'
         'C274,216 261,196 260,152C259,112 242,80 200,80Z')
ESCOTE = 'M200,97C167,97 152,124 152,160C152,206 168,244 200,292C232,244 248,206 248,160C248,124 233,97 200,97Z'
CENTRO_ICONO, VISIBLE = 172, 276  # Centro de la aureola y lado de lo que Android deja a la vista.


def icono(c):
    """Solo la aureola, el manto y el rostro: se entiende a 48 px."""
    return f'''{aureola(CENTRO_ICONO, 117, 12)}
{pieza('busto', BUSTO, 'url(#manto)', sombra('M236,84C272,130 256,206 300,250C330,290 340,400 340,480H400V80Z', c['sombra'], .5, 'difuso'))}
<path d="{ESCOTE}" fill="url(#tela)"/><g transform="rotate(6 200 215)">
<path d="M186,186V226Q200,242 214,226V186Z" fill="#E0A27B"/><path d="{CARA}" fill="{PIEL}"/><path d="{PELO}" fill="#5B3A29" stroke="#5B3A29" stroke-width="2"/>
<g fill="none" stroke-linecap="round"><path d="M179,161.500Q186.500,169 194,162.500M206,162.500Q213.500,169 221,161.500" stroke="#4A2C1E" stroke-width="3.400"/>
<path d="M194,188Q200,192 206,188" stroke="#B9574F" stroke-width="3.600"/></g></g>{orla(ESCOTE, 7, False)}'''


def silueta():
    """El ícono en un solo color, para los íconos con tema de Android y el tinte de iPhone: lo negro queda transparente."""
    return f'''<mask id="uno" maskUnits="userSpaceOnUse" x="-100" y="-100" width="600" height="600"><circle cx="200" cy="{CENTRO_ICONO}" r="117" fill="none" stroke="#FFF" stroke-width="12"/>
<path d="{BUSTO}" fill="#FFF" stroke="#000" stroke-width="9"/><path d="{ESCOTE}" fill="#000"/>
<ellipse cx="203" cy="163" rx="31" ry="43" transform="rotate(6 200 215)" fill="#FFF"/></mask>
<rect x="-100" y="-100" width="600" height="600" fill="#FFF" mask="url(#uno)"/>'''


def fondo(centro, medio, orilla):
    return (f'<radialGradient id="fondo" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="{centro}"/><stop offset=".55" stop-color="{medio}"/>'
            f'<stop offset="1" stop-color="{orilla}"/></radialGradient><rect x="-7" y="-35" width="414" height="414" fill="url(#fondo)"/>')


def en_circulo(dibujo):
    """Recorta el dibujo al círculo de 66 de cada 108 que Android nunca tapa: el manto termina en curva, como un medallón."""
    radio = VISIBLE * 1.5 * 66 / 108 / 2 - .5
    return f'<clipPath id="seguro"><circle cx="200" cy="{CENTRO_ICONO}" r="{radio}"/></clipPath><g clip-path="url(#seguro)">{dibujo}</g>'


def cuadro(lado):
    """El recorte cuadrado de ese lado, centrado en la aureola."""
    return 200 - lado / 2, CENTRO_ICONO - lado / 2, lado, lado


def a_png(carpeta, nombre, cuerpo, vista, px, paleta):
    """Lanza Chrome para convertir el dibujo; quien llama espera a que termine."""
    altopx = round(px * vista[3] / vista[2])
    caja = ' '.join(f'{v:g}' for v in vista)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{altopx}" viewBox="{caja}">{defs(paleta)}{cuerpo}</svg>'
    html = carpeta / f'{nombre}.html'
    html.write_text(f'<!doctype html><style>*{{margin:0}}svg{{display:block}}</style>{svg}', encoding='utf-8')
    perfil = carpeta / f'perfil-{nombre}'
    return subprocess.Popen([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run', f'--user-data-dir={perfil.resolve()}',
                             '--force-device-scale-factor=1', '--default-background-color=00000000', f'--window-size={px},{altopx}',
                             f'--screenshot={(carpeta / (nombre + ".png")).resolve()}', html.resolve().as_uri()],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def main():
    from PIL import Image

    luz_del_dia = fondo('#FFF6DC', '#CDE8FD', '#7CC2F6')
    capa, vista = cuadro(VISIBLE * 1.5), cuadro(VISIBLE)
    inicio = (0, 0, ANCHO, ALTO)
    # Android enseña 72 de cada 108 y solo garantiza el círculo central de 66: ahí cabe todo el frente.
    piezas = {
        'claro': (ilustracion(CLARO), inicio, 1200, CLARO),
        'oscuro': (ilustracion(OSCURO), inicio, 1200, OSCURO),
        'completo': (luz_del_dia + icono(CLARO), vista, 1024, CLARO),
        'noche': (icono(OSCURO), vista, 1024, OSCURO),
        'frente': (en_circulo(icono(CLARO)), capa, 1024, CLARO),
        'monocromo': (en_circulo(silueta()), capa, 1024, CLARO),
        'tinte': (silueta(), vista, 1024, CLARO),
        'fondo': (luz_del_dia, capa, 1024, CLARO),
    }
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as carpeta:
        carpeta = Path(carpeta)
        for proceso in [a_png(carpeta, nombre, *p) for nombre, p in piezas.items()]:
            proceso.wait(60)
        imagenes = {nombre: Image.open(carpeta / f'{nombre}.png').convert('RGBA') for nombre in piezas}
    (RAIZ / 'assets/images').mkdir(exist_ok=True)
    for tema in ('claro', 'oscuro'):
        imagenes[tema].save(RAIZ / f'assets/images/virgen-{tema}.webp', quality=88, method=4)
    for nombre in ('frente', 'monocromo', 'noche'):
        imagenes[nombre].save(RAIZ / f'tool/icono/{nombre}.png', optimize=True)
    # iPhone pide el tinte en grises sobre negro.
    negro = Image.new('RGBA', imagenes['tinte'].size, '#000')
    Image.alpha_composite(negro, imagenes['tinte']).convert('RGB').save(RAIZ / 'tool/icono/tinte.png', optimize=True)
    imagenes['fondo'].convert('RGB').save(RAIZ / 'tool/icono/fondo.png', optimize=True)
    completo = imagenes['completo'].convert('RGB')
    for ruta, lado in (('tool/icono/completo.png', 1024), ('android/app/src/main/ic_launcher-playstore.png', 512),
                       ('assets/icons/icono-rosario.png', 192)):
        completo.resize((lado, lado), Image.LANCZOS).save(RAIZ / ruta, optimize=True)


if __name__ == '__main__':
    main()
