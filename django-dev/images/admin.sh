#!/bin/bash

set -euo pipefail

## Adminer, to look into the databases.

export PHP_CLI_SERVER_WORKERS=4

exec php -S 0.0.0.0:8000 -t /usr/share/adminer/adminer
