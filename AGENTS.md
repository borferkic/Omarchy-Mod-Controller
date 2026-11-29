# Guía para el agente que instala Mod Controller

Objetivo: instalar el plugin y llenar la lista con los mods **de esta máquina**. No supongas ninguno.

1. Ejecuta `bin/omc-scan` (solo lee). Revisa cada candidato: no todo lo que aparece es un mod.
2. Muestra a la persona lo que encontraste y pregúntale cuáles son mods suyos, si falta alguno
   que el escaneo no vea (ajustes a mano en configuraciones) y cómo quiere agruparlos.
3. Por cada mod confirmado, añade una entrada en `~/.config/omarchy-mod-controller/mods.json`
   (formato en `mods.example.json`):
   - `id` único, `name`, `category`.
   - `check`: orden de bash que solo lee. Salida 0 = activo, 2 = requiere atención,
     otra = perdido. La primera línea que imprima se muestra como detalle.
     Debe comprobar que el mod sigue haciendo efecto, no solo que existe un archivo suyo.
   - `repair` (opcional): orden que lo repone. Guarda antes una copia de lo que haga falta,
     en una carpeta que las actualizaciones no toquen. Sin `repair`, el panel ofrece "Agente".
4. Enseña las órdenes `check` y `repair` a la persona y espera su aprobación: se ejecutan
   con su usuario.
5. Instala con `./install.sh`.
6. Verifica con `bin/omc status` que cada mod sale `ok`. Prueba que cada `check` falla cuando
   el mod falta, usando una copia temporal, sin romper el original.
