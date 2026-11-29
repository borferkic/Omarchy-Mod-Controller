#!/bin/bash
# Link the plugin, add it to the bar and check mods after each Omarchy update.
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
dest="$HOME/.config/omarchy/plugins/omc.mod-controller"
[[ -e $dest ]] || ln -s "$src" "$dest"
hook="$HOME/.config/omarchy/hooks/post-update.d/zz-mod-controller.hook"
mkdir -p "${hook%/*}"
printf '#!/bin/bash\n"%s/bin/omc" notify\n' "$src" >"$hook"
chmod +x "$hook"
omarchy-shell shell rescanPlugins
omarchy plugin enable omc.mod-controller
omarchy restart shell
