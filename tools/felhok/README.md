# Felhők

A `felho.c` térben kiszámolja a gomolyfelhőket: gömbökből és sejtes zajból sűrűséget épít, rétegenként végigviszi
rajta a napfényt, és a nézőirányból összegzi. Az eredmény egyetlen, vízszintesen ismétlődő kép
(`assets/world/felhok.png`), amit a `shaders/sky.gdshader` a napszak színeivel fest ki. Így játék közben csak
két-három képmintavétel képpontonként.

```
gcc -O3 -march=native -ffast-math -fopenmp felho.c -o felho -lm
./felho felho.raw && python3 png.py felho.raw ../../assets/world/felhok.png
```
