#!/bin/bash
# feste Kopie des Arbeitsbaums fuer Proben
cd /opt/lancache_ng/worktree/1683_setup_sh_owners || exit
Z=/opt/lancache_ng/tmp/${1:-snap}; rm -rf "${Z:?}"; mkdir -p "$Z"
{ git ls-files -z; git ls-files -z -o --exclude-standard; } | rsync -a --from0 --files-from=- ./ "$Z/"
sha256sum "$Z/setup.sh"
