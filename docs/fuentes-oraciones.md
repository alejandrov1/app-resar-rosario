# Fuentes de las oraciones incluidas

Oraciones que traen los rosarios incluidos (Divina Misericordia, Siete Dolores de María y Por los difuntos) y que no
reza el Rosario tradicional. Se consultaron el 20 de noviembre de 2026. El texto de la app está en
`lib/data/rosarios_incluidos.dart` y la prueba `test/data/rosarios_incluidos_test.dart` lo fija: si un texto cambia,
se actualiza aquí su fuente.

Las demás oraciones (Señal de la Cruz, Padre Nuestro, Ave María, Gloria, Acto de contrición y las oraciones iniciales y
finales del tradicional) son las del Rosario tradicional de la app y no cambian.

| Oración | Fuente | Ajustes de forma |
|---|---|---|
| Credo | Compendio del Catecismo de la Iglesia Católica, "Símbolo de los Apóstoles": https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html | Mismas palabras, comas y mayúsculas ("Padre Todopoderoso", "Santa María Virgen"). Los saltos de línea de la página son de maquetación: aquí va en dos párrafos, el segundo desde "Creo en el Espíritu Santo". |
| Padre Eterno | Congregación de las Hermanas de la Madre de Dios de la Misericordia (Santa Faustina), Diario 476: https://www.santafaustina.es/coronilla-a-la-divina-misericordia/ | Ninguno. |
| Por su dolorosa Pasión | La misma página, cita del Diario 476 | Ninguno ("su" en minúscula, como en la cita del Diario). |
| Santo Dios | La misma página, Diario 476 | Ninguno. |
| Virgen dolorosísima | EWTN, "Siete Dolores de la Virgen": https://www.ewtn.com/es/catolicismo/devociones/siete-dolores-de-la-virgen-15177 | Partida en dos líneas después de "dolorosísima,". |
| Oración de Nuestra Señora de los Dolores | Diócesis de Teruel y Albarracín, Delegación Diocesana de Liturgia, "Ejercicio de los Dolores de la Santísima Virgen María": https://www.diocesisdeteruel.org/wp-content/uploads/2026/01/21doloresb.pdf | Ninguno. Es la oración colecta de la memoria de Nuestra Señora de los Dolores (15 de septiembre). |
| Dales, Señor, el descanso eterno | Compendio del Catecismo, apéndice "El eterno reposo" (en singular: "Dale Señor el descanso eterno. Brille para él la luz perpetua. Descanse en paz. Amén"), y EWTN News, oración por los difuntos en el cementerio ("Dales, Señor, el descanso eterno / Y brille para ellos la luz perpetua"): https://www.aciprensa.com/noticias/96440/oracion-por-los-difuntos-para-rezar-en-el-cementerio | En plural, en tres líneas. |
| Que las almas de los fieles difuntos | EWTN News, oración por los difuntos en el cementerio (enlace anterior) | Comas agregadas alrededor de "por la misericordia de Dios". |

## Estructura de los rosarios

- **Divina Misericordia** (62 pasos): Señal de la Cruz, Padre Nuestro, Ave María y Credo; 5 decenas de "Padre Eterno"
  y 10 "Por su dolorosa Pasión"; "Santo Dios" 3 veces. Fuentes: la página de Santa Faustina citada arriba, EWTN
  (https://www.ewtn.com/es/catolicismo/devociones/coronilla-de-la-divina-misericordia-15270) y Catholic.net
  (https://es.catholic.net/op/articulos/69038/como-se-reza-la-coronilla-de-la-divina-misericordia).
- **Siete Dolores de María** (77 pasos): Señal de la Cruz y Acto de contrición; 7 dolores, cada uno con su anuncio,
  Padre Nuestro, 7 Ave Marías y Gloria; al final 3 Ave Marías por las lágrimas de la Virgen, "Virgen dolorosísima" y
  la Oración de Nuestra Señora de los Dolores. Fuentes: EWTN (enlace anterior), EWTN News
  (https://www.ewtnnews.com/es/mundo/la-virgen-maria-pidio-hace-mas-de-40-anos-rezar-el-rosario-de-los-siete-dolores)
  y Wikipedia (https://en.wikipedia.org/wiki/Chaplet_of_the_Seven_Sorrows). Las fuentes difieren en detalles menores;
  el Gloria en cada dolor es una de las formas aceptadas.
- **Por los difuntos** (84 pasos): las oraciones iniciales del tradicional; los 5 misterios del día con Padre
  Nuestro, 10 Ave Marías, Gloria y "Dales, Señor, el descanso eterno"; las oraciones finales del tradicional y "Que
  las almas de los fieles difuntos". No hay un texto oficial único; es la forma más común en México. La página del
  Vaticano sobre el rosario admite añadir una invocación a cada decena.
