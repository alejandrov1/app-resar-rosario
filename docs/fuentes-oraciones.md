# Fuentes de las oraciones incluidas

Oraciones que traen los rosarios incluidos (Divina Misericordia, Siete Dolores de María y Por los difuntos) y que no
reza el Rosario tradicional. Se consultaron el 20 de noviembre de 2026. El texto de la app está en
`lib/data/rosarios_incluidos.dart` y la prueba `test/data/rosarios_incluidos_test.dart` lo fija: si un texto cambia,
se actualiza aquí su fuente.

Cada oración lleva su fuente, la URL completa, la fecha de consulta, los ajustes y el texto final tal como está en la app (los saltos de línea se respetan).

Las demás oraciones (Señal de la Cruz, Padre Nuestro, Ave María, Gloria, Acto de contrición y las oraciones iniciales y
finales del tradicional) son las del Rosario tradicional de la app. Sus fuentes están al final, en "Rosario
tradicional". El 28 de diciembre de 2026 se corrigieron cuatro textos en tres de ellas para que coincidan con su fuente:
Señal de la Cruz, Acto de contrición y Dulce Madre.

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

## Rosario tradicional

Se consultaron el 28 de diciembre de 2026. El texto de la app está en `lib/data/oraciones.dart`. Cada página citada en
"URL" se abrió ese día y se comparó palabra por palabra con la app. En las diferencias, primero va la app y después
la fuente: "app" / "fuente".

La fuente principal es el Compendio del Catecismo de la Iglesia Católica (© 2005 Libreria Editrice Vaticana), apéndice
"Oraciones comunes". "Mismas palabras" quiere decir que solo cambian la puntuación o las mayúsculas.

### Señal de la Cruz

- **Fuente:** Desde la Fe (Arquidiócesis Primada de México), guía del Rosario de martes y viernes. La segunda frase también está en el Compendio, "Señal de la Cruz".
- **URL:** https://desdelafe.mx/rosarios/rosario-martes-rosario-viernes-misterios-dolorosos/
- **Otra fuente:** EWTN, "Oraciones Comunes": https://www.ewtn.com/es/catolicismo/devociones/oraciones-comunes-20480
- **Consultada:** 28 de diciembre de 2026.
- **Diferencias de palabras:** ninguna. **Corregida el 28 de diciembre de 2026:** la app decía "del Padre, del Hijo y del Espíritu Santo"; las tres fuentes dicen "del Padre y del Hijo y del Espíritu Santo".
- **Diferencias de forma:** "de la Santa Cruz, de nuestros enemigos líbranos Señor Dios Nuestro" / "de la santa Cruz, de nuestros enemigos, líbranos, Señor, Dios nuestro". Desde la Fe no pone "Amén" al final; el Compendio y EWTN sí.
- **Texto en la app:**

> Por la señal de la Santa Cruz, de nuestros enemigos líbranos Señor Dios Nuestro. En el nombre del Padre y del Hijo y del Espíritu Santo. Amén.

### Padre Nuestro

- **Fuente:** Compendio del Catecismo, "Padre nuestro".
- **URL:** https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Mismas palabras. "Padre nuestro, que" / "Padre nuestro que"; "tu reino" / "tu Reino"; "nuestras ofensas como" / "nuestras ofensas, como"; "la tentación y" / "la tentación, y".
- **Texto en la app:**

> Padre nuestro, que estás en el cielo, santificado sea tu Nombre; venga a nosotros tu reino; hágase tu voluntad en la tierra como en el cielo.  
> Danos hoy nuestro pan de cada día; perdona nuestras ofensas como también nosotros perdonamos a los que nos ofenden; no nos dejes caer en la tentación y líbranos del mal. Amén.

### Ave María

- **Fuente:** Compendio del Catecismo, "Ave María".
- **URL:** https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Mismas palabras. "es contigo, bendita Tú eres" / "es contigo. Bendita Tú eres"; "las mujeres y bendito" / "las mujeres, y bendito".
- **Nota:** La página del Rosario de vatican.va dice "el Señor está contigo" en vez de "el Señor es contigo" (https://www.vatican.va/special/rosary/documents/misteri_sp.html). La app sigue al Compendio.
- **Texto en la app:**

> Dios te salve, María, llena eres de gracia; el Señor es contigo, bendita Tú eres entre todas las mujeres y bendito es el fruto de tu vientre, Jesús.  
> Santa María, Madre de Dios, ruega por nosotros, pecadores, ahora y en la hora de nuestra muerte. Amén.

### Gloria

- **Fuente:** Compendio del Catecismo, "Gloria al Padre".
- **URL:** https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Ninguno. Coincide exacto; solo cambian los saltos de línea.
- **Texto en la app:**

> Gloria al Padre y al Hijo y al Espíritu Santo.  
> Como era en el principio, ahora y siempre, por los siglos de los siglos. Amén.

### Ruega por nosotros… promesas

- **Fuente:** EWTN, "Letanía Lauretana", final. También en el Compendio, "Oración tras el rosario".
- **URL:** https://www.ewtn.com/es/catolicismo/devociones/letania-lauretana-22907
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Coincide con EWTN; solo se agregó el punto después de "Amén". El Compendio no lleva "Amén" y une las dos frases con coma ("Santa Madre de Dios, para que seamos").
- **Nota:** La página de letanías de vatican.va trae una forma más corta: "Para que seamos dignos de las promesas de Cristo".
- **Texto en la app:**

> Ruega por nosotros, Santa Madre de Dios.  
> Para que seamos dignos de alcanzar las promesas de Nuestro Señor Jesucristo. Amén.

### Acto de contrición

- **Fuente:** Compendio del Catecismo, "Acto de Contrición (tradición española)".
- **URL:** https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html
- **Otra fuente:** EWTN, "Acto de contrición", con trato de "Vos": https://www.ewtn.com/es/oracion/acto-de-contricion
- **Consultada:** 28 de diciembre de 2026.
- **Diferencias de palabras:** "la penitencia que me fuere impuesta" / "la penitencia que me fuera impuesta". No es error: EWTN también dice "fuere".
- **Corregida el 28 de diciembre de 2026:** la app decía "me pesa que puedes castigarme"; ahora dice "puedas", como la fuente.
- **Diferencias de forma:** "Por ser Tú quien eres" / "Por ser tú quien eres".
- **Texto en la app:** ver `lib/data/oraciones.dart` (tipo `contricion`).

### Invocaciones

- **Fuente:** Liturgia de las Horas, propios de la Arquidiócesis de Mérida-Badajoz: "Invitatorio" e "Invocación inicial".
- **URL:** https://www.meridabadajoz.net/wp-content/uploads/2025/10/LITURGIA-DE-LAS-HORAS-PROPIOS.pdf
- **Otra fuente:** la página del Rosario de vatican.va trae "Dios mío, ven en mi auxilio. Señor, date prisa en socorrerme" y el Gloria: https://www.vatican.va/special/rosary/documents/misteri_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Ninguno. Se quitaron las marcas "V/." y "R/.".
- **Texto en la app** (después sigue el Gloria):

> Señor, ábreme los labios.  
> Y mi boca proclamará tu alabanza.  
> Dios mío, ven en mi auxilio.  
> Señor, date prisa en socorrerme.

### Misterios y días

- **Fuente:** Compendio del Catecismo, "Rosario".
- **URL:** https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Los 20 misterios tienen las mismas palabras y el mismo orden, y los días coinciden. En 13 no cambia nada. En los otros 7:
  - "La Encarnación" / "La encarnación".
  - "La Visitación… su prima santa Isabel" / "La visitación… su prima Santa Isabel".
  - "El Nacimiento" / "El nacimiento".
  - "en el huerto" / "en el Huerto".
  - "a cuestas, camino del Calvario" / "a cuestas camino del Calvario".
  - "Muerte de nuestro Señor" / "Muerte de Nuestro Señor".
  - "La Asunción de nuestra Señora" / "La Asunción de Nuestra Señora".
- **Nota:** La app escribe "Nuestra Señora" en la Visitación y "nuestra Señora" en la Asunción; conviene unificar.
- **Texto en la app:** ver `lib/data/oraciones.dart` (`misteriosPorTipo` y `misterioPorDia`).

### María, Madre de gracia

- **Fuente:** Desde la Fe (Arquidiócesis Primada de México), jaculatorias del Rosario.
- **URL:** https://desdelafe.mx/rosarios/rosario-martes-rosario-viernes-misterios-dolorosos/
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Mismas palabras. "Madre de misericordia. En la vida y en la muerte ampáranos" / "Madre de misericordia: En la vida y en la muerte, ampáranos".
- **Texto en la app:**

> María, Madre de gracia, Madre de misericordia.  
> En la vida y en la muerte ampáranos, gran Señora.

### Sagrado Corazón

- **Fuente:** Desde la Fe (Arquidiócesis Primada de México), jaculatorias del Rosario.
- **URL:** https://desdelafe.mx/rosarios/rosario-martes-rosario-viernes-misterios-dolorosos/
- **Otra fuente:** EWTN, "Oraciones Adicionales" ("En Vos confío"): https://www.ewtn.com/es/catolicismo/devociones/oraciones-adicionales-20481
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Ninguno. Partida en dos líneas.
- **Texto en la app:**

> Sagrado Corazón de Jesús,  
> en vos confío.

### Oh Jesús mío

- **Fuente:** Santuario de Fátima, "Rosario", versión en español.
- **URL:** https://www.fatima.pt/es/pages/topdf/rosario
- **Consultada:** 28 de diciembre de 2026.
- **Diferencias:** Son las mismas palabras, con otro orden en una frase: "lleva a todas las almas al cielo" / "Lleva al cielo a todas las almas". Puntuación: "Oh Jesús mío, perdónanos. Líbranos" / "Oh Jesús, mío, perdónanos, líbranos" (la coma antes de "mío" parece errata del sitio).
- **Otras versiones abiertas:**
  - *Memorias de la Hermana Lucía*, 10.ª edición, 2008: "¡Oh Jesus mío, perdónanos, líbranos del fuego del infierno, lleva todas las almas al cielo, principalmente las más necesitadas!" https://www.corazones.org/maria/fatima/memorias_de_lucia.pdf
  - Desde la Fe, más usada en México: "Perdona nuestros pecados, líbranos del fuego del infierno, lleva al Cielo a todas las almas, especialmente a las más necesitadas de Tu misericordia." https://desdelafe.mx/rosarios/rosario-martes-rosario-viernes-misterios-dolorosos/
- **Autor y traducción:** Oración de la aparición del 13 de julio de 1917, transmitida por la Hermana Lucía. La traducción española de las *Memorias* es del P. Joaquín M.ª Alonso; la app no la copia literal.
- **Texto en la app:**

> Oh Jesús mío, perdónanos. Líbranos del fuego del infierno, lleva a todas las almas al cielo, especialmente a las más necesitadas.

### Letanías de la Santísima Virgen

- **Fuente:** Santa Sede, "Letanías de la Virgen - Santo Rosario", lista ya actualizada con las invocaciones de 2020.
- **URL:** https://www.vatican.va/special/rosary/documents/litanie-lauretane_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Petición por petición:** No falta ni sobra ninguna. Son 63 líneas en la app y 63 en la fuente, en el mismo orden; 54 responden "ruega por nosotros". Están las tres de 2020 en su lugar: Madre de la misericordia, Madre de la esperanza y Consuelo de los migrantes. También están Madre de la Iglesia y Reina de la familia.
- **Diferencias de palabras:** en las cuatro peticiones a Dios Padre, Hijo, Espíritu Santo y Santísima Trinidad, "ten misericordia de nosotros" / "ten piedad de nosotros". EWTN también dice "ten piedad".
- **Diferencias de forma:** "Santa Virgen de las vírgenes" / "Santa Virgen de las Vírgenes". La fuente escribe la respuesta una sola vez; la app la repite.
- **Sobre las invocaciones de 2020:** Carta de la Congregación para el Culto Divino del 20 de junio de 2020. Traducción al español en Almudí, con esos mismos tres nombres: https://almudi.org/noticias-articulos-y-opinion/14398-carta-a-los-presidentes-de-las-conferencias-episcopales. Original latino en el boletín de la Santa Sede: https://press.vatican.va/content/salastampa/it/bollettino/pubblico/2020/06/20/0350.pdf
- **Texto en la app:** ver `lib/data/oraciones.dart` (`_letanias`).

### Cordero de Dios

- **Fuente:** Santa Sede, misma página de las letanías.
- **URL:** https://www.vatican.va/special/rosary/documents/litanie-lauretane_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Diferencias de palabras:** en la tercera respuesta, "Ten piedad de nosotros" / "ten misericordia de nosotros". Es lo contrario de las letanías: la app dice "misericordia" donde la fuente dice "piedad", y al revés.
- **Diferencias de forma:** punto y mayúscula en vez de coma antes de cada respuesta.
- **Texto en la app:** ver `lib/data/oraciones.dart` (tipo `cordero`). Después sigue "Ruega por nosotros… promesas".

### Te pedimos, Señor, nos concedas

- **Fuente:** Compendio del Catecismo, "Oración tras el rosario", "Oremos (tradición española)".
- **URL:** https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Mismas palabras. "Te pedimos, Señor, nos" / "Te pedimos Señor, nos".
- **Texto en la app:**

> Te pedimos, Señor, nos concedas a nosotros tus siervos, gozar de perpetua salud de alma y cuerpo, y por la gloriosa intercesión de la bienaventurada siempre Virgen María, seamos librados de las tristezas presentes y gocemos de la eterna alegría. Por Jesucristo, nuestro Señor. Amén.

### Salve

- **Fuente:** Compendio del Catecismo, "Salve Regina".
- **URL:** https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Mismas palabras. "A Ti… a Ti" / "A ti… a ti"; "llorando, en este valle" / "llorando en este valle"; "destierro muéstranos" / "destierro, muéstranos"; "¡Oh clementísima" / "¡Oh, clementísima".
- **Texto en la app:** ver `lib/data/oraciones.dart` (tipo `salve`). Después sigue "Ruega por nosotros… promesas".

### Ave María Purísima

- **Fuente:** EWTN, "Oraciones Adicionales" del Santo Rosario.
- **URL:** https://www.ewtn.com/es/catolicismo/devociones/oraciones-adicionales-20481
- **Consultada:** 28 de diciembre de 2026.
- **Ajustes de forma:** Mismas palabras. "Purísima" / "purísima". EWTN la pone al terminar cada misterio; la app, al final del Rosario.
- **Texto en la app:**

> Ave María Purísima.  
> Sin pecado concebida.

### Dulce Madre

- **Fuente:** Catholic.net, "Dulce Madre". No se encontró en una fuente oficial (Santa Sede, conferencia episcopal o diócesis).
- **URL:** https://es.catholic.net/op/articulos/15559/dulce-madre.html
- **Otra fuente:** Evangelización Activa (México), con mínimas variantes: https://evangelizacion.org.mx/oraciones/dulce-madre
- **Consultada:** 28 de diciembre de 2026.
- **Diferencias de palabras:** "y solo/a nunca me dejes" / "y nunca solo me dejes".
- **Corregida el 28 de diciembre de 2026, como la fuente:**
  - la app decía "Ya que proteges tanto"; ahora, "Ya que me proteges tanto".
  - la app decía "haz que me bendiga. El Padre, el Hijo y el Espíritu Santo"; el punto dejaba la frase sin quien bendice. Ahora, "haz que me bendiga el Padre, el Hijo y el Espíritu Santo".
- **Diferencias de forma:** "verdadera madre" / "verdadera Madre".
- **Autor:** No se encontró autor conocido. El sitio elpadrenuestrodecadadia.com dice que no se conoce con certeza (https://elpadrenuestrodecadadia.com/oraciones/dulce-madre/).
- **Texto en la app:**

> Dulce Madre, no te alejes, tu vista de mí no apartes, ven conmigo a todas partes y solo/a nunca me dejes. Ya que me proteges tanto como verdadera madre, haz que me bendiga el Padre, el Hijo y el Espíritu Santo. Amén.

### Autores y derechos

- **Compendio del Catecismo:** la página dice "© Copyright 2005 - Libreria Editrice Vaticana". Las oraciones son tradicionales, pero esa edición tiene titular.
- **Invocaciones:** son texto de la Liturgia de las Horas en español. No se comprobó quién tiene los derechos de esa traducción.
- **Oh Jesús mío:** ver el autor y la traducción en su entrada.
- **Las demás:** en las páginas abiertas no aparece un autor.

No se revisaron las condiciones de uso de cada sitio. Esto no es una opinión legal.

### Páginas que no se pudieron abrir

- Carta de 2020 en español en vatican.va: error 404 en la dirección que se probó. La portuguesa sí abrió.
- Opus Dei (nuevas letanías y señal de la cruz), Diócesis de Arlington, Diócesis de Allentown y St. Agatha: error 403.
- Diurnal de catholic-resources.org y propios salesianos de sdl.sdb.org: no respondieron.
