# Procedencia del diccionario de Lexicafé

El diccionario morfológico español procede del proyecto Spanish Resource Grammar, desarrollado en el Institut Universitari de Lingüística Aplicada de la Universitat Pompeu Fabra y distribuido con FreeLing. Los datos de español usan la [Lesser General Public License for Linguistic Resources](https://github.com/TALP-UPC/FreeLing/blob/0bae6b7f6d1b405e67658895de54b59bfb3b6338/LICENSES/LGPLLR.license). Su atribución figura en [COPYING](https://github.com/TALP-UPC/FreeLing/blob/0bae6b7f6d1b405e67658895de54b59bfb3b6338/COPYING).

El generador descarga los [archivos originales de entradas](https://github.com/TALP-UPC/FreeLing/tree/0bae6b7f6d1b405e67658895de54b59bfb3b6338/data/es/dictionary/entries) de la revisión `0bae6b7f6d1b405e67658895de54b59bfb3b6338`. Extrae las formas de categorías léxicas, excluye los nombres propios y limita las entradas a 2–11 letras del alfabeto español. Conserva la Ñ, elimina las tildes de las vocales y deduplica el resultado. También elimina anglicismos crudos detectados en los datos, como `batch` y `look`.

Lexicafé añade su lista demo y una lista propia de vocabulario español de café de especialidad en [es_cafe_especialidad.txt](es_cafe_especialidad.txt). Si falta el diccionario generado, se carga esta lista junto con el léxico demo. La validación de jugadas funciona localmente.
