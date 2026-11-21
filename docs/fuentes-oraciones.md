# Fuentes de las oraciones incluidas

Oraciones que traen los rosarios incluidos (Divina Misericordia, Siete Dolores de María y Por los difuntos) y que no
reza el Rosario tradicional. Se consultaron el 20 de noviembre de 2026. El texto de la app está en
`lib/data/rosarios_incluidos.dart` y la prueba `test/data/rosarios_incluidos_test.dart` lo fija: si un texto cambia,
se actualiza aquí su fuente.

Cada oración lleva su fuente, la URL completa, la fecha de consulta, los ajustes y el texto final tal como está en la app (los saltos de línea se respetan).

Las demás oraciones (Señal de la Cruz, Padre Nuestro, Ave María, Gloria, Acto de contrición y las oraciones iniciales y
finales del tradicional) son las del Rosario tradicional de la app y no cambian.

### Credo

- **Fuente:** Compendio del Catecismo de la Iglesia Católica, "Símbolo de los Apóstoles".
- **URL:** https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html
- **Consultada:** 20 de noviembre de 2026.
- **Ajustes de forma:** Mismas palabras, comas y mayúsculas ("Padre Todopoderoso", "Santa María Virgen"). Los saltos de línea de la página son de maquetación: aquí va en dos párrafos, el segundo desde "Creo en el Espíritu Santo".
- **Texto en la app:**

> Creo en Dios, Padre Todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, nuestro Señor, que fue concebido por obra y gracia del Espíritu Santo, nació de Santa María Virgen, padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, Padre todopoderoso. Desde allí ha de venir a juzgar a vivos y muertos.  
> Creo en el Espíritu Santo, la santa Iglesia católica, la comunión de los santos, el perdón de los pecados, la resurrección de la carne y la vida eterna. Amén.

### Padre Eterno

- **Fuente:** Congregación de las Hermanas de la Madre de Dios de la Misericordia (Santa Faustina), Diario 476.
- **URL:** https://www.santafaustina.es/coronilla-a-la-divina-misericordia/
- **Consultada:** 20 de noviembre de 2026.
- **Ajustes de forma:** Ninguno.
- **Texto en la app:**

> Padre Eterno, Te ofrezco el Cuerpo y la Sangre, el Alma y la Divinidad de Tu amadísimo Hijo, nuestro Señor Jesucristo, como propiciación de nuestros pecados y los del mundo entero.

### Por su dolorosa Pasión

- **Fuente:** Misma página de Santa Faustina, cita del Diario 476.
- **URL:** https://www.santafaustina.es/coronilla-a-la-divina-misericordia/
- **Consultada:** 20 de noviembre de 2026.
- **Ajustes de forma:** Ninguno ("su" en minúscula, como en la cita del Diario).
- **Texto en la app:**

> Por su dolorosa Pasión, ten misericordia de nosotros y del mundo entero.

### Santo Dios

- **Fuente:** Misma página de Santa Faustina, Diario 476.
- **URL:** https://www.santafaustina.es/coronilla-a-la-divina-misericordia/
- **Consultada:** 20 de noviembre de 2026.
- **Ajustes de forma:** Ninguno.
- **Texto en la app:**

> Santo Dios, Santo Fuerte, Santo Inmortal, ten piedad de nosotros y del mundo entero.

### Virgen dolorosísima

- **Fuente:** EWTN, "Siete Dolores de la Virgen".
- **URL:** https://www.ewtn.com/es/catolicismo/devociones/siete-dolores-de-la-virgen-15177
- **Consultada:** 20 de noviembre de 2026.
- **Ajustes de forma:** Partida en dos líneas después de "dolorosísima,".
- **Texto en la app:**

> Ruega por nosotros, Virgen dolorosísima,  
> para que seamos dignos de las promesas de Cristo.

### Oración de Nuestra Señora de los Dolores

- **Fuente:** Diócesis de Teruel y Albarracín, Delegación Diocesana de Liturgia, "Ejercicio de los Dolores de la Santísima Virgen María".
- **URL:** https://www.diocesisdeteruel.org/wp-content/uploads/2026/01/21doloresb.pdf
- **Consultada:** 20 de noviembre de 2026.
- **Ajustes de forma:** Ninguno. Es la oración colecta de la memoria de Nuestra Señora de los Dolores (15 de septiembre).
- **Texto en la app:**

> Señor, tú has querido que la Madre compartiera los dolores de tu Hijo al pie de la Cruz; haz que la Iglesia, asociándose con María a la pasión de Cristo merezca participar de su resurrección. Por Jesucristo nuestro Señor. Amén.

### Dales, Señor, el descanso eterno

- **Fuente:** Compendio del Catecismo, apéndice "El eterno reposo" (en singular: "Dale Señor el descanso eterno. Brille para él la luz perpetua. Descanse en paz. Amén"), y EWTN News, oración por los difuntos en el cementerio ("Dales, Señor, el descanso eterno / Y brille para ellos la luz perpetua").
- **URL:** https://www.aciprensa.com/noticias/96440/oracion-por-los-difuntos-para-rezar-en-el-cementerio
- **Consultada:** 20 de noviembre de 2026.
- **Ajustes de forma:** En plural, en tres líneas.
- **Texto en la app:**

> Dales, Señor, el descanso eterno.  
> Y brille para ellos la luz perpetua.  
> Descansen en paz. Amén.

### Que las almas de los fieles difuntos

- **Fuente:** EWTN News, oración por los difuntos en el cementerio.
- **URL:** https://www.aciprensa.com/noticias/96440/oracion-por-los-difuntos-para-rezar-en-el-cementerio
- **Consultada:** 20 de noviembre de 2026.
- **Ajustes de forma:** Comas agregadas alrededor de "por la misericordia de Dios".
- **Texto en la app:**

> Que las almas de todos los fieles difuntos, por la misericordia de Dios, descansen en paz. Amén.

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
