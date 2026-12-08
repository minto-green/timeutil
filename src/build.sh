#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$DIR/bin"
gcc -O2 -Wall -Wextra -Werror -o "$DIR/bin/autoclicker-helper" "$DIR/src/clicker.c"
chmod 755 "$DIR/bin/autoclicker-helper"
echo "Built $DIR/bin/autoclicker-helper"
